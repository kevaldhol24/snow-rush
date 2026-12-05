# Toot Run: prototype (branch `toot-runner`)

An endless river runner. An animal from Fart Rafting rides a donut raft down a river. It toots to jump, flips in the air and tries to stay ahead of a crocodile. This branch reuses Snow Rush's Godot project (CI, export, UI kit, mesh helpers, fog shader, pooling, dev tools). The snowboard game stays on `main`.

## Builds
Every push to `toot-runner` triggers CI (`.github/workflows/android.yml`), which:
- puts the debug APK on the **`toot-run-latest`** pre-release: https://github.com/kevaldhol24/snow-rush/releases/tag/toot-run-latest (it's replaced each time)
- exports the **Web** preset (single-threaded, so it needs no special headers) to the `gh-pages` branch: https://kevaldhol24.github.io/snow-rush/ (Settings → Pages must point at `gh-pages` / root)

## Controls (one finger)
| Input | On the water | In the air |
|---|---|---|
| Swipe left / right | Change lane (3 soft lanes, 2.8 m apart) | Change lane mid-air (land in another lane) |
| Tap | **Toot jump** (costs toot) | **Air toot**: another push up (max 2 per jump, costs toot) |
| Hold | — | **Flip** (backflip, keep holding to keep rotating; costs toot) |
| Swipe down | **Duck** into the donut (under footbridges and fallen trunks) | Slam down (and duck on landing) |

Keyboard: arrows / A D = lanes, Space / W = tap (hold to flip), S = duck / slam, P = pause.

## The loop
- **Toot meter** (bottom bar) is the core resource. Jump 22, air toot 20, flipping 18/s. It refills at 7/s on the water, +18 per flip landed clean, and +45 from a **toot bean** can.
- **Flips**: let go and the raft rolls on to the nearest upright. Landing within ~23° of upright = **PERFECT** (200 × flips × combo, refills toot, speed burst). Within ~52° = **SLOPPY**. Worse = **BELLY FLOP**, which counts as a bump. A full flip needs about 0.55 s of air, so a plain toot jump isn't enough. You need a **ramp** or an **air toot**: flips cost toots.
- **Obstacles**: low rocks and logs can be toot-jumped. Boulders can't be jumped (unless you air-toot over them). Hit one head-on = out. Clip one while changing lanes = **BUMP** (you bounce back).
- **The croc**: it starts right behind you, then drops back. Each bump brings it closer. One bump more than your helmet allows and it **chomps** you. It backs off one step after 9 s without a bump.
- **Ramps** (wooden kickers with a red/white lip) launch you about 1 s into the air, with coins in an arc and sometimes a bean can up high.
- Speed goes 15 → 32 m/s over about 3 minutes.

## The river (v0.2)
- **Curved world**: past 14 m ahead the world bends down and drifts sideways (`shaders/river_world.gdshaderinc`, global shader params), so the horizon rolls over like Subway's. It's visual only; gameplay stays flat.
- **Waterfalls**: the first at 640 m, then every 720–860 m. The river steps down 7 m. You fly off the lip (big air: a flip moment), coins run down the flight, and the camera dives with you. Water and banks are stepped per vertex in the shaders. Props get the same level on the CPU (`River.level_at`), and the render reference `River.ref` eases after the raft's level so nothing jumps.
- **Biomes** change at each waterfall: **Pine Creek** → **Red Canyon** (sandstone mesas, cactus, warm low sun) → **Jungle Falls** (palms, ferns, humid haze), then round again. Water and banks show the next biome past the lip. Sky, fog, sun and hills blend across the drop.
- **Hand-made sections** (`River.SECTIONS`, 19 of them over 3 tiers, mirrored at random, spaced out as the river speeds up) instead of random rows. Every section was checked to have a way through: dodge, toot-jump, duck, or ramp over.
- Obstacles: rock and log (jump), boulder (dodge or air-toot), **fallen trunk** from a bank and **footbridge** across the river (duck, or be well above it).
- Juice: squash and stretch on the animal (stretch going up, squash landing, flat ducking, tucked flipping, a shaky lean-back when it toots), head turn into lane changes, slow-mo + field-of-view punch on a PERFECT landing, speed lines, coin sparkles, waterfall spray, camera roll.

## Look (5 Dec 2026)
- **Cartoon style is the default** (`ArtStyle.style = 4`; `--style=flat|toy|cel|voxel` for comparisons): a warm key light, lavender ambient (coloured shadows), soft two-tone light ramp, glossy highlights, warm rim, coloured outlines (not on coins), candy-blue water with sparkles, glow, vignette.
- **Scenery and river rocks are Quaternius' Ultimate Stylized Nature models** (CC0), loaded by `scripts/world/nature.gd` (one ArrayMesh per model, a surface per material, `shaders/nature.gdshader`: painted texture, cut-out leaves with wind sway, curved world, fog). The FBX nodes carry a 90° turn the pack's prefabs reset; we ignore node transforms. Per-biome sets in `River.DECOR` (pines / leafy / birch, bushes, flowers in Pine Creek; huge red desert rocks as canyon walls + dead trees in Red Canyon; palms, big bushes, plants in the jungle), rocks retextured per biome (`rock_tex`).
- **Budget**: scenery and pickups cast no shadows and aren't drawn past 95 / 85 m. Measured: 155–177 draw calls, 73–161k triangles per frame (it was 460–570 / up to 665k before those cuts).

## Meta (prototype level)
- Coins → **Shop**: 10 animals (pig free; frog, penguin, sheep, bunny, cat, fox, bear, hippo, panda), 5 raft icings. All cosmetic.
- 4 stat upgrades only: **Toot Tank** (+20 a level), **Toot Power** (+6% jump), **Bean Magnet** (coin magnet time), **Helmet** (one more bump before the croc gets you, max 2).
- Revive once per run for 200 coins.

## What came from Fart Rafting (TootRapids)
- **Animals**: the 10 code-made animals from `src/world/Animals.ts`, exported to `assets/animals/*.glb` (vertex colours, ~4.4k triangles each) by a one-off script that runs the game's own `makeAnimal()` in Node and writes glTF. To re-export after an animal changes, run `npx tsx <script> <outDir>` from the TootRapids checkout (the script must sit inside that repo so `three` resolves).
- **Donut raft**: rebuilt in Godot (same proportions: ring 1.16 m, tube 0.34 m, scaled 0.75), icing shader with a drip line, sprinkles.
- **Audio**: the 9 toot sounds (pitched per animal), pop, splash, pickup, boing, boost, smash, fall, bump, stall, click (all CC0), plus Keval's own `music-menu` and `music-rumble-1`.

## Code
| File | Role |
|---|---|
| `scripts/core/game.gd` | States, speed, scoring, toot meter, croc chase, pickups, audio |
| `scripts/core/save.gd` | Save (`user://toot_save.cfg`) + catalogue (animals, rafts, upgrades) |
| `scripts/player/raft.gd` | The player: lanes, toot jump / air toot / flips, landing grades, FX |
| `scripts/player/touch_input.gd` | Swipe / tap / hold (+ keyboard) |
| `scripts/world/river.gd` | Water + banks, row generator (single / double / logs / ramp / coins), hit tests, pooling |
| `scripts/world/river_meshes.gd` | Rocks, logs, ramp, bean can, croc, bushes |
| `scripts/fx/camera_rig.gd` | Chase camera + menu camera |
| `shaders/river.gdshader`, `bank.gdshader`, `donut.gdshader` | Water, banks, raft icing |
| `scripts/dev/autopilot.gd`, `shots.gd` | Bot for `--autotest`, screenshots |
| `shaders/river_world.gdshaderinc`, `hills.gdshader` | Curved world + waterfall levels (shared), far hills |

## Test commands
Same as `docs/TECH.md §4`. `--animal=frog` previews another animal. `--start_dist=600` starts a run further down the river (600 = just before the first waterfall, 1600 ≈ the jungle). Bot runs: `--autotest --quit_on_death --seed=N` (capped at 300 s).

## Open questions for Keval
- Name ("Toot Run" is a placeholder). Portrait like Snow Rush, or landscape like Fart Rafting?
- Same brand as Fart Rafting (cross-promo) or its own thing?
- Difficulty: top speed 32 m/s and the croc rule are first guesses.
