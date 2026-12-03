# Contact sheet of same-size PNGs, 3 per row: blender --background --factory-startup --python sheet.py -- out.png a.png b.png ...
import bpy, sys, numpy as np
args = sys.argv[sys.argv.index("--") + 1:]
out, files = args[0], args[1:]
tiles = []
for f in files:
    im = bpy.data.images.load(f)
    w, h = im.size
    tiles.append(np.array(im.pixels[:]).reshape(h, w, 4))
cols = 3
rows = (len(tiles) + cols - 1) // cols
h, w = tiles[0].shape[:2]
sheet = np.ones((rows * h, cols * w, 4))
for k, t in enumerate(tiles):
    r, c = divmod(k, cols)
    sheet[(rows - 1 - r) * h:(rows - r) * h, c * w:(c + 1) * w] = t
img = bpy.data.images.new("sheet", cols * w, rows * h, alpha=True)
img.pixels = sheet.ravel()
img.filepath_raw = out
img.file_format = "PNG"
img.save()
