"""Paints the world's textures with numpy: the scenery atlas, the terrain layers, the asphalt and the noise tiles.

Run: blender --background --factory-startup --python tools/make_textures.py -- assets/textures
Blender is only the PNG writer (it ships numpy; Pillow is not installed). make_models.py imports CELLS and cell_uv
to map model UVs into the atlas.
"""
import os
import sys

import numpy as np

ATLAS = 1024
GRID = 128  # atlas cells are whole multiples of this
PAD = 8  # each cell's edge pixels are repeated this far out, so mipmaps don't bleed between cells
## Atlas cells: name -> (column, row, width, height) in GRID units, row 0 at the top.
CELLS = {
    "plaster": (0, 0, 2, 2), "plaster_ochre": (2, 0, 2, 2), "stone": (4, 0, 2, 2), "brick": (6, 0, 2, 2),
    "roof_red": (0, 2, 2, 2), "roof_slate": (2, 2, 2, 2), "timber": (4, 2, 2, 2), "broadleaf": (6, 2, 2, 2),
    "pine": (0, 4, 2, 2), "birch_leaves": (2, 4, 2, 2),
    "bark": (4, 4, 1, 1), "bark_birch": (5, 4, 1, 1), "window": (6, 4, 1, 1), "door": (7, 4, 1, 1),
    "planks": (4, 5, 1, 1), "hay": (5, 5, 1, 1), "concrete": (6, 5, 1, 1), "sign": (7, 5, 1, 1),
    "flowers": (4, 6, 1, 1), "grass_blades": (5, 6, 1, 1), "metal": (6, 6, 1, 1), "leaves_dark": (7, 6, 1, 1),
    "rock": (4, 7, 1, 1), "vine_leaves": (5, 7, 1, 1), "white": (6, 7, 1, 1), "dark": (7, 7, 1, 1),
}
## Impostor cells, painted by make_models.py from renders of each tree's near model: 8 cells in rows 6 and 7.
IMPOSTORS = [(c, r) for r in (6, 7) for c in range(4)]
## The rider's detail texture (rider_detail.png): light grey cells that the rider's named materials tint. A jersey
## pattern is the plain jersey cell moved by a whole cell, so hoops and stripe sit right of it; their "_light" variants
## (light bands on a 0.55 base, for dark colours) sit three rows down.
RIDER_SIZE = 512
RIDER_CELLS = {
    "jersey": (0, 0, 1, 1), "hoops": (1, 0, 1, 1), "stripe": (2, 0, 1, 1), "skin": (3, 0, 1, 1),
    "fabric": (0, 1, 1, 1), "carbon": (1, 1, 1, 1), "vents": (2, 1, 1, 1), "rubber": (3, 1, 1, 1),
    "lens": (0, 2, 1, 1), "shell": (1, 2, 1, 1), "wool": (2, 2, 1, 1), "metal": (3, 2, 1, 1),
    "tape": (0, 3, 1, 1), "hoops_light": (1, 3, 1, 1), "stripe_light": (2, 3, 1, 1), "plain": (3, 3, 1, 1),
}
PATTERN_BASE = 0.55  # base of the _light pattern cells; the tint is divided by it so the jersey keeps its colour


def cell_uv(name, s, t, cells=CELLS, size=ATLAS):
    """Blender UV for a point (s, t in [0, 1], t up) inside a cell's painted area, away from its padding."""
    col, row, w, h = cells[name]
    x0, y0 = col * GRID + PAD, row * GRID + PAD
    x1, y1 = (col + w) * GRID - PAD, (row + h) * GRID - PAD
    u = (x0 + s * (x1 - x0)) / size
    v_top = (y1 - t * (y1 - y0)) / size  # image rows go down
    return u, 1.0 - v_top  # Blender's V goes up; the glTF export flips it back


# --- noise -----------------------------------------------------------------------------------------------------------

def value_noise(w, h, px, py, rng):
    """Tileable smooth value noise of w x h pixels with px x py lattice cells."""
    lattice = rng.random((py, px))
    x = np.arange(w) * px / w
    y = np.arange(h) * py / h
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    x1, y1 = (x0 + 1) % px, (y0 + 1) % py
    a = lattice[np.ix_(y0, x0)] * (1 - fx) + lattice[np.ix_(y0, x1)] * fx
    b = lattice[np.ix_(y1, x0)] * (1 - fx) + lattice[np.ix_(y1, x1)] * fx
    return a * (1 - fy)[:, None] + b * fy[:, None]


def fbm(w, h, base, octaves, rng, stretch=(1, 1)):
    """Tileable fractal noise in [0, 1]; stretch scales the lattice per axis (streaks along the smaller one)."""
    total = np.zeros((h, w))
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        cells = base * 2 ** o
        total += amp * value_noise(w, h, max(1, round(cells * stretch[0])), max(1, round(cells * stretch[1])), rng)
        norm += amp
        amp *= 0.5
    return total / norm


def cells_noise(w, h, count, rng):
    """Tileable Worley noise: distance to the nearest and second nearest point (in pixels), and the nearest's id."""
    pts = rng.random((count, 2)) * (w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    dx = np.abs(xx[..., None] - pts[:, 0])
    dy = np.abs(yy[..., None] - pts[:, 1])
    d = np.hypot(np.minimum(dx, w - dx), np.minimum(dy, h - dy))
    order = np.argsort(d, axis=-1)
    f1 = np.take_along_axis(d, order[..., :1], -1)[..., 0]
    f2 = np.take_along_axis(d, order[..., 1:2], -1)[..., 0]
    return f1, f2, order[..., 0]


def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def rgba(rgb, alpha=None):
    if alpha is None:
        alpha = np.ones(rgb.shape[:2])
    elif (alpha > 0).any():  # see-through pixels take the average colour, so mipmaps fringe green, not black
        rgb = rgb.copy()
        rgb[alpha == 0] = rgb[alpha > 0].mean(axis=0)
    return np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)])


def col(hexstr):
    return np.array([int(hexstr[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def shade(base, n, amount):
    """base colour times (1 + amount * (n - 0.5)), per pixel."""
    return base * (1 + amount * (n[..., None] - 0.5))


# --- terrain, road and noise tiles -----------------------------------------------------------------------------------

def grass(s, rng):
    patches = fbm(s, s, 4, 4, rng)
    blades = fbm(s, s, 32, 2, rng)
    c = mix(col("6f9a3e"), col("8fb24c"), patches)
    return rgba(shade(c, blades, 0.35))


def dirt(s, rng):
    n = fbm(s, s, 4, 5, rng)
    f1, _, _ = cells_noise(s, s, 90, rng)
    pebble = np.clip(1 - f1 / 4.0, 0, 1)
    c = mix(col("8a6a45"), col("a8885c"), n)
    return rgba(mix(c, col("c2b49a"), pebble * 0.7))


def rock(s, rng):
    n = fbm(s, s, 3, 5, rng)
    f1, f2, _ = cells_noise(s, s, 14, rng)
    crack = np.clip((f2 - f1) / 2.0, 0, 1)
    strata = 0.5 + 0.5 * np.sin(np.arange(s)[:, None] / s * np.pi * 2 * 6 + n * 4)
    c = mix(col("7c7a76"), col("a29d93"), n * 0.6 + strata * 0.4)
    return rgba(c * (0.82 + 0.18 * crack[..., None]))  # faint cracks: strong ones read as cobbles


def asphalt_grain(s, rng):
    n = fbm(s, s, 16, 3, rng)
    speck = rng.random((s, s)) > 0.97
    v = 0.78 + 0.22 * n + 0.15 * speck
    return rgba(np.dstack([v, v, v]))


def road_wear(s, rng):
    """R: darker repaired patches, G: cracks (1 = crack)."""
    patches = np.clip((fbm(s, s, 3, 4, rng) - 0.56) * 8, 0, 1)
    f1, f2, _ = cells_noise(s, s, 70, rng)
    lines = np.clip(1 - (f2 - f1) / 2.0, 0, 1)
    keep = fbm(s, s, 5, 3, rng) > 0.45  # only some cell edges crack
    cracks = lines * keep
    return rgba(np.dstack([patches, cracks, np.zeros((s, s))]))


def macro(s, rng):
    n = fbm(s, s, 2, 4, rng)
    v = 0.8 + 0.4 * n  # around 1, so it multiplies the ground colour gently
    return rgba(np.dstack([v, v, v]) / 1.2)


def ridges(w, rng):
    """512 x 4 strip: R rolling hills, G sharp mountain ridges, B a second rolling layer; read along X only."""
    def line(base, octaves):
        return fbm(w, 4, base, octaves, rng)[0]
    hills = line(6, 4)
    sharp = 1 - np.abs(line(8, 5) * 2 - 1)
    sharp = sharp ** 1.8
    other = line(5, 4)
    strip = np.stack([hills, sharp, other], axis=-1)
    return rgba(np.repeat(strip[None], 4, axis=0))


# --- atlas cells -----------------------------------------------------------------------------------------------------

def plaster(w, h, rng, base):
    stain = fbm(w, h, 3, 5, rng)
    fine = fbm(w, h, 24, 2, rng)
    return rgba(shade(shade(np.broadcast_to(base, (h, w, 3)), stain, 0.25), fine, 0.1))


def stone_wall(w, h, rng):
    f1, f2, ids = cells_noise(w, h, 40, rng)
    tint = (ids * 0.6180339) % 1.0
    c = mix(col("b4a58a"), col("8e8778"), tint)
    c = shade(c, fbm(w, h, 12, 3, rng), 0.3)
    mortar = np.clip((f2 - f1) / 3.0, 0, 1)
    bevel = np.clip(f1 / 10.0, 0, 1)  # stones darken toward their edges
    c = c * (1.05 - 0.2 * bevel[..., None])
    return rgba(mix(col("6b655a"), c, mortar))


def brick(w, h, rng):
    rows, per_row = 16, 6
    y = np.arange(h)[:, None] * rows / h
    x = np.arange(w)[None, :] * per_row / w + (np.floor(y) % 2) * 0.5
    bx, by = np.floor(x) % per_row, np.floor(y)
    tint = ((bx * 7.3 + by * 3.1) * 0.6180339) % 1.0
    c = mix(col("a4543a"), col("c27450"), tint)
    c = shade(c, fbm(w, h, 16, 2, rng), 0.25)
    mortar = (np.minimum(x % 1, 1 - x % 1) < 0.04) | (np.minimum(y % 1, 1 - y % 1) < 0.08)
    return rgba(np.where(mortar[..., None], col("d0c6b4"), c))


def roof_tiles(w, h, rng, base, rows, slate):
    y = np.arange(h)[:, None] * rows / h
    per_row = rows * 0.7 if slate else rows
    x = np.arange(w)[None, :] * per_row / w + (np.floor(y) % 2) * 0.5
    fy = y % 1
    if slate:
        edge = fy  # flat slates darken toward their lower edge
    else:
        fx = x % 1
        edge = np.clip(fy + 0.25 * (1 - np.sin(fx * np.pi)), 0, 1)  # rounded tile ends
    tint = ((np.floor(x) * 5.7 + np.floor(y) * 2.3) * 0.6180339) % 1.0
    c = shade(np.broadcast_to(base, (h, w, 3)), tint, 0.25)
    c = c * (1.05 - 0.45 * edge ** 3)[..., None]
    c = shade(c, fbm(w, h, 8, 3, rng), 0.2)
    return rgba(c)


def planks_tex(w, h, rng, base, boards):
    x = np.arange(w)[None, :] * boards / w
    grain = fbm(w, h, 6, 4, rng, (1, 6))
    tint = (np.floor(x) * 0.6180339) % 1.0
    c = shade(np.broadcast_to(base, (h, w, 3)), grain * 0.6 + tint * 0.4, 0.45)
    gap = np.minimum(x % 1, 1 - x % 1) < 0.03
    return rgba(np.where(np.broadcast_to(gap[..., None], c.shape), c * 0.45, c))


def bark(w, h, rng, birch):
    streak = fbm(w, h, 6, 4, rng, (1, 0.15))
    if birch:
        c = shade(np.broadcast_to(col("e8e4da"), (h, w, 3)), streak, 0.15)
        marks = fbm(w, h, 10, 3, rng, (0.3, 2.5)) > 0.68
        return rgba(np.where(marks[..., None], col("2e2a26"), c))
    c = mix(col("4a3626"), col("6e5238"), streak)
    furrow = fbm(w, h, 10, 2, rng, (1, 0.2)) < 0.4
    return rgba(np.where(furrow[..., None], c * 0.55, c))


def leaves(w, h, rng, palette, count, size, needle=False):
    """Leaf cluster card: many small leaves inside a soft round crown, transparent elsewhere."""
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    rgb = np.zeros((h, w, 3))
    alpha = np.zeros((h, w))
    for k in range(count):
        r = np.sqrt(rng.random()) * 0.44
        a = rng.random() * np.pi * 2
        cx, cy = 0.5 + r * np.cos(a), 0.5 + r * np.sin(a)
        angle = rng.random() * np.pi
        if needle:  # pine: needles fan out from the card's top centre
            angle = np.arctan2(cy - 0.05, cx - 0.5)
        ca, sa = np.cos(angle), np.sin(angle)
        dx, dy = xx - cx, yy - cy
        along = dx * ca + dy * sa
        across = -dx * sa + dy * ca
        length, width = (size * 1.6, size * 0.18) if needle else (size, size * 0.55)
        inside = (along / length) ** 2 + (across / width) ** 2 < 1
        depth = r / 0.44  # outer leaves catch the light, inner ones are in the crown's shade
        tone = palette[rng.integers(len(palette))] * (0.62 + 0.45 * depth) * (0.9 + 0.2 * rng.random())
        vein = np.abs(across) < width * 0.12
        rgb[inside] = np.where(vein[inside][..., None], tone * 0.8, tone)
        alpha[inside] = 1
    return rgba(rgb, alpha)


def window(w, h, rng):
    c = np.broadcast_to(col("e6dccb"), (h, w, 3)).copy()  # the wall reveal around it
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    shutter = ((xx < 0.24) | (xx > 0.76)) & (yy > 0.06) & (yy < 0.94)
    slats = (yy * 16 % 1) < 0.25
    green = col("4f7a5c") * (0.85 + 0.2 * fbm(w, h, 8, 2, rng)[..., None])
    c[shutter] = np.where(slats[shutter][..., None], green[shutter] * 0.7, green[shutter])
    frame = (xx > 0.28) & (xx < 0.72) & (yy > 0.08) & (yy < 0.92)
    c[frame] = col("f2efe8")
    glass = frame & (np.abs(xx - 0.5) > 0.02) & (np.abs(yy - 0.5) > 0.02) & (xx > 0.31) & (xx < 0.69) & (yy > 0.11) & (yy < 0.89)
    sky = mix(col("2f3d4c"), col("7f97ad"), np.clip(1 - yy + 0.3 * (xx - 0.5), 0, 1))
    c[glass] = sky[glass]
    sill = (yy > 0.92) & (xx > 0.24) & (xx < 0.76)
    c[sill] = col("c9c1b2")
    return rgba(c)


def door(w, h, rng):
    c = np.broadcast_to(col("d9cdb8"), (h, w, 3)).copy()
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    leaf = (xx > 0.14) & (xx < 0.86) & (yy > 0.05)
    wood = planks_tex(w, h, rng, col("6a3f2a"), 4)[..., :3]
    c[leaf] = wood[leaf]
    panel = leaf & ((np.abs(xx - 0.5) < 0.3) & (((yy > 0.15) & (yy < 0.45)) | ((yy > 0.55) & (yy < 0.9))))
    c[panel] *= 0.82
    knob = (xx - 0.75) ** 2 + (yy - 0.55) ** 2 < 0.0012
    c[knob] = col("c8a54a")
    return rgba(c)


def hay(w, h, rng):
    straw = fbm(w, h, 10, 3, rng, (0.25, 1.5))
    return rgba(mix(col("b8923c"), col("e3c46a"), straw))


def concrete(w, h, rng):
    n = fbm(w, h, 8, 4, rng)
    speck = rng.random((h, w)) > 0.95
    v = col("a9a8a2") * (0.85 + 0.25 * n[..., None]) - 0.08 * speck[..., None]
    return rgba(v)


def sign(w, h, rng):
    """A French direction plate: white with a red border and dark text strokes."""
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    c = np.broadcast_to(col("f4f2ec"), (h, w, 3)).copy()
    border = (xx < 0.08) | (xx > 0.92) | (yy < 0.12) | (yy > 0.88)
    c[border] = col("c1272d")
    text = (yy > 0.38) & (yy < 0.62) & (xx > 0.16) & (xx < 0.84) & ((xx * 22 % 1) < 0.6)
    c[text] = col("2a2a2a")
    return rgba(c)


def flowers(w, h, rng):
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    rgb = np.zeros((h, w, 3))
    alpha = np.zeros((h, w))
    palette = [col("e94f5b"), col("f4d03f"), col("ffffff"), col("9b6fd6"), col("f39c4a")]
    for k in range(26):
        x, top = rng.random() * 0.9 + 0.05, rng.random() * 0.5 + 0.1
        stem = (np.abs(xx - x) < 0.012) & (yy > top)
        rgb[stem], alpha[stem] = col("4c7a32"), 1
        head = (xx - x) ** 2 + (yy - top) ** 2 < (0.025 + 0.02 * rng.random()) ** 2
        rgb[head], alpha[head] = palette[rng.integers(len(palette))], 1
    return rgba(rgb, alpha)


def grass_blades(w, h, rng):
    yy, xx = np.mgrid[0:h, 0:w] / np.array([h, w])[:, None, None]
    rgb = np.zeros((h, w, 3))
    alpha = np.zeros((h, w))
    for k in range(70):
        root, top = rng.random() * 0.96 + 0.02, rng.random() * 0.55 + 0.05
        lean = (rng.random() - 0.5) * 0.25
        t = np.clip((yy - top) / (1 - top), 0, 1)  # 0 at the tip, 1 at the root
        centre = root + lean * (1 - t) ** 2
        blade = (np.abs(xx - centre) < 0.004 + 0.014 * t) & (yy > top)
        tone = mix(col("5e8c34"), col("a9c95a"), rng.random()) * (0.65 + 0.35 * (1 - t))[..., None]
        rgb[blade] = tone[blade]
        alpha[blade] = 1
    return rgba(rgb, alpha)


def flat(w, h, rng, base, amount=0.12):
    return rgba(shade(np.broadcast_to(base, (h, w, 3)), fbm(w, h, 8, 3, rng), amount))


def paint_cell(name, w, h, rng):
    green = [col("4f7f2e"), col("5f9235"), col("3f6b26"), col("74a440")]
    painters = {
        "plaster": lambda: plaster(w, h, rng, col("eadfc8")),
        "plaster_ochre": lambda: plaster(w, h, rng, col("e0b77a")),
        "stone": lambda: stone_wall(w, h, rng),
        "brick": lambda: brick(w, h, rng),
        "roof_red": lambda: roof_tiles(w, h, rng, col("b8553a"), 14, False),
        "roof_slate": lambda: roof_tiles(w, h, rng, col("4e5763"), 12, True),
        "timber": lambda: planks_tex(w, h, rng, col("8a5d3b"), 8),
        "broadleaf": lambda: leaves(w, h, rng, green, 900, 0.045),
        "pine": lambda: leaves(w, h, rng, [col("2f5a35"), col("3b6b3e"), col("264b2c")], 1400, 0.05, needle=True),
        "birch_leaves": lambda: leaves(w, h, rng, [col("8bb04a"), col("a4c25a"), col("76a03e")], 1100, 0.035),
        "bark": lambda: bark(w, h, rng, False),
        "bark_birch": lambda: bark(w, h, rng, True),
        "window": lambda: window(w, h, rng),
        "door": lambda: door(w, h, rng),
        "planks": lambda: planks_tex(w, h, rng, col("9c7a52"), 5),
        "hay": lambda: hay(w, h, rng),
        "concrete": lambda: concrete(w, h, rng),
        "sign": lambda: sign(w, h, rng),
        "flowers": lambda: flowers(w, h, rng),
        "grass_blades": lambda: grass_blades(w, h, rng),
        "metal": lambda: flat(w, h, rng, col("34433a"), 0.15),
        "leaves_dark": lambda: leaves(w, h, rng, [col("355e2a"), col("2c4f24"), col("41702f")], 300, 0.06),
        "rock": lambda: rock(w, rng),
        "vine_leaves": lambda: leaves(w, h, rng, [col("5a8a30"), col("6e9c38"), col("4c7a2a")], 160, 0.09),
        "white": lambda: flat(w, h, rng, col("f2f0ea"), 0.05),
        "dark": lambda: flat(w, h, rng, col("2b2b2b"), 0.1),
    }
    return painters[name]()


def atlas(rng, cells=CELLS, size=ATLAS, painter=paint_cell):
    img = np.zeros((size, size, 4))
    for name, (c, r, w, h) in cells.items():
        pw, ph = w * GRID - 2 * PAD, h * GRID - 2 * PAD
        cell = painter(name, pw, ph, rng)
        assert cell.shape == (ph, pw, 4), name
        padded = np.pad(cell, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        img[r * GRID:(r + h) * GRID, c * GRID:(c + w) * GRID] = padded
    return img


# --- rider detail cells ----------------------------------------------------------------------------------------------

def grey(v):
    return rgba(np.dstack([v, v, v]))


def knit(w, h, rng, base=0.95):
    """Fine jersey knit: alternating diagonal ribs over soft noise."""
    yy, xx = np.mgrid[0:h, 0:w]
    ribs = ((xx + yy) // 2 % 2) * 0.03 + ((xx - yy) // 2 % 2) * 0.02
    return base - ribs - 0.05 * fbm(w, h, 8, 3, rng)


def bands(w, h, rng, hoops, light):
    """Hoops run round the body (rows), the stripe runs down its middle (columns). Dark bands for light colours,
    light bands on PATTERN_BASE for dark ones."""
    yy, xx = np.mgrid[0:h, 0:w]
    band = ((yy * 6 // h) % 2 == 1) if hoops else (np.abs(xx - w / 2) < w * 0.14)
    weave = knit(w, h, rng) / 0.95
    return grey(weave * np.where(band, 1.0, PATTERN_BASE) if light else weave * np.where(band, 0.6, 1.0))


def carbon(w, h, rng):
    """2x2 twill: tows of 8 px that step one tow per row, lit by a soft sheen."""
    yy, xx = np.mgrid[0:h, 0:w]
    tow = (xx // 8 + yy // 8) % 4 < 2
    fibre = np.where(tow, (xx % 8) / 8, (yy % 8) / 8)
    return grey(0.30 + 0.12 * tow + 0.06 * np.sin(fibre * np.pi) + 0.05 * fbm(w, h, 4, 2, rng))


def vents(w, h, rng):
    """Dark hex mesh seen through a helmet port or a shoe vent."""
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    a = np.sin(xx * 0.6) + np.sin((xx * 0.5 + yy * 0.87) * 0.6) + np.sin((xx * 0.5 - yy * 0.87) * 0.6)
    return grey(np.where(a > 1.2, 0.55, 0.12) + 0.04 * fbm(w, h, 8, 2, rng))


def lens(w, h, rng):
    """Mirror tint without reflections: pink at the top, orange at the bottom, a soft streak of sky."""
    yy, xx = np.mgrid[0:h, 0:w]
    t = yy / (h - 1)
    rgb = mix(col("f08ac0"), col("f59a3a"), t)
    streak = np.exp(-((xx / w - 0.35 - 0.3 * t) / 0.08) ** 2) * 0.35
    return rgba(rgb + streak[..., None])


def paint_rider_cell(name, w, h, rng):
    yy, xx = np.mgrid[0:h, 0:w]
    painters = {
        "jersey": lambda: grey(knit(w, h, rng)),
        "hoops": lambda: bands(w, h, rng, True, False),
        "stripe": lambda: bands(w, h, rng, False, False),
        "hoops_light": lambda: bands(w, h, rng, True, True),
        "stripe_light": lambda: bands(w, h, rng, False, True),
        "skin": lambda: grey(0.96 - 0.06 * fbm(w, h, 6, 4, rng)),
        "fabric": lambda: grey(0.93 - 0.03 * (yy // 2 % 2) - 0.05 * fbm(w, h, 8, 3, rng)),
        "carbon": lambda: carbon(w, h, rng),
        "vents": lambda: vents(w, h, rng),
        "rubber": lambda: grey(0.85 - 0.12 * fbm(w, h, 16, 3, rng)),
        "lens": lambda: lens(w, h, rng),
        "shell": lambda: grey(0.97 - 0.04 * fbm(w, h, 4, 3, rng)),
        "wool": lambda: grey(0.92 - 0.12 * ((xx // 3) % 2) - 0.08 * fbm(w, h, 12, 3, rng)),
        "metal": lambda: grey(0.88 - 0.10 * fbm(w, h, 2, 4, rng, stretch=(8, 0.25))),
        "tape": lambda: grey(0.90 - 0.18 * (((xx + yy) % 12) < 2)),
        "plain": lambda: grey(np.full((h, w), 0.97)),
    }
    return painters[name]()


# --- output ----------------------------------------------------------------------------------------------------------

def save_png(pixels, path):
    import bpy
    h, w = pixels.shape[:2]
    image = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    image.pixels.foreach_set(np.ascontiguousarray(pixels[::-1], dtype=np.float32).ravel())  # Blender rows go up
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)
    print("wrote", path)


def write_import(path, importer, kind, params):
    """Godot import settings, so the first import already uses them (Godot fills in the rest)."""
    with open(path + ".import", "w") as f:
        f.write('[remap]\n\nimporter="%s"\ntype="%s"\n\n[params]\n\n' % (importer, kind))
        for key, value in params.items():
            f.write("%s=%s\n" % (key, value))


def main(out):
    os.makedirs(out, exist_ok=True)
    seed = lambda k: np.random.default_rng(k)  # one seed per texture, so changing one never reshuffles the others
    texture = {"compress/mode": 2, "mipmaps/generate": "true", "detect_3d/compress_to": 0}
    save_png(atlas(seed(7)), os.path.join(out, "atlas.png"))
    write_import(os.path.join(out, "atlas.png"), "texture", "CompressedTexture2D", {**texture, "mipmaps/limit": 5})
    save_png(atlas(seed(9), RIDER_CELLS, RIDER_SIZE, paint_rider_cell), os.path.join(out, "rider_detail.png"))
    write_import(os.path.join(out, "rider_detail.png"), "texture", "CompressedTexture2D",
                 {**texture, "mipmaps/limit": 4})
    s = 256
    save_png(np.concatenate([grass(s, seed(1)), dirt(s, seed(2)), rock(s, seed(3))]), os.path.join(out, "terrain.png"))
    write_import(os.path.join(out, "terrain.png"), "2d_array_texture", "CompressedTexture2DArray",
                 {"compress/mode": 2, "mipmaps/generate": "true", "slices/horizontal": 1, "slices/vertical": 3})
    for name, pixels in [("asphalt_grain", asphalt_grain(256, seed(4))), ("road_wear", road_wear(1024, seed(5))),
                         ("macro", macro(128, seed(6))), ("ridges", ridges(512, seed(8)))]:
        save_png(pixels, os.path.join(out, name + ".png"))
        # Masks and noise stay uncompressed: block compression smears thin cracks and ridge lines.
        write_import(os.path.join(out, name + ".png"), "texture", "CompressedTexture2D",
                     {"compress/mode": 0, "mipmaps/generate": "true", "detect_3d/compress_to": 0})


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1])
