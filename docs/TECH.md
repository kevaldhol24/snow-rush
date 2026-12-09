# Toot Run: technical guide

## Stack
Godot 4.3, GDScript, GL Compatibility renderer (widest device support), portrait 720×1280. Everything (UI included) is built in code; `scenes/main.tscn` is one node running `scripts/core/game.gd`. One autoload: `Save`.

## Code map
| File | Role |
|---|---|
| `scripts/core/game.gd` | Run states, speed and boost, scoring, pickups, landing grades, river features, collisions. Wires everything |
| `scripts/core/croc_chase.gd` | `CrocChase`: the croc, danger steps, cool-down, the bite |
| `scripts/core/power_ups.gd` | `PowerUps`: chili / cabbage / soda / magnet timers, effects, bubble and particles |
| `scripts/core/game_audio.gd` | `GameAudio`: music, pooled SFX, toots |
| `scripts/core/save.gd` | Autoload `Save`: save file (`user://toot_save.cfg`), shop catalogue, upgrades, settings |
| `scripts/player/raft.gd` | `Raft`: lanes, jump, boost, dive, flips, landing grades, raft FX |
| `scripts/player/touch_input.gd` | `TouchInput`: swipe / tap / hold, the boost button's area, keyboard |
| `scripts/world/river.gd` | `River`: water and banks, sections, obstacles, moving obstacles, features, hit tests, pooling |
| `scripts/world/world_look.gd` | `WorldLook`: sun, sky, fog, hills, biome blending at waterfalls |
| `scripts/world/jungle.gd` | `Jungle`: Synty FBX → mesh + material |
| `scripts/world/jungle_decor.gd` | `JungleDecor`: zones, scenery tables, landmarks, falls cliffs, pack obstacles |
| `scripts/world/jungle_obstacles.gd` | `JungleObs`: bark log, fallen tree, barrels, turtle, water decals |
| `scripts/world/decor_batch.gd` | `DecorBatch`: batched scenery chunks |
| `scripts/world/river_meshes.gd`, `meshes.gd`, `nature.gd` | Code-made meshes and the classic (no pack) scenery |
| `scripts/style/lowpoly.gd`, `art_style.gd` | Low-poly raft / animals / croc; classic style tests |
| `scripts/fx/camera_rig.gd` | `CameraRig`: chase camera, shake, boost FOV |
| `scripts/fx/run_fx.gd` | `RunFx`: speed lines, coin sparkle, waterfall mist |
| `scripts/fx/perf_monitor.gd` | `PerfMonitor`: FPS line and adaptive 3D resolution |
| `scripts/ui/ui.gd` | `UI`: menu, HUD, shop, settings, pause, game over |
| `scripts/dev/dev_flags.gd`, `autopilot.gd`, `shots.gd` | Command-line flags, the bot, screenshots |
| `shaders/` | `jungle*`, `river*`, `bank`, `water_decal`, `sun_shaft`; classic: `world`, `nature`, `hills`, `outline`, `donut` |
| `tools/prepare_jungle.py` | Synty pack → `assets/jungle/` |
| `tools/bake_glb.py` | Meshy GLB → flat per-face colours, fitted (height, feet at 0, yaw, hat recolour) |
| `tools/gallery.gd`, `probe_*.gd`, `bb.gd` | Model line-ups and FBX probes |

## The Synty pack
`assets/jungle/` is gitignored (this repo is public). Its source is the private repo `kevaldhol24/Game-assets`, folder `POLYGON_NatureBiomes_TropicalJungle_SourceFiles_v3`.

```bash
# clone only the jungle folder (about 240 MB)
git clone --filter=blob:none --no-checkout https://github.com/kevaldhol24/Game-assets ~/game-assets
git -C ~/game-assets sparse-checkout set POLYGON_NatureBiomes_TropicalJungle_SourceFiles_v3 && git -C ~/game-assets checkout
pip install pillow
python3 tools/prepare_jungle.py ~/game-assets/POLYGON_NatureBiomes_TropicalJungle_SourceFiles_v3 --project .
# add --all-fbx to copy every model (for tools/gallery.gd), not only the ones the scripts name
godot --headless --path . --import
```
The script copies the FBX models the scripts name (a quoted `"Env_…"`, `"Prop_…"`, `"Bld_…"`, `"Veh_…"`, `"FX_…"` or a `fbx/<name>.fbx` path), downscales textures to 512 px (the atlas to 1024) and writes `mats.json` from Synty's material list. **A new model only ships if its name appears as a literal in a script.**

## CI (`.github/workflows/android.yml`)
On every push to `main` and every pull request:
1. With the `ASSETS_TOKEN` secret: check out the jungle folder of `Game-assets`, run `prepare_jungle.py`. Without it: the classic fallback.
2. Import, then a **smoke test**: the bot plays 300 s headless (seed 12); script errors fail the build.
3. Export a debug APK signed with `ci/debug.keystore`. Version name from `VERSION`, version code 100 + run number. The jungle build leaves out `assets/nature/`.
4. Pushes to `main` (`PUBLISH_BRANCH`) also publish the APK to the `toot-run-latest` release and the web build to `gh-pages`.
5. Pull requests (from this repo) publish their APK to a `toot-run-pr-<n>` prerelease, replaced on every push, so Keval can install it from his phone. Delete old ones after merging.

**`ASSETS_TOKEN`:** a fine-grained personal access token with *Contents: read-only* on `kevaldhol24/Game-assets` only, saved as a repository secret of this repo.

## Cloud session setup
```bash
mkdir -p ~/godot && cd ~/godot
wget -q https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip
unzip -q *.zip && rm *.zip && mv Godot_v4.3-stable_linux.x86_64 godot
```
For a local APK (rarely needed now CI builds it): the export templates and an Android SDK stub with `platform-tools/adb` and `build-tools/34.0.0/apksigner` (`dl.google.com` is blocked in cloud sessions; build apksigner from `LineageOS/android_tools_apksig`). The old steps are in `docs/archive/snow-rush/TECH.md §4`.

## Testing
| Task | Command (`G=~/godot/godot`, from the repo root) |
|---|---|
| Import | `$G --headless --path . --import` |
| Bot run | `$G --headless --path . --fixed-fps 60 -- --autotest --quit_on_death --seed=12` |
| Screenshot | `xvfb-run -a -s "-screen 0 720x1280x24" $G --rendering-driver opengl3 --path . -- --shots=/abs/dir --shot_times=8 --run --still --start_dist=600 --seed=5 --density=1` |
| Scenery stats | `$G --headless --path . -- --batch_stats --seed=3` |

- The bot run is **deterministic per seed**: the same `AUTOTEST` / `BUMP` lines every time. For a refactor, diff them before and after.
- The bot stops at 300 s of game time (`alive_at_cap`). It prints `AUTOTEST` every 20 s, plus `BUMP` / `HIT` / `PICKUP` lines.
- Software rendering runs at about 3 fps; give screenshots a long timeout.
- Headless "Parameter m is null" and shader global-uniform errors come from the dummy renderer and are harmless.
- GDScript: avoid `:=` when the right side is a Variant (array element, `abs()`, `lerp()`); give an explicit type.

## Dev flags (after `--`)
| Flag | Effect |
|---|---|
| `--autotest` / `--quit_on_death` | The bot plays; quit when it dies (or at 300 s) |
| `--seed=N` | Fixed river |
| `--run` / `--still` | Start a run / freeze the world (screenshots) |
| `--start_dist=D` | Start D metres down the river |
| `--shots=DIR --shot_times=a,b` | Save PNGs, then quit (`--shop`, `--settings` open those screens) |
| `--obstacles` | Force obstacles on |
| `--showcase` / `--showcase_at=D` | One of each new obstacle, 30 m apart |
| `--dive` | Hold a dive (with `--still`) |
| `--density=N`, `--animal=id` | Scenery density, rider |
| `--power=chili,cabbage,soda,magnet` | Start the run with those power-ups on |
| `--food_showcase` | The three foods and a chest just ahead (with `--run --still`) |
| `--batch_stats` | Triangles per model, obstacle and feature lists; quit |
| `--style=toy\|cel\|voxel\|cartoon` | Classic look only |

In game: Settings → DEV: NEVER DIE, DEV: CLEAR RIVER.
