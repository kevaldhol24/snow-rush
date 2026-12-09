#!/usr/bin/env python3
"""Prepare the Synty POLYGON Tropical Jungle pack for Toot Run.

Fills assets/jungle/ (gitignored, never committed) from the pack's source files:
  fbx/       the FBX models the game's scripts name (or every FBX with --all-fbx)
  tex/       the textures the jungle shader uses, downscaled to <= 512 px (the atlas to 1024) as PNG
  mats.json  mesh name -> list of material slots (Synty's material list, texture names without extension)

Usage:
  python3 tools/prepare_jungle.py PACK_DIR [--project .] [--all-fbx]

PACK_DIR is POLYGON_NatureBiomes_TropicalJungle_SourceFiles_v3 (from the private kevaldhol24/Game-assets repo).
Needs Pillow (pip install pillow). Licence: never commit the output, never feed Synty files to generative AI.
"""
import argparse
import json
import re
import shutil
import sys
from pathlib import Path

from PIL import Image

MAX_SIZE = 512
ATLAS = "PolygonNatureBiomes_Tropical_Texture_01"
ATLAS_SIZE = 1024
TERRAIN = ["RockWall", "Rock", "Grass", "Ruin_Tiles", "Sand"]
# Model names in the scripts: "Env_Tree_Palm_01" -> SM_Env_Tree_Palm_01.fbx; rigs named by path ("fbx/Turtle_Rig_01.fbx").
MODEL_RE = re.compile(r'"((?:Env|Prop|Bld|Veh|FX)_[A-Za-z0-9_]+)"|fbx/([A-Za-z0-9_]+)\.fbx"')


def texture_sources(tex_dir: Path) -> list[Path]:
    out = sorted(tex_dir.glob("*.png"))  # the atlas and the emissive map
    out += [p for p in sorted((tex_dir / "Plants").iterdir()) if p.suffix.lower() in (".png", ".tga")]
    for t in TERRAIN:
        p = tex_dir / "Terrain" / f"{t}_Texture_01.png"
        if p.exists():
            out.append(p)
    cards = tex_dir / "LOD_Cards"
    out += [p for p in sorted(cards.glob("*.tga")) if "normal" not in p.stem.lower()
            and (p.stem.startswith("tree") or p.stem == "bush_palm_01")]
    return out


def write_textures(tex_dir: Path, dst: Path) -> int:
    dst.mkdir(parents=True, exist_ok=True)
    n = 0
    for src in texture_sources(tex_dir):
        img = Image.open(src)
        img = img.convert("RGBA" if img.mode in ("RGBA", "LA", "P") or "A" in img.getbands() else "RGB")
        cap = ATLAS_SIZE if src.stem == ATLAS else MAX_SIZE
        if max(img.size) > cap:
            img.thumbnail((cap, cap), Image.LANCZOS)
        img.save(dst / f"{src.stem}.png", optimize=True)
        n += 1
    return n


def parse_material_list(path: Path) -> dict:
    """Synty's MaterialList_*.txt -> {mesh name: [{key: texture stem}, ...]} (first listing of a mesh wins)."""
    mats: dict = {}
    mesh = None
    slots: list = []
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if line.startswith("Mesh Name:"):
            if mesh and mesh not in mats:
                mats[mesh] = slots
            mesh = line.split(":", 1)[1].strip()
            slots = []
        elif line.startswith("Prefab Name:") or line.startswith("Folder Name:"):
            if mesh and mesh not in mats:
                mats[mesh] = slots
            mesh = None
            slots = []
        elif line.startswith("Slot:") and mesh:
            slots.append({})
        elif ":" in line and mesh and slots:
            key, val = line.split(":", 1)
            tex = val.strip().split(" ")[0]
            if tex:
                slots[-1][key.strip().lstrip("_")] = Path(tex).stem
    if mesh and mesh not in mats:
        mats[mesh] = slots
    return mats


def used_models(project: Path) -> set[str]:
    names = set()
    for gd in (project / "scripts").rglob("*.gd"):
        for a, b in MODEL_RE.findall(gd.read_text(encoding="utf-8")):
            names.add(a or b)
    return names


def copy_fbx(fbx_dir: Path, dst: Path, project: Path, all_fbx: bool) -> int:
    dst.mkdir(parents=True, exist_ok=True)
    files = sorted(fbx_dir.glob("*.fbx"))
    if not all_fbx:
        want = used_models(project)
        files = [f for f in files if f.stem in want or f.stem.removeprefix("SM_") in want]
    for f in files:
        shutil.copy2(f, dst / f.name)
    return len(files)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pack", type=Path)
    ap.add_argument("--project", type=Path, default=Path("."))
    ap.add_argument("--all-fbx", action="store_true", help="copy every FBX (for tools/gallery.gd), not only the used ones")
    a = ap.parse_args()
    pack, project = a.pack.resolve(), a.project.resolve()
    mat_list = pack / "MaterialList_PNB_Tropical_Jungle.txt"
    if not mat_list.exists():
        print(f"not a Tropical Jungle source folder: {pack}", file=sys.stderr)
        return 1
    out = project / "assets" / "jungle"
    out.mkdir(parents=True, exist_ok=True)
    mats = parse_material_list(mat_list)
    (out / "mats.json").write_text(json.dumps(mats, indent=1, sort_keys=True))
    n_fbx = copy_fbx(pack / "FBX", out / "fbx", project, a.all_fbx)
    n_tex = write_textures(pack / "Textures", out / "tex")
    print(f"assets/jungle: {len(mats)} meshes in mats.json, {n_fbx} FBX, {n_tex} textures")
    return 0


if __name__ == "__main__":
    sys.exit(main())
