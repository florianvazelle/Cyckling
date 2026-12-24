//! Builds `.ridepack` map packs (FORMAT.md) from OpenStreetMap and Copernicus GLO-90. The only part of Roulibrr
//! that downloads anything; the game reads the packs offline.

#[allow(dead_code)] // decode and the flags are for the game's router (native/ble), and tests
mod graph;
mod heights;
mod osm;

use rayon::prelude::*;
use std::collections::BTreeSet;
use std::fs::File;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};

const USAGE: &str = "ridepack build (--departement <name> | --france | --osm <file.osm.pbf|url>) --out <file.ridepack> [--name <name>] [--no-tracks]
    --departement takes the openstreetmap.fr extract name: haute_savoie, isere, finistere…
ridepack fixture --out <file.ridepack>
    a tiny synthetic pack for the game's tests (FORMAT.md, one 120x120 tile with a height ramp, a secondary road and a track)";
const CREDITS: [&str; 2] = [
    "© OpenStreetMap contributors (ODbL)",
    "Copernicus DEM GLO-90 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA",
];
const FRANCE: &str = "https://download.geofabrik.de/europe/france-latest.osm.pbf";
const OSM_FR: &str = "https://download.openstreetmap.fr/extracts/europe/france/";
const TILE_MARGIN: f64 = 0.006; // about 500 m: the terrain reaches 400 m beside the road

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let opt = |name: &str| args.iter().position(|a| a == name).and_then(|k| args.get(k + 1)).cloned();
    let result = match (args.first().map(String::as_str), opt("--out")) {
        (Some("build"), Some(out)) => build(&args, &opt, Path::new(&out)),
        (Some("fixture"), Some(out)) => fixture(Path::new(&out)),
        _ => {
            println!("{USAGE}");
            return;
        }
    };
    if let Err(e) = result {
        eprintln!("ridepack: {e}");
        std::process::exit(1);
    }
}

fn build(args: &[String], opt: &dyn Fn(&str) -> Option<String>, out: &Path) -> Result<(), String> {
    let (source, default_name) = if let Some(d) = opt("--departement") {
        (departement_url(&d)?, d.replace('_', " "))
    } else if args.iter().any(|a| a == "--france") {
        (FRANCE.to_string(), "France".to_string())
    } else if let Some(o) = opt("--osm") {
        let stem = o.rsplit('/').next().unwrap_or(&o).trim_end_matches(".osm.pbf").to_string();
        (o, stem)
    } else {
        return Err(USAGE.into());
    };
    let name = opt("--name").unwrap_or(default_name);
    let pbf = if source.starts_with("http") { download(&source)?.ok_or(format!("{source} not found"))? } else { PathBuf::from(&source) };
    eprintln!("reading roads and towns from {}", pbf.display());
    let clock = std::time::Instant::now();
    let lap = |stage: &str| eprintln!("{stage}: {:.1} s", clock.elapsed().as_secs_f64());
    let (roads, towns) = osm::read(&pbf, !args.iter().any(|a| a == "--no-tracks"))?;
    if roads.nodes.is_empty() {
        return Err("no rideable roads in the extract".into());
    }
    lap("osm read");
    eprintln!("{} road nodes, {} ways, {} towns", roads.nodes.len(), roads.ways.len(), towns.len());
    let mut tiles = BTreeSet::new();
    let (mut s, mut w, mut n, mut e) = (90.0f64, 180.0f64, -90.0f64, -180.0f64);
    for &(la, lo) in &roads.nodes {
        let (la, lo) = (la as f64 * 1e-6, lo as f64 * 1e-6);
        (s, w, n, e) = (s.min(la), w.min(lo), n.max(la), e.max(lo));
        for (dy, dx) in [(-1.0, -1.0), (-1.0, 1.0), (1.0, -1.0), (1.0, 1.0)] {
            tiles.insert(((la + dy * TILE_MARGIN).floor() as i32, (lo + dx * TILE_MARGIN).floor() as i32));
        }
    }
    // One tile per core; collect keeps the tiles in order, so the pack doesn't depend on which finishes first.
    let tiles: Vec<(i32, i32)> = tiles.into_iter().collect();
    let entries: Vec<(String, Vec<u8>, Vec<u8>)> = tiles
        .par_iter()
        .enumerate()
        .map(|(k, &(lat, lon))| {
            eprintln!("heights {}/{} {}", k + 1, tiles.len(), heights::tile_name(lat, lon));
            let Some(path) = download(&heights::cog_url(lat, lon))? else { return Ok(None) }; // no land: Copernicus has no tile
            let tile = heights::from_cog(&std::fs::read(&path).map_err(|e| e.to_string())?, lat, lon)?;
            Ok(Some((heights::tile_name(lat, lon), heights::encode(&tile), heights::shade(&tile, lat, heights::SHADE))))
        })
        .collect::<Result<Vec<_>, String>>()?
        .into_iter()
        .flatten()
        .collect();
    lap("heights");
    let (coarse, road_tiles) = graph::build(&roads.nodes, &roads.ways);
    lap("road graphs");
    let round = |v: f64| (v * 1e4).round() / 1e4;
    write_pack(out, &name, [round(s), round(w), round(n), round(e)], entries, &coarse, &road_tiles, osm::encode_towns(&towns))?;
    lap("zip");
    Ok(())
}

type RoadTiles = std::collections::BTreeMap<(i32, i32), graph::Graph>;

/// heights: (tile name, RPH1 bytes, RPS1 bytes) per tile with land.
fn write_pack(out: &Path, name: &str, bounds: [f64; 4], heights: Vec<(String, Vec<u8>, Vec<u8>)>, coarse: &graph::Graph, roads: &RoadTiles, towns: Vec<u8>) -> Result<(), String> {
    let tiles: Vec<&str> = heights.iter().map(|(t, _, _)| t.as_str()).collect();
    let road_tiles: Vec<String> = roads.keys().map(|&(la, lo)| heights::tile_name(la, lo)).collect();
    let manifest = serde_json::json!({"format": 2, "name": name, "bounds": bounds, "tiles": tiles, "road_tiles": road_tiles, "credits": CREDITS, "built": today()});
    let err = |e: &dyn std::fmt::Display| e.to_string();
    let mut files = vec![("manifest.json".to_string(), serde_json::to_string_pretty(&manifest).unwrap().into_bytes())];
    for (tile, h, shade) in heights {
        files.push((format!("heights/{tile}.bin"), h));
        files.push((format!("shade/{tile}.bin"), shade));
    }
    files.push(("roads/coarse.bin".into(), coarse.encode()));
    for (name, g) in road_tiles.iter().zip(roads.values()) {
        files.push((format!("roads/{name}.bin"), g.encode()));
    }
    files.push(("towns.bin".into(), towns));
    // Deflate on all cores, each entry into its own one-file ZIP, then copy them raw into the pack in order.
    let opts = zip::write::SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated).compression_level(Some(9));
    let parts = files
        .into_par_iter()
        .map(|(path, bytes)| {
            let mut part = zip::ZipWriter::new(std::io::Cursor::new(vec![]));
            part.start_file(path, opts).map_err(|e| err(&e))?;
            part.write_all(&bytes).map_err(|e| err(&e))?;
            part.finish_into_readable().map_err(|e| err(&e))
        })
        .collect::<Result<Vec<_>, String>>()?;
    let mut zip = zip::ZipWriter::new(File::create(out).map_err(|e| err(&e))?);
    for part in parts {
        zip.merge_archive(part).map_err(|e| err(&e))?;
    }
    zip.finish().map_err(|e| err(&e))?;
    report(out)
}

/// Prints the pack's size, split into heights, shading, roads and towns.
fn report(path: &Path) -> Result<(), String> {
    let mut zip = zip::ZipArchive::new(File::open(path).map_err(|e| e.to_string())?).map_err(|e| e.to_string())?;
    let (mut h, mut sh, mut c, mut r, mut t) = (0u64, 0u64, 0u64, 0u64, 0u64);
    for k in 0..zip.len() {
        let f = zip.by_index(k).map_err(|e| e.to_string())?;
        let size = f.compressed_size();
        match f.name().map_err(|e| e.to_string())?.as_ref() {
            n if n.starts_with("heights/") => h += size,
            n if n.starts_with("shade/") => sh += size,
            "roads/coarse.bin" => c += size,
            n if n.starts_with("roads/") => r += size,
            "towns.bin" => t += size,
            _ => {}
        }
    }
    let mb = |b: u64| b as f64 / 1e6;
    let total = std::fs::metadata(path).map_err(|e| e.to_string())?.len();
    println!(
        "{}: {:.1} MB (heights {:.1}, shading {:.1}, big roads {:.1}, road tiles {:.1}, towns {:.2}, manifest and ZIP {:.2})",
        path.display(), mb(total), mb(h), mb(sh), mb(c), mb(r), mb(t), mb(total - h - sh - c - r - t)
    );
    Ok(())
}

/// One 120x120 tile at N45E006 with heights 500 + 10·column − 5·row, two crossing roads and a town.
fn fixture(out: &Path) -> Result<(), String> {
    let (w, h) = (120u16, 120u16);
    let data = (0..h as i32).flat_map(|i| (0..w as i32).map(move |j| (500 + 10 * j - 5 * i) as i16)).collect();
    let tile = heights::Tile { width: w, height: h, data };
    let roads = osm::Roads {
        nodes: vec![(45_500_000, 6_200_000), (45_500_000, 6_500_000), (45_500_000, 6_800_000), (45_300_000, 6_500_000)],
        ways: vec![(1, osm::PAVED, vec![0, 1, 2]), (8, osm::BRIDGE, vec![3, 1])],
    };
    let (coarse, road_tiles) = graph::build(&roads.nodes, &roads.ways);
    let towns = [osm::Town { lat: 45_500_000, lon: 6_500_000, population: 1200, place: 2, name: "Testville".into() }];
    let shade = heights::shade(&tile, 45, 32);
    write_pack(out, "Test pack", [45.0, 6.0, 46.0, 7.0], vec![("N45E006".into(), heights::encode(&tile), shade)], &coarse, &road_tiles, osm::encode_towns(&towns))
}

/// The openstreetmap.fr extract of a département, found by looking through the region folders.
fn departement_url(name: &str) -> Result<String, String> {
    let listing = get_text(OSM_FR)?;
    for region in hrefs(&listing).into_iter().filter(|h| h.ends_with('/') && !h.starts_with('.')) {
        let url = format!("{OSM_FR}{region}");
        if hrefs(&get_text(&url)?).iter().any(|h| *h == format!("{name}.osm.pbf")) {
            return Ok(format!("{url}{name}.osm.pbf"));
        }
    }
    Err(format!("no département extract named {name} on {OSM_FR}"))
}

fn hrefs(html: &str) -> Vec<String> {
    html.split("href=\"").skip(1).filter_map(|s| s.split('"').next()).map(String::from).collect()
}

fn get_text(url: &str) -> Result<String, String> {
    ureq::get(url).call().map_err(|e| format!("{url}: {e}"))?.body_mut().read_to_string().map_err(|e| e.to_string())
}

/// Downloads once into ~/.cache/ridepack; None when the server has no such file.
fn download(url: &str) -> Result<Option<PathBuf>, String> {
    let base = std::env::var("XDG_CACHE_HOME").map(PathBuf::from).unwrap_or_else(|_| PathBuf::from(std::env::var("HOME").unwrap_or(".".into())).join(".cache"));
    let dir = base.join("ridepack");
    std::fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
    let path = dir.join(url.rsplit('/').next().unwrap_or("file"));
    if path.exists() {
        return Ok(Some(path));
    }
    let mut resp = match ureq::get(url).call() {
        Ok(r) => r,
        Err(ureq::Error::StatusCode(403 | 404)) => return Ok(None), // the S3 bucket answers 403 for a missing key
        Err(e) => return Err(format!("{url}: {e}")),
    };
    eprintln!("downloading {url}");
    let part = path.with_extension("part");
    let mut file = File::create(&part).map_err(|e| e.to_string())?;
    let mut reader = resp.body_mut().as_reader();
    let mut buf = vec![0u8; 1 << 20];
    loop {
        let n = reader.read(&mut buf).map_err(|e| format!("{url}: {e}"))?;
        if n == 0 {
            break;
        }
        file.write_all(&buf[..n]).map_err(|e| e.to_string())?;
    }
    std::fs::rename(&part, &path).map_err(|e| e.to_string())?;
    Ok(Some(path))
}

fn today() -> String {
    let days = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() / 86_400).unwrap_or(0) as i64;
    // Civil date from days since 1970-01-01 (Howard Hinnant's algorithm).
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    format!("{:04}-{:02}-{:02}", yoe + era * 400 + (m <= 2) as i64, m, d)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fixture_pack_has_exactly_the_format_entries() {
        let dir = tempfile::tempdir().unwrap();
        let out = dir.path().join("t.ridepack");
        fixture(&out).unwrap();
        let mut zip = zip::ZipArchive::new(File::open(&out).unwrap()).unwrap();
        let names: Vec<String> = (0..zip.len()).map(|k| zip.by_index(k).unwrap().name().unwrap().to_string()).collect();
        assert_eq!(names, ["manifest.json", "heights/N45E006.bin", "shade/N45E006.bin", "roads/coarse.bin", "roads/N45E006.bin", "towns.bin"]);
        let mut manifest = String::new();
        zip.by_name("manifest.json").unwrap().read_to_string(&mut manifest).unwrap();
        let m: serde_json::Value = serde_json::from_str(&manifest).unwrap();
        assert_eq!(m["format"], 2);
        assert_eq!(m["road_tiles"][0], "N45E006");
        assert_eq!(m["tiles"][0], "N45E006");
        assert!(m["credits"][0].as_str().unwrap().contains("OpenStreetMap") && m["credits"][1].as_str().unwrap().contains("Copernicus"));
        let mut tile = vec![];
        zip.by_name("heights/N45E006.bin").unwrap().read_to_end(&mut tile).unwrap();
        let t = heights::decode(&tile).unwrap();
        assert_eq!((t.data[0], t.data[119], t.data[120]), (500, 1690, 495));
        let mut bytes = vec![];
        zip.by_name("roads/coarse.bin").unwrap().read_to_end(&mut bytes).unwrap();
        assert_eq!(graph::Graph::decode(&bytes).unwrap().edges.len(), 1, "the secondary road only: no junction with the track there");
        bytes.clear();
        zip.by_name("roads/N45E006.bin").unwrap().read_to_end(&mut bytes).unwrap();
        assert_eq!(graph::Graph::decode(&bytes).unwrap().edges.len(), 3);
        bytes.clear();
        zip.by_name("shade/N45E006.bin").unwrap().read_to_end(&mut bytes).unwrap();
        assert_eq!((&bytes[..4], bytes.len()), (&b"RPS1"[..], 8 + 32 * 32));
        let mut towns = vec![];
        zip.by_name("towns.bin").unwrap().read_to_end(&mut towns).unwrap();
        assert_eq!(osm::decode_towns(&towns).unwrap()[0].name, "Testville");
    }

    #[test]
    fn date() {
        assert_eq!(today().len(), 10);
    }
}
