#!/usr/bin/env python3
# Create logo.hex, logo_palette.mem, logo.vh from MiSTle_Dummy.png (768x576)
# and dummy_xml.hex from dummy.xml. Only needed if one of these changes.
# Requires Pillow and numpy.
import gzip, os
import numpy as np
from PIL import Image

src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
path = lambda name: os.path.join(src, name)

# the OSD works with 6 bits per color. Cut 24 pixels left and right for 720x576
img = np.array(Image.open(path("MiSTle_Dummy.png")).convert("RGB")).astype(int) >> 2
assert img.shape == (576, 768, 3), "picture has to be 768x576"
img = (img[..., 0] << 12 | img[..., 1] << 6 | img[..., 2])[:, 24:-24]
bg = img[0, 0]

# windows around symbol (above SPLIT) and text (below), everything else is background
SPLIT = 330
def window(y0, y1):
    ys, xs = np.where(img[y0:y1] != bg)
    return xs.min(), ys.min() + y0, xs.max() - xs.min() + 1, ys.max() - ys.min() + 1

wins = { "SYM": window(0, SPLIT), "TXT": window(SPLIT, 576) }
pixels = np.concatenate([img[y:y+h, x:x+w].ravel() for x, y, w, h in wins.values()])
palette, index = np.unique(pixels, return_inverse=True)
assert len(palette) <= 256 and len(pixels) <= 65536, "picture too complex"

with open(path("logo.hex"), "w") as f:
    f.writelines(f"{i:02x}\n" for i in index.ravel())
with open(path("logo_palette.mem"), "w") as f:
    f.writelines(f"{c:018b}\n" for c in np.pad(palette, (0, 256 - len(palette))))
with open(path("logo.vh"), "w") as f:
    f.write("// created by tools/gen_hex.py, do not edit\n")
    for n, win in wins.items():
        f.writelines(f"`define LOGO_{n}_{k} {v}\n" for k, v in zip("XYWH", win))
    f.write(f"`define LOGO_PIXELS {len(pixels)}\n`define LOGO_BACKGROUND 18'h{bg:05x}\n")

# the Companion expects a plain gzip header without extra fields
xml = "\n".join(l.strip() for l in open(path("dummy.xml"), encoding="utf-8"))
data = gzip.compress(xml.encode(), mtime=0)
assert len(data) <= 512, "dummy.xml too big for the menu rom"
with open(path("dummy_xml.hex"), "w") as f:
    f.writelines(f"{b:02x}\n" for b in data.ljust(512, b"\0"))

print(len(pixels), "pixels,", len(palette), "colors,", len(data), "bytes xml")
