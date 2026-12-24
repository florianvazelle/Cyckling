//! Roads and towns from an OpenStreetMap PBF extract, written as road graphs (graph.rs) and towns.bin (see FORMAT.md).

use osmpbf::{BlobDecode, BlobReader, Element, PrimitiveBlock};
use rayon::prelude::*;
use std::collections::HashMap;
use std::path::Path;

pub const ONEWAY: u8 = 1;
pub const BRIDGE: u8 = 2;
pub const TUNNEL: u8 = 4;
pub const PAVED: u8 = 8;
const TOLERANCE_M: f64 = 5.0;

pub struct RawWay {
    pub class: u8,
    pub flags: u8,
    pub refs: Vec<i64>,
}

pub struct Town {
    pub lat: i32, // microdegrees
    pub lon: i32,
    pub population: u32,
    pub place: u8,
    pub name: String,
}

pub struct Roads {
    pub nodes: Vec<(i32, i32)>, // microdegrees
    pub ways: Vec<(u8, u8, Vec<u32>)>,
}

/// Class and flags of a way from its tags, or None when a bike can't ride it. Reverses `refs` for oneway=-1.
pub fn classify(tag: &dyn Fn(&str) -> Option<String>, refs: &mut Vec<i64>, tracks: bool) -> Option<(u8, u8)> {
    let class = match tag("highway")?.as_str() {
        "trunk" | "trunk_link" | "primary" | "primary_link" => 0,
        "secondary" | "secondary_link" => 1,
        "tertiary" | "tertiary_link" => 2,
        "unclassified" => 3,
        "residential" => 4,
        "living_street" => 5,
        "service" => 6,
        "cycleway" => 7,
        "track" if tracks => 8,
        "path" | "bridleway" if tracks => 9,
        _ => return None, // motorway, motorway_link, footway, steps, construction, proposed…
    };
    let bicycle = tag("bicycle").unwrap_or_default();
    if bicycle == "no" || tag("area").as_deref() == Some("yes") {
        return None;
    }
    if matches!(tag("access").as_deref(), Some("private" | "no")) && !matches!(bicycle.as_str(), "yes" | "designated" | "permissive") {
        return None;
    }
    let mut flags = 0;
    let oneway = tag("oneway").unwrap_or_default();
    if matches!(oneway.as_str(), "yes" | "1" | "true") || tag("junction").as_deref() == Some("roundabout") {
        flags |= ONEWAY;
    } else if oneway == "-1" {
        flags |= ONEWAY;
        refs.reverse();
    }
    if tag("oneway:bicycle").as_deref() == Some("no") {
        flags &= !ONEWAY;
    }
    if tag("bridge").is_some_and(|v| v != "no") {
        flags |= BRIDGE;
    }
    if tag("tunnel").is_some_and(|v| v != "no") {
        flags |= TUNNEL;
    }
    let paved = match tag("surface").as_deref() {
        Some("asphalt" | "paved" | "concrete" | "concrete:plates" | "concrete:lanes" | "paving_stones" | "sett" | "chipseal" | "metal" | "wood") => true,
        Some(_) => false,
        None => class < 8,
    };
    if paved {
        flags |= PAVED;
    }
    (refs.len() >= 2).then_some((class, flags))
}

/// Keeps junctions and way ends, simplifies the shape between them, and numbers the kept nodes.
pub fn build_roads(ways: &[RawWay], coord: &(dyn Fn(i64) -> Option<(i32, i32)> + Sync)) -> Roads {
    // Every node id once, sorted, with how many times ways use it: a junction is used more than once.
    let mut all: Vec<i64> = ways.par_iter().flat_map_iter(|w| w.refs.iter().copied()).collect();
    all.par_sort_unstable();
    let (mut ids, mut uses) = (Vec::<i64>::new(), Vec::<u32>::new());
    for id in all {
        if ids.last() == Some(&id) {
            *uses.last_mut().unwrap() += 1;
        } else {
            ids.push(id);
            uses.push(1);
        }
    }
    let slot = |id: i64| ids.binary_search(&id).unwrap();
    // Simplify every way on any core; the kept points come back in way order.
    let kept: Vec<Vec<(usize, (i32, i32))>> = ways
        .par_iter()
        .map(|w| {
            let pts: Vec<(i64, (i32, i32))> = w.refs.iter().filter_map(|r| coord(*r).map(|c| (*r, c))).collect();
            if pts.len() < 2 {
                return vec![];
            }
            let mut keep = vec![false; pts.len()];
            let mut anchor = 0;
            keep[0] = true;
            for k in 1..pts.len() {
                if k == pts.len() - 1 || uses[slot(pts[k].0)] > 1 {
                    keep[k] = true;
                    simplify(&pts, anchor, k, &mut keep);
                    anchor = k;
                }
            }
            pts.iter().zip(keep).filter(|p| p.1).map(|((id, c), _)| (slot(*id), *c)).collect()
        })
        .collect();
    // Number the kept nodes in way order, as they first appear.
    let mut index = vec![u32::MAX; ids.len()];
    let mut roads = Roads { nodes: vec![], ways: vec![] };
    for (w, pts) in ways.iter().zip(kept) {
        let mut way = vec![];
        for (k, c) in pts {
            if index[k] == u32::MAX {
                roads.nodes.push(c);
                index[k] = roads.nodes.len() as u32 - 1;
            }
            if way.last() != Some(&index[k]) {
                way.push(index[k]);
            }
        }
        if way.len() >= 2 {
            roads.ways.push((w.class, w.flags, way));
        }
    }
    roads
}

/// Douglas–Peucker between kept points a and b, in local metres.
fn simplify(pts: &[(i64, (i32, i32))], a: usize, b: usize, keep: &mut [bool]) {
    if b <= a + 1 {
        return;
    }
    let m = |c: (i32, i32)| {
        let lat = c.0 as f64 * 1e-6;
        (c.1 as f64 * 1e-6 * 111_320.0 * lat.to_radians().cos(), lat * 110_574.0)
    };
    let (p, q) = (m(pts[a].1), m(pts[b].1));
    let (dx, dy) = (q.0 - p.0, q.1 - p.1);
    let len = (dx * dx + dy * dy).sqrt();
    let (mut far, mut at) = (0.0, a);
    for k in a + 1..b {
        let r = m(pts[k].1);
        let d = if len < 1e-9 { ((r.0 - p.0).powi(2) + (r.1 - p.1).powi(2)).sqrt() } else { ((r.0 - p.0) * dy - (r.1 - p.1) * dx).abs() / len };
        if d > far {
            far = d;
            at = k;
        }
    }
    if far > TOLERANCE_M {
        keep[at] = true;
        simplify(pts, a, at, keep);
        simplify(pts, at, b, keep);
    }
}

pub fn town(tag: &dyn Fn(&str) -> Option<String>, lat: f64, lon: f64) -> Option<Town> {
    let place = match tag("place")?.as_str() {
        "city" => 0,
        "town" => 1,
        "village" => 2,
        _ => return None,
    };
    let population = tag("population").and_then(|p| p.replace([' ', ','], "").parse().ok()).unwrap_or(0);
    Some(Town { lat: micro(lat), lon: micro(lon), population, place, name: tag("name")? })
}

fn micro(deg: f64) -> i32 {
    (deg * 1e6).round() as i32
}

/// Calls `f` on every data block of the extract, on all cores, and gives the results back in file order.
fn par_blocks<T: Send>(path: &Path, f: impl Fn(&PrimitiveBlock) -> T + Sync) -> Result<Vec<T>, String> {
    let mut out = BlobReader::from_path(path)
        .map_err(|e| e.to_string())?
        .enumerate()
        .par_bridge()
        .map(|(k, blob)| match blob.map_err(|e| e.to_string())?.decode().map_err(|e| e.to_string())? {
            BlobDecode::OsmData(block) => Ok(Some((k, f(&block)))),
            _ => Ok(None),
        })
        .filter_map(Result::transpose)
        .collect::<Result<Vec<_>, String>>()?;
    out.sort_unstable_by_key(|r| r.0); // par_bridge hands blocks out in any order
    Ok(out.into_iter().map(|r| r.1).collect())
}

/// Two passes over the extract: kept ways first, then the coordinates of their nodes and the towns.
pub fn read(path: &Path, tracks: bool) -> Result<(Roads, Vec<Town>), String> {
    let ways: Vec<RawWay> = par_blocks(path, |block| {
        block
            .elements()
            .filter_map(|el| {
                let Element::Way(w) = el else { return None };
                let tags: HashMap<&str, &str> = w.tags().collect();
                let mut refs: Vec<i64> = w.refs().collect();
                classify(&|k| tags.get(k).map(|v| v.to_string()), &mut refs, tracks).map(|(class, flags)| RawWay { class, flags, refs })
            })
            .collect::<Vec<_>>()
    })?
    .into_iter()
    .flatten()
    .collect();
    let mut needed: Vec<i64> = ways.iter().flat_map(|w| w.refs.iter().copied()).collect();
    needed.par_sort_unstable();
    needed.dedup();
    let blocks = par_blocks(path, |block| {
        let (mut found, mut towns) = (vec![], vec![]);
        let mut node = |id: i64, lat: f64, lon: f64, tag: &dyn Fn(&str) -> Option<String>| {
            if let Ok(k) = needed.binary_search(&id) {
                found.push((k, (micro(lat), micro(lon))));
            }
            if let Some(t) = town(tag, lat, lon) {
                towns.push(t);
            }
        };
        block.for_each_element(|el| match el {
            Element::DenseNode(n) => {
                let tags: Vec<(&str, &str)> = n.tags().collect();
                node(n.id(), n.lat(), n.lon(), &|k| tags.iter().find(|t| t.0 == k).map(|t| t.1.to_string()))
            }
            Element::Node(n) => {
                let tags: Vec<(&str, &str)> = n.tags().collect();
                node(n.id(), n.lat(), n.lon(), &|k| tags.iter().find(|t| t.0 == k).map(|t| t.1.to_string()))
            }
            _ => {}
        });
        (found, towns)
    })?;
    let mut coords = vec![(i32::MIN, 0); needed.len()]; // sorted ids and a flat array: far less memory than a map
    let mut towns = vec![];
    for (found, t) in blocks {
        for (k, c) in found {
            coords[k] = c;
        }
        towns.extend(t);
    }
    let coord = |id: i64| needed.binary_search(&id).ok().map(|k| coords[k]).filter(|c| c.0 != i32::MIN);
    Ok((build_roads(&ways, &coord), towns))
}

pub fn encode_towns(towns: &[Town]) -> Vec<u8> {
    let mut out = b"RPT1".to_vec();
    out.extend_from_slice(&(towns.len() as u32).to_le_bytes());
    for t in towns {
        out.extend_from_slice(&t.lat.to_le_bytes());
        out.extend_from_slice(&t.lon.to_le_bytes());
        out.extend_from_slice(&t.population.to_le_bytes());
        out.push(t.place);
        out.extend_from_slice(&(t.name.len() as u16).to_le_bytes());
        out.extend_from_slice(t.name.as_bytes());
    }
    out
}

/// Reads towns.bin back, for the tests.
#[cfg(test)]
pub fn decode_towns(b: &[u8]) -> Option<Vec<Town>> {
    if b.get(..4)? != b"RPT1" {
        return None;
    }
    let u32_at = |k: usize| Some(u32::from_le_bytes(b.get(k..k + 4)?.try_into().ok()?));
    let count = u32_at(4)?;
    let mut k = 8;
    let mut towns = vec![];
    for _ in 0..count {
        let len = u16::from_le_bytes(b.get(k + 13..k + 15)?.try_into().ok()?) as usize;
        towns.push(Town {
            lat: u32_at(k)? as i32,
            lon: u32_at(k + 4)? as i32,
            population: u32_at(k + 8)?,
            place: *b.get(k + 12)?,
            name: String::from_utf8(b.get(k + 15..k + 15 + len)?.to_vec()).ok()?,
        });
        k += 15 + len;
    }
    (k == b.len()).then_some(towns)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tags<'a>(pairs: &'a [(&'a str, &'a str)]) -> impl Fn(&str) -> Option<String> + 'a {
        move |k| pairs.iter().find(|p| p.0 == k).map(|p| p.1.to_string())
    }

    #[test]
    fn classify_rules() {
        let mut refs = vec![1, 2, 3];
        assert!(classify(&tags(&[("highway", "motorway")]), &mut refs, true).is_none());
        assert!(classify(&tags(&[("highway", "motorway_link")]), &mut refs, true).is_none());
        assert!(classify(&tags(&[("highway", "residential"), ("access", "private")]), &mut refs, true).is_none());
        assert!(classify(&tags(&[("highway", "track")]), &mut refs, false).is_none());
        assert_eq!(classify(&tags(&[("highway", "track")]), &mut refs, true), Some((8, 0)));
        assert_eq!(
            classify(&tags(&[("highway", "secondary"), ("bridge", "yes"), ("oneway", "-1")]), &mut refs, true),
            Some((1, ONEWAY | BRIDGE | PAVED))
        );
        assert_eq!(refs, vec![3, 2, 1], "oneway=-1 reverses the way");
        assert_eq!(classify(&tags(&[("highway", "tertiary"), ("surface", "gravel"), ("tunnel", "yes")]), &mut refs, true), Some((2, TUNNEL)));
    }

    #[test]
    fn junctions_kept_and_shape_simplified() {
        // A straight east-west road of 11 nodes 10 m apart, a 1 m wobble in the middle, crossed at node 4 by a second road.
        let deg_per_m = 1.0 / 111_320.0;
        let mut coords = HashMap::new();
        for k in 0..11 {
            let wobble = if k == 5 { 1.0 } else { 0.0 };
            coords.insert(k as i64, (micro(45.0 + wobble / 110_574.0), micro(6.0 + k as f64 * 10.0 * deg_per_m / 45f64.to_radians().cos())));
        }
        coords.insert(100, (micro(45.001), coords[&4].1));
        coords.insert(101, (micro(44.999), coords[&4].1));
        let ways = vec![
            RawWay { class: 3, flags: PAVED, refs: (0..11).collect() },
            RawWay { class: 4, flags: PAVED, refs: vec![100, 4, 101] },
        ];
        let roads = build_roads(&ways, &|id| coords.get(&id).copied());
        let first = &roads.ways[0].2;
        assert_eq!(first.len(), 3, "ends and the junction only: {first:?}");
        assert_eq!(roads.nodes[first[1] as usize], coords[&4]);
        assert_eq!(roads.ways[1].2[1], first[1], "both roads share the junction node");
    }

    #[test]
    fn far_point_kept() {
        let mut coords = HashMap::new();
        coords.insert(0, (micro(45.0), micro(6.0)));
        coords.insert(1, (micro(45.0005), micro(6.0005))); // about 40 m off the straight line
        coords.insert(2, (micro(45.0), micro(6.001)));
        let roads = build_roads(&[RawWay { class: 2, flags: 0, refs: vec![0, 1, 2] }], &|id| coords.get(&id).copied());
        assert_eq!(roads.ways[0].2.len(), 3);
    }

    #[test]
    fn towns_round_trip() {
        let t = town(&tags(&[("place", "town"), ("name", "Annecy"), ("population", "130 000")]), 45.899, 6.129).unwrap();
        assert!(town(&tags(&[("place", "hamlet"), ("name", "X")]), 45.0, 6.0).is_none());
        let back = decode_towns(&encode_towns(&[t])).unwrap();
        assert_eq!((back[0].name.as_str(), back[0].population, back[0].place, back[0].lat), ("Annecy", 130_000, 1, 45_899_000));
    }
}
