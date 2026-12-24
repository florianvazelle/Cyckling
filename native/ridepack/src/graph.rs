//! Road graphs of pack format 2 (FORMAT.md): junction nodes, and edges that carry the shape between them.
//! No dependencies: the game's router in native/ble includes this file to decode what the builder encodes.

pub const MAGIC: &[u8; 4] = b"RPG2";
pub const ONEWAY: u8 = 1;
pub const PAVED: u8 = 8;
const DEG: i32 = 1_000_000; // microdegrees in a degree

#[derive(Clone, Debug, PartialEq)]
pub struct Edge {
    pub from: u32,
    pub to: u32,
    pub class: u8,
    pub flags: u8,
    pub length: f32, // metres along the shape
    pub shape: Vec<(i32, i32)>, // points strictly between from and to, microdegrees
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Graph {
    pub nodes: Vec<(i32, i32)>, // microdegrees (lat, lon)
    pub edges: Vec<Edge>,
}

/// One road piece: class, flags and its points in order, ends included.
pub type Run = (u8, u8, Vec<(i32, i32)>);

pub fn metres(a: (i32, i32), b: (i32, i32)) -> f64 {
    let (la1, lo1, la2, lo2) = (a.0 as f64 * 1e-6, a.1 as f64 * 1e-6, b.0 as f64 * 1e-6, b.1 as f64 * 1e-6);
    let dlat = (la2 - la1).to_radians();
    let dlon = (lo2 - lo1).to_radians();
    let h = (dlat / 2.0).sin().powi(2) + la1.to_radians().cos() * la2.to_radians().cos() * (dlon / 2.0).sin().powi(2);
    2.0 * 6_371_000.0 * h.sqrt().asin()
}

/// The 1°×1° tile holding a point: (south, west) in whole degrees.
pub fn tile_of(p: (i32, i32)) -> (i32, i32) {
    (p.0.div_euclid(DEG), p.1.div_euclid(DEG))
}

impl Graph {
    /// Junctions are run ends and points used more than once; runs are split there into edges.
    pub fn from_runs(runs: &[Run]) -> Graph {
        let mut uses: std::collections::HashMap<(i32, i32), u32> = std::collections::HashMap::new();
        for (_, _, pts) in runs {
            for (k, p) in pts.iter().enumerate() {
                *uses.entry(*p).or_default() += if k == 0 || k == pts.len() - 1 { 2 } else { 1 };
            }
        }
        let mut index: std::collections::HashMap<(i32, i32), u32> = std::collections::HashMap::new();
        let mut g = Graph::default();
        let mut node = |g: &mut Graph, p: (i32, i32)| {
            *index.entry(p).or_insert_with(|| {
                g.nodes.push(p);
                g.nodes.len() as u32 - 1
            })
        };
        for (class, flags, pts) in runs {
            let mut start = 0;
            for k in 1..pts.len() {
                if uses[&pts[k]] < 2 {
                    continue;
                }
                let (from, to) = (node(&mut g, pts[start]), node(&mut g, pts[k]));
                let length = pts[start..=k].windows(2).map(|w| metres(w[0], w[1])).sum::<f64>() as f32;
                if from != to || k > start + 1 {
                    g.edges.push(Edge { from, to, class: *class, flags: *flags, length, shape: pts[start + 1..k].to_vec() });
                }
                start = k;
            }
        }
        g
    }

    /// Varints throughout; all edge headers come before all shapes, which deflates about 2% smaller than interleaving them.
    pub fn encode(&self) -> Vec<u8> {
        let mut out = MAGIC.to_vec();
        let mut shapes = vec![];
        let put = |out: &mut Vec<u8>, prev: &mut (i32, i32), p: (i32, i32)| {
            varint(out, zigzag(p.0 as i64 - prev.0 as i64));
            varint(out, zigzag(p.1 as i64 - prev.1 as i64));
            *prev = p;
        };
        varint(&mut out, self.nodes.len() as u64);
        let mut prev = (0, 0);
        for &p in &self.nodes {
            put(&mut out, &mut prev, p);
        }
        varint(&mut out, self.edges.len() as u64);
        let mut prev_from = 0;
        for e in &self.edges {
            assert!(e.class < 16 && e.flags < 16, "class and flags share one byte");
            varint(&mut out, zigzag(e.from as i64 - prev_from as i64));
            varint(&mut out, zigzag(e.to as i64 - e.from as i64));
            out.push(e.class | e.flags << 4);
            varint(&mut out, e.shape.len() as u64);
            prev_from = e.from;
            let mut prev = self.nodes[e.from as usize];
            for &p in &e.shape {
                put(&mut shapes, &mut prev, p);
            }
        }
        out.extend(shapes);
        out
    }

    /// None when the bytes are not a whole, consistent graph. Lengths are recomputed from the points, as from_runs does.
    pub fn decode(b: &[u8]) -> Option<Graph> {
        if b.get(..4)? != MAGIC {
            return None;
        }
        let mut r = Reader { b, k: 4 };
        let n = r.size()?;
        let mut g = Graph { nodes: Vec::with_capacity(n), edges: vec![] };
        let mut prev = (0i32, 0i32);
        for _ in 0..n {
            prev = r.point(prev)?;
            g.nodes.push(prev);
        }
        let e = r.size()?;
        let mut heads = Vec::with_capacity(e);
        let mut from = 0i64;
        for _ in 0..e {
            from += r.signed()?;
            let to = from + r.signed()?;
            let byte = r.byte()?;
            let count = r.size()?;
            if from < 0 || to < 0 || from as usize >= n || to as usize >= n {
                return None;
            }
            heads.push((from as u32, to as u32, byte, count));
        }
        g.edges.reserve(e);
        for (from, to, byte, count) in heads {
            let mut pts = vec![g.nodes[from as usize]];
            for _ in 0..count {
                pts.push(r.point(*pts.last().unwrap())?);
            }
            pts.push(g.nodes[to as usize]);
            let length = pts.windows(2).map(|w| metres(w[0], w[1])).sum::<f64>() as f32;
            let shape = pts[1..pts.len() - 1].to_vec();
            g.edges.push(Edge { from, to, class: byte & 15, flags: byte >> 4, length, shape });
        }
        (r.k == b.len()).then_some(g)
    }
}

struct Reader<'a> {
    b: &'a [u8],
    k: usize,
}

impl Reader<'_> {
    fn byte(&mut self) -> Option<u8> {
        let v = *self.b.get(self.k)?;
        self.k += 1;
        Some(v)
    }

    fn varint(&mut self) -> Option<u64> {
        let mut v = 0u64;
        for shift in (0..64).step_by(7) {
            let byte = self.byte()?;
            v |= ((byte & 0x7f) as u64) << shift;
            if byte < 0x80 {
                return Some(v);
            }
        }
        None
    }

    /// A count, refused when larger than the bytes could hold, so a bad file cannot ask for a huge allocation.
    fn size(&mut self) -> Option<usize> {
        self.varint().filter(|&v| v <= self.b.len() as u64).map(|v| v as usize)
    }

    fn signed(&mut self) -> Option<i64> {
        self.varint().map(|v| (v >> 1) as i64 ^ -((v & 1) as i64))
    }

    fn point(&mut self, prev: (i32, i32)) -> Option<(i32, i32)> {
        Some(((prev.0 as i64 + self.signed()?) as i32, (prev.1 as i64 + self.signed()?) as i32))
    }
}

fn varint(out: &mut Vec<u8>, mut v: u64) {
    while v >= 0x80 {
        out.push(v as u8 | 0x80);
        v >>= 7;
    }
    out.push(v as u8);
}

fn zigzag(v: i64) -> u64 {
    ((v << 1) ^ (v >> 63)) as u64
}

/// Cuts a polyline where it crosses whole-degree lines, giving each piece with the tile it lies in.
/// The cut point is computed once, so the pieces on both sides of a line end at the same point.
pub fn cut(pts: &[(i32, i32)]) -> Vec<((i32, i32), Vec<(i32, i32)>)> {
    let mut all = vec![pts[0]];
    for w in pts.windows(2) {
        let (p, q) = (w[0], w[1]);
        let mut ts: Vec<(f64, (i32, i32))> = vec![];
        for axis in 0..2 {
            let (a, b) = if axis == 0 { (p.0, q.0) } else { (p.1, q.1) };
            let (lo, hi) = (a.min(b), a.max(b));
            let mut line = (lo.div_euclid(DEG) + 1) * DEG;
            while line < hi {
                if line > lo {
                    let t = (line - a) as f64 / (b - a) as f64;
                    let other = |u: i32, v: i32| (u as f64 + t * (v - u) as f64).round() as i32;
                    ts.push((t, if axis == 0 { (line, other(p.1, q.1)) } else { (other(p.0, q.0), line) }));
                }
                line += DEG;
            }
        }
        ts.sort_by(|x, y| x.0.total_cmp(&y.0));
        for (_, c) in ts {
            if *all.last().unwrap() != c {
                all.push(c);
            }
        }
        if *all.last().unwrap() != q {
            all.push(q);
        }
    }
    let mid = |a: (i32, i32), b: (i32, i32)| tile_of((((a.0 as i64 + b.0 as i64) / 2) as i32, ((a.1 as i64 + b.1 as i64) / 2) as i32));
    let mut pieces: Vec<((i32, i32), Vec<(i32, i32)>)> = vec![];
    for w in all.windows(2) {
        let t = mid(w[0], w[1]);
        match pieces.last_mut() {
            Some((tile, piece)) if *tile == t => piece.push(w[1]),
            _ => pieces.push((t, vec![w[0], w[1]])),
        }
    }
    pieces
}

/// The pack's graphs from its roads: big roads (classes 0–1) of the whole area, and every road per tile.
pub fn build(nodes: &[(i32, i32)], ways: &[(u8, u8, Vec<u32>)]) -> (Graph, std::collections::BTreeMap<(i32, i32), Graph>) {
    let points = |ids: &Vec<u32>| ids.iter().map(|&i| nodes[i as usize]).collect::<Vec<_>>();
    let coarse: Vec<Run> = ways.iter().filter(|w| w.0 <= 1).map(|w| (w.0, w.1, points(&w.2))).collect();
    let mut per_tile: std::collections::BTreeMap<(i32, i32), Vec<Run>> = std::collections::BTreeMap::new();
    for (class, flags, ids) in ways {
        for (tile, piece) in cut(&points(ids)) {
            per_tile.entry(tile).or_default().push((*class, *flags, piece));
        }
    }
    (Graph::from_runs(&coarse), per_tile.into_iter().map(|(t, runs)| (t, Graph::from_runs(&runs))).collect())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn round_trip() {
        let runs = vec![
            (3, PAVED, vec![(45_000_000, 6_000_000), (45_001_000, 6_001_000), (45_002_000, 6_000_000)]),
            (8, ONEWAY, vec![(45_002_000, 6_000_000), (45_003_000, 6_003_000)]),
        ];
        let g = Graph::from_runs(&runs);
        assert_eq!(g.nodes.len(), 3, "the shape point is not a junction");
        assert_eq!(g.edges[0].shape, vec![(45_001_000, 6_001_000)]);
        assert!((g.edges[0].length - 2.0 * metres((45_000_000, 6_000_000), (45_001_000, 6_001_000)) as f32).abs() < 0.1);
        let bin = g.encode();
        assert_eq!(Graph::decode(&bin), Some(g));
        assert_eq!(Graph::decode(&bin[..bin.len() - 1]), None, "truncated");
        assert_eq!(Graph::decode(&[&bin[..], &[0]].concat()), None, "trailing byte");
    }

    #[test]
    fn decoded_lengths_are_the_built_ones() {
        // Edges going west and south too, so deltas and node steps are negative; one crosses into another tile.
        let nodes = vec![(45_900_000, 6_100_000), (45_950_123, 6_150_456), (46_100_000, 6_300_000), (45_950_000, 6_400_000), (45_800_001, 5_999_999)];
        let ways = vec![(0, PAVED | ONEWAY, vec![0, 1, 2]), (9, 0, vec![3, 1, 4, 0]), (4, PAVED, vec![4, 3])];
        let (coarse, tiles) = build(&nodes, &ways);
        for g in std::iter::once(&coarse).chain(tiles.values()) {
            let back = Graph::decode(&g.encode()).unwrap();
            assert_eq!(back.edges.iter().map(|e| e.length).collect::<Vec<_>>(), g.edges.iter().map(|e| e.length).collect::<Vec<_>>());
            assert_eq!(&back, g);
        }
    }

    #[test]
    fn crossing_splits_at_the_junction() {
        let runs = vec![
            (2, PAVED, vec![(0, 0), (0, 10), (0, 20)]),
            (4, PAVED, vec![(-10, 10), (0, 10), (10, 10)]),
        ];
        let g = Graph::from_runs(&runs);
        assert_eq!(g.edges.len(), 4);
        assert_eq!(g.nodes.len(), 5);
    }

    #[test]
    fn cut_on_tile_edge() {
        // A road from 45.9° N to 46.1° N: two pieces meeting on the 46° line at the same point.
        let pieces = cut(&[(45_900_000, 6_100_000), (46_100_000, 6_300_000)]);
        assert_eq!(pieces.len(), 2);
        assert_eq!((pieces[0].0, pieces[1].0), ((45, 6), (46, 6)));
        let edge = *pieces[0].1.last().unwrap();
        assert_eq!(edge, (46_000_000, 6_200_000));
        assert_eq!(pieces[1].1[0], edge);
        // Across a corner and backwards.
        let pieces = cut(&[(46_100_000, 7_100_000), (45_900_000, 6_900_000)]);
        assert_eq!(pieces.iter().map(|p| p.0).collect::<Vec<_>>(), vec![(46, 7), (45, 6)], "diagonal through the corner point");
        assert!(cut(&[(45_500_000, 6_500_000), (45_600_000, 6_600_000)]).len() == 1);
    }

    #[test]
    fn primary_in_both_graphs_along_the_same_points() {
        let nodes = vec![(45_900_000, 6_100_000), (45_950_000, 6_150_000), (46_100_000, 6_300_000), (45_950_000, 6_400_000)];
        let ways = vec![(0, PAVED, vec![0, 1, 2]), (4, PAVED, vec![1, 3])];
        let (coarse, tiles) = build(&nodes, &ways);
        assert_eq!(coarse.edges.len(), 1, "only the primary");
        assert!(coarse.nodes.contains(&nodes[0]) && coarse.nodes.contains(&nodes[2]));
        let south = &tiles[&(45, 6)];
        let north = &tiles[&(46, 6)];
        assert!(south.nodes.contains(&nodes[1]), "the junction with the residential road");
        assert!(south.nodes.contains(&(46_000_000, 6_200_000)) && north.nodes.contains(&(46_000_000, 6_200_000)), "same cut point both sides");
        for g in [south, north] {
            for e in &g.edges {
                for p in &e.shape {
                    assert!(coarse.edges[0].shape.contains(p) || nodes.contains(p));
                }
            }
        }
    }
}
