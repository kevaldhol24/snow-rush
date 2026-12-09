#!/usr/bin/env python3
"""Turn a textured single-mesh GLB (a Meshy export) into the game's animal format: flat-shaded triangles with one
colour per face, sampled from the texture, no texture. Also fits it: feet on y=0, centred, scaled to a height.

  python3 tools/bake_glb.py in.glb out.glb --height 1.2 [--yaw 0] [--hat 0.8 --hat_col 0.42,0.48,0.25]

--hat Y recolours faces whose centre is above Y (0..1 of the height) and that aren't dark, e.g. a hat that came
out the same colour as the body.
"""
import argparse, io, json, math, struct
import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("src")
ap.add_argument("dst")
ap.add_argument("--height", type=float, default=1.2)
ap.add_argument("--yaw", type=float, default=0.0)
ap.add_argument("--hat", type=float, default=0.0)
ap.add_argument("--hat_col", default="0.42,0.48,0.25")
ap.add_argument("--saturate", type=float, default=1.0)
a = ap.parse_args()

raw = open(a.src, "rb").read()
jlen = struct.unpack("<I", raw[12:16])[0]
j = json.loads(raw[20:20 + jlen])
binbuf = raw[20 + jlen + 8:]

def acc(i):
    ac = j["accessors"][i]
    bv = j["bufferViews"][ac["bufferView"]]
    off = bv.get("byteOffset", 0) + ac.get("byteOffset", 0)
    comp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[ac["type"]]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[ac["componentType"]]
    n = ac["count"] * comp
    return np.frombuffer(binbuf, dtype=dt, count=n, offset=off).reshape(ac["count"], comp) if comp > 1 else np.frombuffer(binbuf, dtype=dt, count=n, offset=off)

prim = j["meshes"][0]["primitives"][0]
pos = acc(prim["attributes"]["POSITION"]).astype(np.float64)
uv = acc(prim["attributes"]["TEXCOORD_0"]).astype(np.float64)
idx = acc(prim["indices"]).astype(np.int64).reshape(-1, 3)
bv = j["bufferViews"][j["images"][0]["bufferView"]]
img = np.asarray(Image.open(io.BytesIO(binbuf[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB"), dtype=np.float64) / 255.0
H, W = img.shape[:2]

def sample(u, v):
    x = np.clip((u % 1.0) * (W - 1), 0, W - 1).astype(int)
    y = np.clip((v % 1.0) * (H - 1), 0, H - 1).astype(int)
    return img[y, x]

# fit: yaw, scale, feet at 0, centred
c, s = math.cos(math.radians(a.yaw)), math.sin(math.radians(a.yaw))
p = pos.copy()
p[:, 0], p[:, 2] = c * pos[:, 0] + s * pos[:, 2], -s * pos[:, 0] + c * pos[:, 2]
lo, hi = p.min(0), p.max(0)
p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) * (a.height / (hi[1] - lo[1]))

# a face's colour: the mean of samples at its corners pulled in towards the centre, and the centre
tri_uv = uv[idx] # (n, 3, 2)
cen = tri_uv.mean(1)
cols = [sample(cen[:, 0], cen[:, 1])]
for k in range(3):
    q = tri_uv[:, k] * 0.5 + cen * 0.5
    cols.append(sample(q[:, 0], q[:, 1]))
col = np.mean(cols, 0)
lum = col @ [0.3, 0.59, 0.11]
col = np.clip(lum[:, None] + (col - lum[:, None]) * a.saturate, 0, 1)
if a.hat > 0:
    cy = p[idx][:, :, 1].mean(1) / a.height
    hat = (cy > a.hat) & (lum > 0.25)
    col[hat] = [float(x) for x in a.hat_col.split(",")]
    print(f"hat faces: {hat.sum()}")

verts = p[idx].reshape(-1, 3).astype(np.float32)
fn = np.cross(p[idx][:, 1] - p[idx][:, 0], p[idx][:, 2] - p[idx][:, 0])
fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12)
norms = np.repeat(fn, 3, axis=0).astype(np.float32)
vcols = np.concatenate([np.repeat(col, 3, axis=0), np.ones((len(verts), 1))], 1).astype(np.float32)
# stored as sRGB: Godot's importer and LowPolyStyle use vertex colours as they are

blobs = [verts.tobytes(), norms.tobytes(), vcols.tobytes()]
out = bytearray()
views = []
for bl in blobs:
    views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(bl)})
    out += bl
g = {
    "asset": {"version": "2.0", "generator": "toot-run bake_glb.py"},
    "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "body"}],
    "meshes": [{"name": "body", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "mode": 4, "material": 0}]}],
    "materials": [{"pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 0.9}}],
    "accessors": [
        {"bufferView": 0, "componentType": 5126, "count": len(verts), "type": "VEC3", "min": verts.min(0).tolist(), "max": verts.max(0).tolist()},
        {"bufferView": 1, "componentType": 5126, "count": len(verts), "type": "VEC3"},
        {"bufferView": 2, "componentType": 5126, "count": len(verts), "type": "VEC4"},
    ],
    "bufferViews": views, "buffers": [{"byteLength": len(out)}],
}
js = json.dumps(g, separators=(",", ":")).encode()
js += b" " * ((4 - len(js) % 4) % 4)
with open(a.dst, "wb") as f:
    f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(out)))
    f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
    f.write(struct.pack("<II", len(out), 0x004E4942) + out)
print(f"{a.dst}: {len(idx)} faces, {(28 + len(js) + len(out)) / 1024:.0f} KB")
