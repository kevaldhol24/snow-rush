# Toot Run: prototype (branch `toot-runner`)

An endless river runner. An animal from Fart Rafting rides a donut raft down jungle rapids: it jumps, dives, flips, toot-boosts, and tries to stay ahead of a crocodile. This branch reuses Snow Rush's Godot 4.3 project (CI, export, UI kit, mesh helpers, pooling, dev tools). The snowboard game stays on `main`.

**Read this first, then the top entries of `docs/DEVLOG.md` (newest first), which log every build and Keval's feedback.**

## Status (5 Dec 2026, build 0.5.2)
- **Look:** done for now (Keval approved the environment): a dense jungle tunnel built from Synty POLYGON Tropical Jungle (see "Look" below). Low ≈ 60 fps, High 50–55 on Keval's Oppo Reno.
- **Controls:** done (see below). The jump is free; the toot is a separate boost button; a dive replaces the duck.
- **Obstacles:** a first pass is done (see below).
- **Not done:**
  - the pig (the auto-simplified low-poly one is "not at all" right; parked);
  - the progression loop (upgrade gates at waterfalls, power-ups, missions);
  - sound and juice;
  - testing on low-end phones;
  - CI for the jungle build.

## Where this is heading: a go/no-go milestone (agreed 5 Dec 2026)
The genre is crowded and the fun is unproven (only Keval has played it). Don't spend more time on visuals. Build a playable slice, then test it on people:
1. **Upgrade gates at waterfalls** (you must upgrade to get further) and 2–3 food power-ups (chili, cabbage, soda, beans). The core loop.
2. **A proper pig**: a hand-made low-poly model, or a Synty animal pack if one fits. Never feed Synty files to Meshy or any other AI (licence).
3. **Sound and juice**: boost and dive effects, coin sounds, music.
4. **A closed test** with about 10 people (friends, or Play internal testing). Watch whether they replay without being asked, how long a session lasts, and whether they come back the next day.

Go if testers replay on their own; stop if they play once and put it down. Keval's earlier yeses, still to come: a charged toot jump, a duckling train, bouncy hippos, weather and seasons through palette swaps.

## Builds
- **Jungle build (the real one):** made by hand in a cloud session, because the Synty pack can't be in the public repo. The steps:
  1. Get the pack. Keval bought **POLYGON Tropical Jungle** (+ POLYGON Generic) source files, Synty order SS-451058; he uploads the zips. Put the FBX files in `assets/jungle/fbx/` (all `*.fbx`, 190 files).
  2. Run the texture step: downscale to ≤ 512 px (atlas 1024) as PNG into `assets/jungle/tex/`, from `Textures/Plants`, the root PNGs, `Terrain/{RockWall,Rock,Grass,Ruin_Tiles,Sand}_Texture_01`, and `LOD_Cards/tree*` plus `bush_palm_01`.
  3. Generate `assets/jungle/mats.json` from the pack's `MaterialList_PNB_Tropical_Jungle.txt` (mesh name → slots → texture names).
  4. Import: `godot --headless --path . --import`.
  5. Export with a temporary preset: `package/signed=false`; package `com.kditlabs.tootrun.jungle`, name "Toot Run Jungle"; a version code above the last (12); `exclude_filter` listing every FBX the code doesn't use, plus `assets/synty_test/*` and `assets/nature/*`. Run `godot --headless --path . --export-debug "Android" out.apk`, then restore `export_presets.cfg`.
  6. Godot's Android export needs an SDK path even when unsigned: point `export/android/android_sdk_path` (editor settings) at a stub folder with `platform-tools/adb` and `build-tools/34.0.0/apksigner`.
  7. Sign with `java -jar ~/src/signer/signapk.jar ci/debug.keystore androiddebugkey android in.apk out.apk`. The signer is built from AOSP apksig (LineageOS/android_tools_apksig on GitHub; Maven is blocked in cloud sessions).
  8. Send the APK to Keval.
- **CI** (`.github/workflows/android.yml`, every push to `toot-runner`): builds without the pack, so it shows the old classic biomes. It publishes the APK to the `toot-run-latest` release and the Web build to `gh-pages`. **Still to do:** a private repo for the Synty files (e.g. `kevaldhol24/synty-assets`) that CI checks out with a token, so CI can build the jungle.
- **Licence rules:** `assets/jungle/` and `assets/synty_test/` are gitignored; never commit them (the repo is public). Synty's licence forbids feeding its models to generative AI. Register: `docs/ASSETS.md`, decision D-017.

## Controls (one finger)
| Input | On the water | In the air |
|---|---|---|
| Swipe left / right | Change lane (3 lanes, 2.8 m apart) | Change lane |
| Tap or swipe up | **Jump** (free) | — |
| Hold | — | **Flip** (free; let go upright to land it) |
| Swipe down | **Dive** under the water for 0.85 s (clears bridges and fallen trees) | Slam down |
| **TOOT! button** (bottom right) | **Boost**: 30 gas, speed ×1.75 for 1.4 s (instant surge), FOV +14°, the croc drops back a step | same |

Keyboard: arrows / A D lanes, Space / ↑ / W jump (hold to flip), S dive, Shift / B boost, P pause. Gas refills slowly on the water (6/s), from beans, and from perfect flips. A touch inside `TouchInput.boost_rect` (the button) boosts and does nothing else.

## Obstacles and features (jungle)
- **Jump:**
  - fat bark log ("l");
  - barrel clusters ("b"; also "t" and "C" in the jungle: fallen palms and croc obstacles were removed at Keval's request);
  - low rocks ("r").
- **Change lane:**
  - tall rock pillars ("B": they must look unjumpable);
  - barrels drifting across the lanes ("D": they float upright, bob, and arrive in their row's lane at the raft).
- **Dive under:** "===" is the rope bridge or a giant fallen tree, 50/50. Both rest on a rock pillar on each bank.
- **Features** (`River.features`; the game reacts in `_feature_step`):
  - turtle "T": the pack's animated turtle, a bounce like a ramp;
  - whirlpool "W": slows to ×0.72 and spins;
  - rapids "R": bumpy hops.
- Water decals (`shaders/water_decal.gdshader`): foam rings round obstacles, the whirlpool spiral, choppy rapids.
- Ramps are bark planks with driftwood rails.
- Sections: `River.SECTIONS`. The `"jungle": true` ones only appear with the pack, and come up twice as often.
- Clip something while changing lanes = a bump (the croc gets closer); head-on = out. The croc chases from behind (`Game._croc_step`).

## Look (jungle; approved 5 Dec 2026)
- **`Jungle.mesh(name, lod, scale)`** (`scripts/world/jungle.gd`): one FBX → one ArrayMesh at a chosen LOD, our `shaders/jungle.gdshader` per surface, textures from `mats.json`. Jungle shader modes:
  - 0: the pack's atlas;
  - 1: foliage (vertex colour blue = leaf cut-out, else bark; red = wind weight);
  - 2: cut-out leaves;
  - 3: rock (one-sample axis projection, moss on top, warm sandstone tint);
  - 4: vertex colour (the raft and animals).
- **`JungleDecor`** (`scripts/world/jungle_decor.gd`): three zones that change at each waterfall: **Jungle River**, **Lost Ruins**, **Palm Jungle** (Pirate Cove was too bright and open; replaced).
  - Layers per bank: edge plants, a near layer, mid trees and cards, a far wall of 12-triangle tree cards.
  - An **overhang** row: big Forest trees (LOD2) leaning over the water, which gives the tunnel.
  - Landmarks.
- **`DecorBatch`**: one MultiMesh per model per 40 m of river, freed behind the camera, hidden past 80 m. **Each chunk's culling box sits at the chunk's own height**: the river drops 7 m per waterfall, and a fixed box made all the scenery vanish after about 3 km (a bug fixed in 0.4.3). Card swapping is **off** (`SWAP_CARDS = false`): swapping a tree for its card changed its shape in plain view. Trees by the river are always full models, the background always cards.
- **Light** (`Game._setup_jungle_look`, `JungleDecor.ZONES`):
  - a warm sun low and ahead of the camera (backlit), so leaves glow through (`translucency`);
  - warm olive ambient;
  - a haze that glows towards the sun (`haze_col` in `river_world.gdshaderinc`, fake in-scattering);
  - a painted sky (`shaders/jungle_sky.gdshader`: gradient, sun glow, streak clouds);
  - a colour grade (saturation 1.15, contrast 1.06);
  - soft static sun shafts (`shaders/sun_shaft.gdshader`, rare).
- **What we don't do, on purpose:**
  - **no shadows** (40–55 fps with them, a steady 60 without, and Keval preferred the look without);
  - no glow (it smeared the coins into white blobs);
  - the hills are hidden.
- **Water:** blue (deep blue in the middle, sky-blue shallows with a sandy bed and caustics), foam patches, self-lit so it stays bright in the shade, no specular (it read as a white flat surface). The water and bank meshes are snapped to the world (`push_globals`) so the waterfall lip doesn't jitter.
- **Raft and animals** (`scripts/style/lowpoly.gd`): the animal models simplified to about 30 % with meshoptimizer (`ImporterMesh.generate_lods`), faceted, wrapped light. The donut is rebuilt as a chunky faceted ring. The crocs are faceted the same way. **The pig needs replacing** (see the milestone).
- Classic biomes (Pine Creek / Red Canyon / Jungle Falls with Quaternius models, cartoon style) are still the fallback when the pack is missing (CI builds).

## Performance budget (Keval's Oppo Reno; Low ≈ 60 fps)
About 130k scenery triangles, 100–200 draw calls, no shadow pass. Every addition must fit in this. Check `--batch_stats` (triangles per model) and the in-game FPS line, which is on in these builds. Settings → SCENERY 1–3× (density) and GRAPHICS (High = full resolution + anti-aliasing; Low = 80 %). The adaptive 3D resolution drops to 60 % under 50 fps.

## Meta (prototype level)
- Coins → **Shop**: 10 animals and 5 raft icings, all cosmetic.
- 4 upgrades: Toot Tank, Toot Power (jump height), Bean Magnet, Helmet.
- Revive once per run for 200 coins.

## Code
| File | Role |
|---|---|
| `scripts/core/game.gd` | States, speed, boost, scoring, croc chase, features, jungle look setup, dev flags |
| `scripts/core/save.gd` | Save (`user://toot_save.cfg`), catalogue, settings (`density`, `dev_revive`, `dev_clear_river`) |
| `scripts/player/raft.gd` | Lanes, jump, boost, dive, flips, landing grades, FX; low-poly donut / animal in the jungle |
| `scripts/player/touch_input.gd` | Swipe / tap / hold, the boost button's area, keyboard |
| `scripts/world/river.gd` | Water and banks, sections, obstacles (classic and jungle), moving obstacles, features, hit tests, pooling |
| `scripts/world/jungle.gd` | Synty FBX → mesh + material |
| `scripts/world/jungle_decor.gd` | Zones, scenery tables, landmarks, falls cliffs, pack obstacles, ramp |
| `scripts/world/jungle_obstacles.gd` | Bark log, fallen tree, barrel clusters, turtle, water decals |
| `scripts/world/decor_batch.gd` | Batched scenery chunks |
| `scripts/style/lowpoly.gd` | Low-poly raft, animals and croc |
| `shaders/jungle*.gdshader`, `water_decal`, `sun_shaft`, `river`, `bank`, `river_world.gdshaderinc` | Look |
| `scripts/dev/autopilot.gd`, `shots.gd` | The bot, screenshots |
| `tools/gallery.gd`, `probe_*.gd` | Model line-ups and FBX probes |

## Test commands (see also `docs/TECH.md §4`)
- **Bot:** `--autotest --quit_on_death --seed=N` (capped at 300 s; it prints BUMP / TURTLE lines).
- **Screenshots** (xvfb, `--rendering-driver opengl3`): `--shots=dir --shot_times=14 --run --still --start_dist=D --seed=N --density=1`. Each takes minutes in software rendering; give them a long timeout.
- **Dev flags:**
  - `--obstacles`: force obstacles on;
  - `--showcase` / `--showcase_at=D`: one of each new obstacle in rows 30 m apart, for close-ups;
  - `--dive`: hold a dive;
  - `--batch_stats`: triangles per model, obstacle and feature lists, then quit;
  - `--style=…` (classic only).
- **In game:** Settings → DEV: NEVER DIE, DEV: CLEAR RIVER.

## Open questions for Keval
- The name ("Toot Run" is a placeholder). Brand tie-in with Fart Rafting?
- The pig: a hand-made low-poly model, or buy a Synty animal pack?
- Difficulty (top speed 32 m/s, the croc rule) is still a first guess.
