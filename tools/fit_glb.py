#!/usr/bin/env python3
"""Fit a single-mesh GLB (e.g. a Meshy export) for the game: stand it on y=0, scale it to a height,
optionally turn it, and shrink its embedded texture.

  python3 tools/fit_glb.py in.glb out.glb --height 1.3 --yaw 0 --tex 1024
"""
import argparse, io, json, math, struct
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("src")
ap.add_argument("dst")
ap.add_argument("--height", type=float, default=1.3)
ap.add_argument("--yaw", type=float, default=0.0, help="degrees about +y")
ap.add_argument("--tex", type=int, default=1024)
ap.add_argument("--quality", type=int, default=88)
a = ap.parse_args()

raw = open(a.src, "rb").read()
jlen = struct.unpack("<I", raw[12:16])[0]
j = json.loads(raw[20:20 + jlen])
bin_off = 20 + jlen + 8
binbuf = raw[bin_off:bin_off + struct.unpack("<I", raw[20 + jlen:24 + jlen])[0]]

pos = j["accessors"][j["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]
lo, hi = pos["min"], pos["max"]
s = a.height / (hi[1] - lo[1])
cx, cz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2
c, sn = math.cos(math.radians(a.yaw)), math.sin(math.radians(a.yaw))
# column-major: R_y(yaw) * S, then translate so the feet are at 0 and it's centred on x/z
tx = -(c * cx + sn * cz) * s
tz = -(-sn * cx + c * cz) * s
ty = -lo[1] * s
j["nodes"][0]["matrix"] = [c * s, 0, -sn * s, 0, 0, s, 0, 0, sn * s, 0, c * s, 0, tx, ty, tz, 1]

# rebuild the binary chunk with a smaller texture
views = j["bufferViews"]
img_views = {im["bufferView"] for im in j.get("images", [])}
out = bytearray()
for i, v in enumerate(views):
    data = binbuf[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    if i in img_views:
        im = Image.open(io.BytesIO(data)).convert("RGB")
        if max(im.size) > a.tex:
            im = im.resize((a.tex, a.tex), Image.LANCZOS)
        b = io.BytesIO()
        im.save(b, "JPEG", quality=a.quality)
        data = b.getvalue()
        for img in j["images"]:
            if img["bufferView"] == i:
                img["mimeType"] = "image/jpeg"
    while len(out) % 4:
        out.append(0)
    v["byteOffset"] = len(out)
    v["byteLength"] = len(data)
    out += data
while len(out) % 4:
    out.append(0)
j["buffers"] = [{"byteLength": len(out)}]
js = json.dumps(j, separators=(",", ":")).encode()
js += b" " * ((4 - len(js) % 4) % 4)
total = 12 + 8 + len(js) + 8 + len(out)
with open(a.dst, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, total))
    f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
    f.write(struct.pack("<II", len(out), 0x004E4942) + out)
print(f"{a.dst}: scale {s:.3f}, {total/1024:.0f} KB")
