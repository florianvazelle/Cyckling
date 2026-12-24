//! Heights tiles: Copernicus GLO-90 GeoTIFF in, `RPH1` delta tiles out (see FORMAT.md).

use std::io::Cursor;
use tiff::decoder::{Decoder, DecodingResult};
use tiff::tags::Tag;

pub struct Tile {
    pub width: u16,
    pub height: u16,
    pub data: Vec<i16>, // whole metres, row by row from the north edge
}

/// `N45E006` for the tile whose south-west corner is 45°N 6°E.
pub fn tile_name(lat: i32, lon: i32) -> String {
    format!("{}{:02}{}{:03}", if lat < 0 { 'S' } else { 'N' }, lat.abs(), if lon < 0 { 'W' } else { 'E' }, lon.abs())
}

/// Public Copernicus DEM GLO-90 tile on AWS open data.
pub fn cog_url(lat: i32, lon: i32) -> String {
    let id = format!(
        "Copernicus_DSM_COG_30_{}{:02}_00_{}{:03}_00_DEM",
        if lat < 0 { 'S' } else { 'N' },
        lat.abs(),
        if lon < 0 { 'W' } else { 'E' },
        lon.abs()
    );
    format!("https://copernicus-dem-90m.s3.amazonaws.com/{id}/{id}.tif")
}

pub fn encode(tile: &Tile) -> Vec<u8> {
    let (w, h) = (tile.width as usize, tile.height as usize);
    let mut out = Vec::with_capacity(8 + 2 * w * h);
    out.extend_from_slice(b"RPH1");
    out.extend_from_slice(&tile.width.to_le_bytes());
    out.extend_from_slice(&tile.height.to_le_bytes());
    for i in 0..h {
        for j in 0..w {
            let v = tile.data[i * w + j];
            let prev = if j > 0 { tile.data[i * w + j - 1] } else if i > 0 { tile.data[(i - 1) * w] } else { 0 };
            out.extend_from_slice(&v.wrapping_sub(prev).to_le_bytes());
        }
    }
    out
}

pub const SHADE: u16 = 256;

/// Relief shading of a tile for the map, `RPS1` (FORMAT.md): size×size grey levels, lit from the north-west.
pub fn shade(tile: &Tile, lat: i32, size: u16) -> Vec<u8> {
    let (w, h, n) = (tile.width as usize, tile.height as usize, size as usize);
    let at = |i: f64, j: f64| {
        let (i, j) = ((i.max(0.0) as usize).min(h - 1), (j.max(0.0) as usize).min(w - 1));
        tile.data[i * w + j] as f64
    };
    let (sy, sx) = (h as f64 / n as f64, w as f64 / n as f64);
    let dy = 110_574.0 / h as f64 * sy;
    let dx = 111_320.0 * ((lat as f64 + 0.5).to_radians().cos()) / w as f64 * sx;
    let (az, alt) = (315f64.to_radians(), 45f64.to_radians());
    let mut out = Vec::with_capacity(8 + n * n);
    out.extend_from_slice(b"RPS1");
    out.extend_from_slice(&size.to_le_bytes());
    out.extend_from_slice(&size.to_le_bytes());
    for r in 0..n {
        for c in 0..n {
            let (i, j) = ((r as f64 + 0.5) * sy, (c as f64 + 0.5) * sx);
            let gx = (at(i, j + sx) - at(i, j - sx)) / (2.0 * dx); // rises eastward
            let gy = (at(i - sy, j) - at(i + sy, j)) / (2.0 * dy); // rises northward
            // Surface normal (east, north, up) against the sun's direction from azimuth 315°, altitude 45°.
            let norm = (gx * gx + gy * gy + 1.0).sqrt();
            let sun = (az.sin() * alt.cos(), az.cos() * alt.cos(), alt.sin());
            let lit = (-gx * sun.0 - gy * sun.1 + sun.2) / norm;
            out.push((lit.clamp(0.0, 1.0) * 255.0) as u8);
        }
    }
    out
}

#[cfg(test)]
pub fn decode(bytes: &[u8]) -> Option<Tile> {
    if bytes.len() < 8 || &bytes[..4] != b"RPH1" {
        return None;
    }
    let width = u16::from_le_bytes([bytes[4], bytes[5]]);
    let height = u16::from_le_bytes([bytes[6], bytes[7]]);
    let (w, h) = (width as usize, height as usize);
    if bytes.len() != 8 + 2 * w * h {
        return None;
    }
    let mut data = vec![0i16; w * h];
    for i in 0..h {
        for j in 0..w {
            let k = 8 + 2 * (i * w + j);
            let delta = i16::from_le_bytes([bytes[k], bytes[k + 1]]);
            let prev = if j > 0 { data[i * w + j - 1] } else if i > 0 { data[(i - 1) * w] } else { 0 };
            data[i * w + j] = prev.wrapping_add(delta);
        }
    }
    Some(Tile { width, height, data })
}

/// Reads a GLO-90 tile. Its first pixel centre must sit on the tile's north-west corner, as FORMAT.md expects.
pub fn from_cog(bytes: &[u8], lat: i32, lon: i32) -> Result<Tile, String> {
    let mut dec = Decoder::new(Cursor::new(bytes)).map_err(|e| e.to_string())?;
    let (w, h) = dec.dimensions().map_err(|e| e.to_string())?;
    let tie = dec.get_tag_f64_vec(Tag::Unknown(33922)).map_err(|e| format!("no tie point: {e}"))?;
    let scale = dec.get_tag_f64_vec(Tag::Unknown(33550)).map_err(|e| format!("no pixel scale: {e}"))?;
    // GTRasterTypeGeoKey (1025): 2 is pixel-is-point (Copernicus), where the tie point is the first pixel's centre;
    // otherwise it is the pixel's outer corner and the centre is half a pixel in.
    let keys = dec.get_tag_u16_vec(Tag::Unknown(34735)).unwrap_or_default();
    let is_point = keys.chunks(4).skip(1).any(|k| k.len() == 4 && k[0] == 1025 && k[3] == 2);
    let half = if is_point { 0.0 } else { 0.5 };
    let (x0, y0) = (tie[3] + scale[0] * half, tie[4] - scale[1] * half);
    if (x0 - lon as f64).abs() > 1e-6 || (y0 - (lat + 1) as f64).abs() > 1e-6 {
        return Err(format!("first pixel centre at {x0}, {y0}, not on the corner {lon}, {}", lat + 1));
    }
    let values: Vec<f32> = match dec.read_image().map_err(|e| e.to_string())? {
        DecodingResult::F32(v) => v,
        _ => return Err("not float32 heights".into()),
    };
    let data = values
        .iter()
        .map(|&v| if v.is_finite() && v > -1000.0 { v.round().clamp(-500.0, 9000.0) as i16 } else { 0 })
        .collect();
    Ok(Tile { width: w as u16, height: h as u16, data })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names() {
        assert_eq!(tile_name(45, 6), "N45E006");
        assert_eq!(tile_name(-1, -72), "S01W072");
        assert!(cog_url(45, 6).ends_with("Copernicus_DSM_COG_30_N45_00_E006_00_DEM.tif"));
    }

    #[test]
    fn round_trip() {
        let (w, h) = (37u16, 23u16);
        let data = (0..w as i32 * h as i32).map(|k| ((k * 7919) % 4000 - 300) as i16).collect::<Vec<_>>();
        let tile = Tile { width: w, height: h, data: data.clone() };
        let bytes = encode(&tile);
        assert_eq!(bytes.len(), 8 + 2 * 37 * 23);
        assert_eq!(decode(&bytes).unwrap().data, data);
        assert!(decode(&bytes[..bytes.len() - 1]).is_none());
    }

    /// RIDEPACK_COG=/path/to/N45E006.tif cargo test real_tile -- --nocapture
    #[test]
    fn real_tile() {
        let Ok(path) = std::env::var("RIDEPACK_COG") else { return };
        let bytes = std::fs::read(&path).unwrap();
        let mut dec = Decoder::new(Cursor::new(&bytes[..])).unwrap();
        let DecodingResult::F32(src) = dec.read_image().unwrap() else { panic!() };
        let tile = from_cog(&bytes, 45, 6).unwrap();
        let back = decode(&encode(&tile)).unwrap();
        let mut k = 12345usize;
        for _ in 0..100 {
            k = (k * 1103515245 + 12345) % back.data.len();
            assert!((back.data[k] as f32 - src[k]).abs() <= 1.0, "at {k}: {} vs {}", back.data[k], src[k]);
        }
        println!("{}x{}, max {}", tile.width, tile.height, tile.data.iter().max().unwrap());
    }
}
