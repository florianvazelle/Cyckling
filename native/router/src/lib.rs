//! Routes on map pack roads (pack format 2, native/ridepack/FORMAT.md), exposed to Godot as `RoadRouter` for the
//! route editor. GDScript reads the entries from the pack and hands their bytes over; legs come back as lat/lon
//! points. Built for desktop and Android; web has no map packs.

#[path = "../../ridepack/src/graph.rs"]
#[allow(dead_code)]
mod graph;

use graph::{metres, Edge, Graph, ONEWAY, PAVED};
use godot::prelude::*;
use std::cmp::Ordering;
use std::collections::{BinaryHeap, HashMap};

struct RoulibrrRouter;

#[gdextension]
unsafe impl ExtensionLibrary for RoulibrrRouter {}

/// Cost per metre by road class (FORMAT.md): primary, secondary, tertiary, unclassified, residential,
/// living street, service, cycleway, track, path. Unpaved roads cost UNPAVED times more.
const WEIGHT: [f64; 10] = [1.3, 1.0, 1.0, 1.1, 1.1, 1.1, 1.5, 0.9, 3.0, 4.0];
const UNPAVED: f64 = 1.5;
const MIN_WEIGHT: f64 = 0.9; // keeps the A* estimate below any real cost

fn weight(e: &Edge) -> f64 {
    WEIGHT[(e.class as usize).min(9)] * if e.flags & PAVED == 0 { UNPAVED } else { 1.0 }
}

/// A road graph ready to search: edges by node, and each edge's box for drawing.
pub struct Net {
    g: Graph,
    adj_start: Vec<u32>,
    adj: Vec<(u32, bool)>, // (edge, leaves from its `from` node)
    boxes: Vec<[i32; 4]>,  // south, west, north, east
}

/// The nearest point of the roads to a place: on `edge`, `along` metres from its `from` node.
#[derive(Clone, Copy, Debug)]
pub struct Snap {
    pub edge: u32,
    pub seg: usize,
    pub point: (i32, i32),
    pub along: f64,
    pub off: f64, // metres from the place
}

#[derive(Debug, PartialEq)]
pub enum Fail {
    NoRoad,
    TooFar,
}

impl Net {
    pub fn new(g: Graph) -> Net {
        let n = g.nodes.len();
        let mut count = vec![0u32; n + 1];
        for e in &g.edges {
            count[e.from as usize] += 1;
            count[e.to as usize] += 1;
        }
        let mut adj_start = vec![0u32; n + 1];
        for k in 0..n {
            adj_start[k + 1] = adj_start[k] + count[k];
        }
        let mut fill = adj_start.clone();
        let mut adj = vec![(0u32, false); adj_start[n] as usize];
        let mut boxes = Vec::with_capacity(g.edges.len());
        for (i, e) in g.edges.iter().enumerate() {
            for (node, forward) in [(e.from, true), (e.to, false)] {
                adj[fill[node as usize] as usize] = (i as u32, forward);
                fill[node as usize] += 1;
            }
            let mut b = [i32::MAX, i32::MAX, i32::MIN, i32::MIN];
            for p in Self::points_of(&g, e) {
                b = [b[0].min(p.0), b[1].min(p.1), b[2].max(p.0), b[3].max(p.1)];
            }
            boxes.push(b);
        }
        Net { g, adj_start, adj, boxes }
    }

    /// Several tiles as one graph: nodes at the same place, such as cut points on tile edges, become one.
    pub fn merge(graphs: &[&Graph]) -> Net {
        let mut index: HashMap<(i32, i32), u32> = HashMap::new();
        let mut all = Graph::default();
        for g in graphs {
            let ids: Vec<u32> = g
                .nodes
                .iter()
                .map(|&p| {
                    *index.entry(p).or_insert_with(|| {
                        all.nodes.push(p);
                        all.nodes.len() as u32 - 1
                    })
                })
                .collect();
            for e in &g.edges {
                all.edges.push(Edge { from: ids[e.from as usize], to: ids[e.to as usize], ..e.clone() });
            }
        }
        Net::new(all)
    }

    fn points_of<'a>(g: &'a Graph, e: &'a Edge) -> impl Iterator<Item = (i32, i32)> + 'a {
        std::iter::once(g.nodes[e.from as usize]).chain(e.shape.iter().copied()).chain(std::iter::once(g.nodes[e.to as usize]))
    }

    fn points(&self, e: u32) -> Vec<(i32, i32)> {
        Self::points_of(&self.g, &self.g.edges[e as usize]).collect()
    }

    /// shortcut: scans every edge (a few ms on a dense tile); add a grid index if snapping shows up in profiles.
    pub fn snap(&self, p: (i32, i32)) -> Option<Snap> {
        let kx = (p.0 as f64 * 1e-6).to_radians().cos() * 0.111_32; // metres per microdegree of longitude
        let ky = 0.110_574;
        let local = |q: (i32, i32)| ((q.1 - p.1) as f64 * kx, (q.0 - p.0) as f64 * ky);
        let mut best: Option<Snap> = None;
        for (i, e) in self.g.edges.iter().enumerate() {
            let b = self.boxes[i];
            if let Some(s) = &best {
                let dy = ((b[0] - p.0).max(p.0 - b[2]).max(0)) as f64 * ky;
                let dx = ((b[1] - p.1).max(p.1 - b[3]).max(0)) as f64 * kx;
                if dx.max(dy) > s.off {
                    continue;
                }
            }
            let pts: Vec<(i32, i32)> = Self::points_of(&self.g, e).collect();
            let mut along = 0.0;
            for (k, w) in pts.windows(2).enumerate() {
                let (a, c) = (local(w[0]), local(w[1]));
                let (dx, dy) = (c.0 - a.0, c.1 - a.1);
                let len2 = dx * dx + dy * dy;
                let t = if len2 > 0.0 { (-(a.0 * dx + a.1 * dy) / len2).clamp(0.0, 1.0) } else { 0.0 };
                let off = ((a.0 + t * dx).powi(2) + (a.1 + t * dy).powi(2)).sqrt();
                let seg = metres(w[0], w[1]);
                if best.as_ref().is_none_or(|s| off < s.off) {
                    let point = ((w[0].0 as f64 + t * (w[1].0 - w[0].0) as f64).round() as i32, (w[0].1 as f64 + t * (w[1].1 - w[0].1) as f64).round() as i32);
                    best = Some(Snap { edge: i as u32, seg: k, point, along: along + t * seg, off });
                }
                along += seg;
            }
        }
        best
    }

    /// The road way from a to b, both snapped to the nearest road, at most max_m metres long.
    pub fn route(&self, a: (i32, i32), b: (i32, i32), max_m: f64) -> Result<Vec<(i32, i32)>, Fail> {
        let (sa, sb) = (self.snap(a).ok_or(Fail::NoRoad)?, self.snap(b).ok_or(Fail::NoRoad)?);
        let (ea, eb) = (&self.g.edges[sa.edge as usize], &self.g.edges[sb.edge as usize]);
        let (la, lb) = (ea.length as f64, eb.length as f64);
        // Along one edge directly: a candidate the search below must beat (at a junction both ends may share an edge).
        let mut direct = None;
        if sa.edge == sb.edge && (sb.along >= sa.along || ea.flags & ONEWAY == 0) && (sb.along - sa.along).abs() <= max_m {
            let pts = self.points(sa.edge);
            let mut out = vec![sa.point];
            if sb.along >= sa.along {
                out.extend_from_slice(&pts[sa.seg + 1..=sb.seg]);
            } else {
                out.extend(pts[sb.seg + 1..=sa.seg].iter().rev());
            }
            out.push(sb.point);
            out.dedup();
            direct = Some(((sb.along - sa.along).abs() * weight(ea), out));
        }
        let n = self.g.nodes.len();
        let mut cost = vec![f64::INFINITY; n];
        let mut dist = vec![0.0f64; n];
        let mut prev: Vec<Option<(u32, bool)>> = vec![None; n]; // edge reached by, and whether walked from→to
        let mut heap = BinaryHeap::new();
        let goal = b;
        let h = |node: u32| metres(self.g.nodes[node as usize], goal) * MIN_WEIGHT;
        let mut too_far = false;
        let mut push = |heap: &mut BinaryHeap<Item>, cost: &mut Vec<f64>, dist: &mut Vec<f64>, node: u32, c: f64, d: f64| {
            if d > max_m {
                too_far = true;
                false
            } else if c < cost[node as usize] {
                cost[node as usize] = c;
                dist[node as usize] = d;
                heap.push(Item(c + h(node), node));
                true
            } else {
                false
            }
        };
        let wa = weight(ea);
        push(&mut heap, &mut cost, &mut dist, ea.to, (la - sa.along) * wa, la - sa.along);
        if ea.flags & ONEWAY == 0 {
            push(&mut heap, &mut cost, &mut dist, ea.from, sa.along * wa, sa.along);
        }
        let wb = weight(eb);
        // Total cost, last node, and whether it enters b's edge at its from node.
        let mut best = (direct.as_ref().map_or(f64::INFINITY, |d| d.0), u32::MAX, false);
        let mut late_too_far = false;
        while let Some(Item(f, u)) = heap.pop() {
            if f >= best.0 {
                break;
            }
            let (cu, du) = (cost[u as usize], dist[u as usize]);
            if f > cu + h(u) + 1e-9 {
                continue; // stale entry
            }
            for (enter_from, rest) in [(eb.from, sb.along), (eb.to, lb - sb.along)] {
                if u == enter_from && (enter_from == eb.from || eb.flags & ONEWAY == 0) {
                    if du + rest > max_m {
                        late_too_far = true;
                    } else if cu + rest * wb < best.0 {
                        best = (cu + rest * wb, u, enter_from == eb.from);
                    }
                }
            }
            for k in self.adj_start[u as usize]..self.adj_start[u as usize + 1] {
                let (ei, forward) = self.adj[k as usize];
                let e = &self.g.edges[ei as usize];
                if !forward && e.flags & ONEWAY != 0 {
                    continue;
                }
                let v = if forward { e.to } else { e.from };
                let len = e.length as f64;
                if push(&mut heap, &mut cost, &mut dist, v, cu + len * weight(e), du + len) {
                    prev[v as usize] = Some((ei, forward));
                }
            }
        }
        drop(push);
        if best.1 == u32::MAX {
            return match direct {
                Some((_, out)) => Ok(out),
                None => Err(if too_far || late_too_far { Fail::TooFar } else { Fail::NoRoad }),
            };
        }
        // Walk back from b's edge to a's edge, then lay the points out from a to b.
        let mut legs = vec![];
        let mut node = best.1;
        while let Some((ei, forward)) = prev[node as usize] {
            legs.push((ei, forward));
            let e = &self.g.edges[ei as usize];
            node = if forward { e.from } else { e.to };
            if legs.len() > n {
                return Err(Fail::NoRoad); // a cycle would mean a bug; never loop forever
            }
        }
        let pa = self.points(sa.edge);
        let mut out = vec![sa.point];
        if node == ea.to {
            out.extend_from_slice(&pa[sa.seg + 1..]);
        } else {
            out.extend(pa[..=sa.seg].iter().rev());
        }
        for &(ei, forward) in legs.iter().rev() {
            let pts = self.points(ei);
            if forward {
                out.extend_from_slice(&pts[1..]);
            } else {
                out.extend(pts[..pts.len() - 1].iter().rev());
            }
        }
        let pb = self.points(sb.edge);
        if best.2 {
            out.extend_from_slice(&pb[1..=sb.seg]);
        } else {
            out.extend(pb[sb.seg + 1..pb.len() - 1].iter().rev());
        }
        out.push(sb.point);
        out.dedup();
        Ok(out)
    }

    /// Road lines inside a box, by class, as segment pairs of (lon, lat) in degrees, drawn on a grid of tol
    /// microdegrees: points snap to the centre of their cell and each segment between two cells is given once.
    /// Roads stay joined (they meet in the same cell), and a whole-country view stays light.
    pub fn lines(&self, area: [i32; 4], tol: i32, max_class: u8) -> Vec<Vec<(f32, f32)>> {
        let tol = tol.max(1);
        let cell = |p: (i32, i32)| (p.0.div_euclid(tol), p.1.div_euclid(tol));
        let centre = |c: (i32, i32)| (((c.1 as f64 + 0.5) * tol as f64 * 1e-6) as f32, ((c.0 as f64 + 0.5) * tol as f64 * 1e-6) as f32);
        let mut out = vec![vec![]; 10];
        let mut seen: std::collections::HashSet<((i32, i32), (i32, i32))> = std::collections::HashSet::new();
        for (i, e) in self.g.edges.iter().enumerate() {
            let b = self.boxes[i];
            if e.class > max_class || b[2] < area[0] || b[0] > area[2] || b[3] < area[1] || b[1] > area[3] {
                continue;
            }
            let lines = &mut out[(e.class as usize).min(9)];
            let mut prev = cell(self.g.nodes[e.from as usize]);
            for p in Self::points_of(&self.g, e).skip(1) {
                let c = cell(p);
                if c != prev {
                    if seen.insert((prev.min(c), prev.max(c))) {
                        lines.push(centre(prev));
                        lines.push(centre(c));
                    }
                    prev = c;
                }
            }
        }
        out
    }
}

#[derive(PartialEq)]
struct Item(f64, u32);
impl Eq for Item {}
impl Ord for Item {
    fn cmp(&self, o: &Self) -> Ordering {
        o.0.total_cmp(&self.0) // smallest estimate first
    }
}
impl PartialOrd for Item {
    fn partial_cmp(&self, o: &Self) -> Option<Ordering> {
        Some(self.cmp(o))
    }
}

fn micro(lat: f64, lon: f64) -> (i32, i32) {
    ((lat * 1e6).round() as i32, (lon * 1e6).round() as i32)
}

/// Big roads of the whole pack, and every road of the tiles loaded, for the route editor.
#[derive(GodotClass)]
#[class(base = RefCounted, init)]
struct RoadRouter {
    coarse: Option<Net>,
    tiles: HashMap<String, Graph>,
    fine: Option<Net>, // the loaded tiles as one graph, rebuilt when they change
}

impl RoadRouter {
    fn net(&mut self, fine: bool) -> Option<&Net> {
        if fine && self.fine.is_none() && !self.tiles.is_empty() {
            self.fine = Some(Net::merge(&self.tiles.values().collect::<Vec<_>>()));
        }
        if fine { self.fine.as_ref() } else { self.coarse.as_ref() }
    }
}

#[godot_api]
impl RoadRouter {
    /// roads/coarse.bin of a format 2 pack. False when the bytes are not a road graph.
    #[func]
    fn load_coarse(&mut self, bytes: PackedByteArray) -> bool {
        self.coarse = Graph::decode(bytes.as_slice()).map(Net::new);
        self.coarse.is_some()
    }

    /// roads/<name>.bin. False when the bytes are not a road graph.
    #[func]
    fn load_tile(&mut self, name: GString, bytes: PackedByteArray) -> bool {
        let Some(g) = Graph::decode(bytes.as_slice()) else { return false };
        self.tiles.insert(name.to_string(), g);
        self.fine = None;
        true
    }

    #[func]
    fn drop_tile(&mut self, name: GString) {
        if self.tiles.remove(&name.to_string()).is_some() {
            self.fine = None;
        }
    }

    #[func]
    fn loaded_tiles(&self) -> PackedStringArray {
        self.tiles.keys().map(|k| GString::from(k.as_str())).collect()
    }

    /// The nearest road point as Vector2(lat, lon) in a PackedFloat64Array [lat, lon] (float precision), empty when none.
    #[func]
    fn snap(&mut self, lat: f64, lon: f64, fine: bool) -> PackedFloat64Array {
        match self.net(fine).and_then(|n| n.snap(micro(lat, lon))) {
            Some(s) => PackedFloat64Array::from(&[s.point.0 as f64 * 1e-6, s.point.1 as f64 * 1e-6][..]),
            None => PackedFloat64Array::new(),
        }
    }

    /// {points: PackedFloat64Array [lat, lon, lat, lon…], error: "" | "no_road" | "too_far"}.
    #[func]
    fn route(&mut self, lat1: f64, lon1: f64, lat2: f64, lon2: f64, fine: bool, max_m: f64) -> VarDictionary {
        let result = match self.net(fine) {
            Some(n) => n.route(micro(lat1, lon1), micro(lat2, lon2), max_m),
            None => Err(Fail::NoRoad),
        };
        let mut d = VarDictionary::new();
        match result {
            Ok(pts) => {
                let flat: Vec<f64> = pts.iter().flat_map(|p| [p.0 as f64 * 1e-6, p.1 as f64 * 1e-6]).collect();
                d.set("points", &PackedFloat64Array::from(flat.as_slice()));
                d.set("error", "");
            }
            Err(f) => {
                d.set("points", &PackedFloat64Array::new());
                d.set("error", if f == Fail::TooFar { "too_far" } else { "no_road" });
            }
        }
        d
    }

    /// Road lines in [south, west, north, east] degrees: one PackedVector2Array of (lon, lat) segment pairs per
    /// class 0–9 (empty above max_class), skipping detail smaller than tol degrees.
    #[func]
    fn lines(&mut self, south: f64, west: f64, north: f64, east: f64, tol: f64, fine: bool, max_class: i32) -> VarArray {
        let mut out = VarArray::new();
        let lines = self.net(fine).map(|n| {
            let (sw, ne) = (micro(south, west), micro(north, east));
            n.lines([sw.0, sw.1, ne.0, ne.1], (tol * 1e6) as i32, max_class.clamp(0, 9) as u8)
        });
        for class in lines.unwrap_or_else(|| vec![vec![]; 10]) {
            let arr: PackedVector2Array = class.iter().map(|&(x, y)| Vector2::new(x, y)).collect();
            out.push(&arr.to_variant());
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use graph::Run;

    const P: u8 = PAVED;

    fn net(runs: &[Run]) -> Net {
        Net::new(Graph::from_runs(runs))
    }

    /// A square of roads 1 km a side at 45° N: south side a track, the other three sides paved.
    fn square(track_class: u8) -> Vec<Run> {
        let (s, w, n, e) = (45_000_000, 6_000_000, 45_009_000, 6_012_700);
        vec![
            (track_class, 0, vec![(s, w), (s, e)]),
            (3, P, vec![(s, w), (n, w)]),
            (3, P, vec![(n, w), (n, e)]),
            (3, P, vec![(n, e), (s, e)]),
        ]
    }

    #[test]
    fn snaps_to_the_nearest_road() {
        let n = net(&square(8));
        let s = n.snap((45_004_500, 5_999_000)).unwrap();
        assert_eq!(s.point, (45_004_500, 6_000_000));
        assert!((s.off - 78.7).abs() < 2.0, "{}", s.off);
    }

    #[test]
    fn prefers_paved_over_a_shorter_track() {
        let n = net(&square(8));
        // From the south-west corner to the south-east corner: the track is 1 km, round the paved sides 3 km at 1.1
        // against 1 km at 3 × 1.5: paved wins.
        let way = n.route((45_000_000, 6_000_000), (45_000_000, 6_012_700), 10_000.0).unwrap();
        assert!(way.contains(&(45_009_000, 6_000_000)) && way.contains(&(45_009_000, 6_012_700)), "{way:?}");
        // A residential road there instead of the track: straight along it.
        let n = net(&square(4));
        let way = n.route((45_000_000, 6_000_000), (45_000_000, 6_012_700), 10_000.0).unwrap();
        assert_eq!(way.len(), 2, "{way:?}");
    }

    #[test]
    fn keeps_one_way_roads_forward() {
        let mut runs = square(4);
        runs[0].1 |= ONEWAY; // the south side, west to east only
        let n = net(&runs);
        let east_to_west = n.route((45_000_000, 6_012_700), (45_000_000, 6_000_000), 10_000.0).unwrap();
        assert!(east_to_west.contains(&(45_009_000, 6_012_700)), "goes round: {east_to_west:?}");
        let west_to_east = n.route((45_000_000, 6_000_000), (45_000_000, 6_012_700), 10_000.0).unwrap();
        assert_eq!(west_to_east.len(), 2);
    }

    #[test]
    fn mid_edge_points() {
        let n = net(&square(4));
        // From the middle of the west side to the middle of the east side.
        let way = n.route((45_004_500, 6_000_000), (45_004_500, 6_012_700), 10_000.0).unwrap();
        assert_eq!((way[0], *way.last().unwrap()), ((45_004_500, 6_000_000), (45_004_500, 6_012_700)));
        assert_eq!(way.len(), 4, "via one corner each side: {way:?}");
        // Backwards along one edge.
        let way = n.route((45_006_000, 6_000_000), (45_002_000, 6_000_000), 10_000.0).unwrap();
        assert_eq!(way, vec![(45_006_000, 6_000_000), (45_002_000, 6_000_000)]);
    }

    #[test]
    fn refuses_unreachable_and_too_far() {
        let mut runs = square(4);
        runs.push((4, P, vec![(46_000_000, 7_000_000), (46_001_000, 7_000_000)]));
        let n = net(&runs);
        assert_eq!(n.route((45_000_000, 6_000_000), (46_000_500, 7_000_000), 1e9), Err(Fail::NoRoad));
        assert_eq!(n.route((45_004_500, 6_000_000), (45_004_500, 6_012_700), 500.0), Err(Fail::TooFar));
    }

    #[test]
    fn crosses_tiles() {
        // One road over 46° N, cut into the two tiles, then searched as one graph.
        let (coarse, tiles) = graph::build(&[(45_900_000, 6_100_000), (46_100_000, 6_300_000)], &[(3, P, vec![0, 1])]);
        assert!(coarse.edges.is_empty());
        let n = Net::merge(&tiles.values().collect::<Vec<_>>());
        let way = n.route((45_900_000, 6_100_000), (46_100_000, 6_300_000), 1e6).unwrap();
        assert_eq!(way, vec![(45_900_000, 6_100_000), (46_000_000, 6_200_000), (46_100_000, 6_300_000)]);
    }

    #[test]
    fn lines_by_class_and_box() {
        let n = net(&square(8));
        let l = n.lines([45_000_000, 5_000_000, 46_000_000, 7_000_000], 0, 9);
        assert_eq!((l[8].len(), l[3].len()), (2, 6));
        assert!(n.lines([45_000_000, 5_000_000, 46_000_000, 7_000_000], 0, 5)[8].is_empty(), "tracks left out");
        assert!(n.lines([40_000_000, 0, 41_000_000, 1_000_000], 0, 9).iter().all(|c| c.is_empty()));
    }
}
