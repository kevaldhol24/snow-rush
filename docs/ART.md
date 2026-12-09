# Toot Run: look and performance budget

The jungle look was approved by Keval on 5 Dec 2026. Don't spend more time on scenery before the core loop is proven.

## Jungle (Synty POLYGON Tropical Jungle)
- **`Jungle.mesh(name, lod, scale)`** (`scripts/world/jungle.gd`): one FBX → one ArrayMesh at a chosen LOD, with `shaders/jungle.gdshader` on each surface and textures from `assets/jungle/mats.json`. Shader modes:
  - 0: the pack's atlas;
  - 1: foliage (vertex colour blue = leaf cut-out, else bark; red = wind weight);
  - 2: cut-out leaves;
  - 3: rock (one-sample axis projection, moss on top, warm sandstone tint);
  - 4: vertex colour (the raft and animals).
- **`JungleDecor`** (`scripts/world/jungle_decor.gd`): five zones that change at each waterfall: **Jungle River** (forest), **Lost Ruins** (low orange sun, columns), **Pirate Cove** (sand, leaning palms, wrecks, shack, bright lagoon water), **Canyon Gorge** (rock walls with vines, cool light; no Cliff_03 in the layers, it is 3.2k triangles). **Volcano Valley** (dusk, dark rock, red-flowering trees, torches; the volcano is a backdrop that follows the camera like the sky, unfogged, because one placed in the world is lost in the fog at the distance a portrait view can see it). Each stays near 130k triangles (D-027).
  - Layers per bank: edge plants, a near layer, mid trees and cards, a far wall of 12-triangle tree cards.
  - An **overhang** row of big Forest trees (LOD2) leaning over the water: the tunnel.
  - Landmarks.
- **`DecorBatch`**: one MultiMesh per model per 40 m of river, freed behind the camera, hidden past 80 m. Each chunk's culling box sits at the chunk's own height (the river drops 7 m per waterfall). **No card swapping** (`SWAP_CARDS = false`): swapping a tree for its card changed its shape in plain view. Trees by the river are always full models, the background always cards.

## Light (`WorldLook`, `JungleDecor.ZONES`)
- A warm sun low and ahead of the camera (backlit), so leaves glow through (`translucency`); warm olive ambient.
- Haze that glows towards the sun (`haze_col` in `shaders/river_world.gdshaderinc`, fake in-scattering).
- A painted sky (`shaders/jungle_sky.gdshader`), a colour grade (saturation 1.15, contrast 1.06), rare soft sun shafts (`shaders/sun_shaft.gdshader`).
- **On purpose, no:** shadows (40–55 fps with them, a steady 60 without, and Keval preferred the look), glow (it smeared coins into white blobs), hills (the distance is haze).

## Water
Blue: deep in the middle, sky-blue shallows with a sandy bed and caustics, foam patches, self-lit so it stays bright in the shade, no specular. Water and bank meshes are snapped to the world (`push_globals`) so the waterfall lip doesn't jitter. Decals (`shaders/water_decal.gdshader`): foam rings round obstacles, the whirlpool spiral, choppy rapids.

## Raft and animals (`scripts/style/lowpoly.gd`)
The Fart Rafting animal models, simplified to about 30 % with meshoptimizer, faceted, with wrapped light. The crocs are faceted the same way.
- **New riders (D-021):** Meshy image ("low-poly, flat-shaded" prompt) → image to 3D → remesh to 3k triangles → texture (PBR off) → `tools/bake_glb.py` (one colour per face from the texture, feet at 0, scaled; `--hat` recolours the top). Models of 4k triangles or fewer are faceted as they are; the old Fart Rafting ones are simplified to 30 %. The capybara (starter) is 1.2 m with a khaki hat. Meshy prompts must never include Synty files or names. (A textured model would use the jungle shader's mode 5, kept but unused.)
- **Rafts:** `kind` in `Save.RAFTS` picks the mesh. The bamboo raft (starter, `LowPolyStyle.bamboo_raft`): seven poles with nodes, pale cut ends, rope lashings; the rider sits on top (y 0.33).
- **Hero lighting:** the jungle shader's modes 4/5 add a key light fixed to the camera (up-left) and a cool rim, because the sun is mostly behind the chase camera (flat front light). A soft dark patch under the rider stands in for shadows.
- **Riding motion** (`Raft._sync`): the animal leans against a lane change and swings back past upright (a spring), looks into the turn, bobs a beat behind the raft; plus the existing squash/stretch, toot strain and flip tuck.
- **The donut** (a late unlock, `LowPolyStyle.donut`): 18×8 faceted ring, tube 0.46; the icing is a separate layer 5 cm proud of the dough with a darker lip, tapered drips down the outside, toasted dough just under the icing, 40 chunky sprinkles. Icing colours are saturated (hot pink starter) so the pig reads against it and the raft reads against the water.

## Obstacles (`scripts/world/obstacle_kit.gd`)
Pack models fitted to a lane footprint: centred, base at 0, at most 2.3 m wide (lanes are 2.8 m), turned only 0° or 180°, lit with the hero key light at 0.75 so they read against the water. The hit spans use the model's own width. Jump: rocks (≤ 1.15 m), driftwood, barrels. Swerve: rock spikes and ruin columns (3.5–6 m), ruin walls along a lane (5.4 m long), a shipwreck over two lanes (8 m long, sunk 1.3 m). Dive: rope bridge, fallen tree (Forest_01 stretched ×2 along the trunk so the crown lands on the far bank, trunk ~1 m thick at 1.65 m). Grounded ones (rocks, spikes, columns, walls) are stretched under the waterline down to the bed (y −1.4), or they float in the clear water. Tunnels (18 m): Env_Rock_Arch_01 (×0.24 wide, ×0.58 high, stretched so its roof is 18 m, feet clipped) over the open lane, Env_Rock_Cliff_02 over the walled lanes to the banks, merged per pattern, tinted 0.7. The camera drops low inside (`CameraRig.tunnel`). Raft wake: a V of foam (`shaders/wake.gdshader`), no constant particles. Landing: splash ring + drops on the camera (`LensDrops`).

## Clear water (jungle look)
The river is see-through, like the Synty pack's water: `river_bed.gdshader` draws a bed under the surface (sand, pebbles, sparse dark stones, weed patches, moving caustics), shallow at the banks and up to 1.2 m deep in the middle and in pools. The bed does the colour: red is absorbed first, so shallows are cyan-tinted sand and the deep turns teal. The surface (`river.gdshader`, `clear_water`) is a thin tint (alpha 0.06 shallow to 0.38 deep), with streaks, foam and glints opaque, and turns solid far away and at grazing angles. No depth texture, no refraction (too dear on phones). Cost: one extra unshaded plane plus one alpha-blended layer over the river.

## Classic fallback
Without the pack (forks, CI without the token): Pine Creek / Red Canyon / Jungle Falls with Quaternius models in a cartoon style. Keep it working, but don't polish it.

## Performance budget (Keval's Oppo Reno; Low ≈ 60 fps, High 50–55)
- About **130k scenery triangles**, **100–200 draw calls**, no shadow pass.
- Check with `--batch_stats` (triangles per model) and the in-game FPS line (`PerfMonitor`; forced on in jungle test builds).
- Settings: SCENERY 1–3× (density); GRAPHICS High = full resolution + 2× MSAA, Low = 80 %. Adaptive resolution drops to 60 % under 50 fps.
- Untested: low-end phones. That needs a device tier before launch (ROADMAP P5).
