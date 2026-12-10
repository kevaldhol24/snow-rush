# Dev log

One entry per task or session, **newest at the top**. Entries before 2026-12-03 are about Snow Rush (the snowboard game). Append; never rewrite history (fix mistakes with a new entry).

**Entry template**
```
## YYYY-MM-DD: <short title>
**Phase:** <n> · **Commits:** <hashes> · **Build:** <APK sent? version>
**What:** what was done (bullets)
**Why:** the reason / feedback / decision (link D-xxx)
**How:** notable implementation details, tools, gotchas
**Result / feedback:** test results, screenshots taken, Keval's feedback
**Next:** what's left or next up
```

---

## 2026-12-09: Ramp, rock variety, shadows (0.16.0)
**Phase:** P2 visual polish · **Build:** PR preview release
**Feedback (Keval, phone, PR 11):** "It good merge it" (PRs 10, 11 merged). The ramp floats on the water: make it reach the bed and drop the side sticks. Cone-shaped stones in clusters of the same stone look bad: add variants. Everything is shadowless: work on lighting and shadows, minding performance.
**What:**
- Ramp: sides, back and a new front face go down to the bed (`ObstacleKit.BED`); driftwood rails removed.
- Rocks: six models (Rock_01–05, Round_01), each either way round, model and turn varied separately. Tall rocks: Spike_01, Spike_02 and the blocky Rock_06, either way round. Obstacles of the same kind within 6 m never get the same model.
- Shadows (D-030): soft shadows on the bed under obstacles; dappled canopy shade on the water under overhanging trees (`water_decal` modes 3 and 4).
- Showcase (`--showcase_at`) gains a rock row, a tall-rock row and a ramp.
- Then Keval: "I mean the forest shadow and shadow of animal on raft to make it alive". Added (D-031): a sun shadow map over 12 m round the raft on every quality (the rider shades its deck; near rocks and trees shade the raft and banks), deeper hero shade in shadow (30 %), and dappled forest shade on the banks in the bank shader (per-zone `shade`).
**Result:** screenshots; perfect bot seeds 3 and 12 alive at the cap; no script errors. The shadow pass adds ~40k triangles: fps to check on the phone.
- Keval, 10 Dec: "getting average of 30 fps" (was ~55). The shadow map is now High only (Low: off), and the bank's leaf shade is one noise lookup without the stir.
**Next:** Keval: fps on Low and on High.

---

## 2026-12-09: River bends and a bigger waterfall (0.15.0)
**Phase:** P2 visual polish · **Build:** PR preview release
**What:** (D-029)
- Bends: `Game.river_bend(d)` (two sine waves) drives `curve_side` up to 0.0045 (was a gentle 0.0009 sine); eased to straight in the last ~110 m before a waterfall. The camera looks into the bend and rolls a little.
- Waterfalls: 9.5 m drop (was 7; `River.FALLS_H` and the `falls_h` global are now set from one constant); 18 soft spray puffs (`shaders/falls_mist.gdshader`, camera-facing, rising and breathing, one draw call) at the foot, higher than the lip; lip cliffs scale with the drop.
**Why:** Keval picked it next; the river ran dead straight and the falls didn't read as a big moment.
**Result:** screenshots of a bend and the falls; perfect bot seeds 3, 9, 12 alive at the cap, seed 7 died at 204 s; no script errors.
**Next:** Keval's phone test: are the bends too strong or too weak?

---

## 2026-12-09: Volcano Valley (0.14.0)
**Phase:** P2 visual polish · **Build:** PR preview release
**What:** (D-028) a fifth zone after Canyon Gorge: low red sun, pink sky, dark banks, deep teal water; red-flowering Pohutukawa trees, rock spikes, cliffs, tiki torches; landmarks: monoliths, rock spikes. The volcano stands on the skyline (WorldLook.volcano, fades in and out with the zone).
**Why:** Keval approved the four zones ("looks good", with the gorge rocks fix, merged in PR 9) and said do the next one.
**How:** a volcano placed with the scenery never showed: at 100+ m it is fogged out, and closer it falls outside the narrow portrait view. So it follows the camera like the sky, with fog off and its colour hazed toward the fog.
**Result:** screenshots; ~85–120k triangles; bot seed 12 alive at the cap, no script errors.
**Feedback (Keval):** "looks so much saturated". Agreed: the orange sun on top of the 1.15 saturation grade turned rock, banks and hero orange. Now a softer sun (1.55, paler), a neutral ambient, a muted fog, and zones can set their own grade (`sat`: 0.92 here, 1.15 elsewhere).
**Next:** Keval's phone test.

---

## 2026-12-09: Four river zones (0.13.0)
**Phase:** P2 visual polish · **Build:** PR preview release
**What:** (D-027) zones change at each waterfall and now each look different.
- Lost Ruins: low orange sun, warm haze, darker water.
- Pirate Cove (new, replaces Palm Jungle): sand banks, palms leaning far over the water, driftwood, starfish, coconuts, torches; landmarks: dock, pirate shack, shipwrecks, whale skeleton, canoe; bright lagoon water.
- Canyon Gorge (new): rock walls (Cliff_01 near, Cliff_02 behind) with vines down their faces, cool high light, deep teal water; landmarks: cave, rock spikes, monolith.
- Overhanging trees per zone: big trees (jungle, ruins), leaning palms (cove), none (gorge).
**Why:** Keval picked "Scenery variety" after the difficulty pass; sound comes last (big job).
**How:** Cliff_03 (3.2k triangles) first pushed the gorge to 210k triangles; dropped from the layers and fewer mid cliffs → ~126k. Cove ~81k.
**Result:** screenshots of all four zones; bot seed 12 alive at the cap, no script errors.
**Feedback (Keval, phone):** "looks good"; in the gorge some edge rocks reach out over the river, in the air. Fixed: bank rocks and rock landmarks are pushed out until their whole footprint (any rotation) is on the bank, and sunk a little deeper.
**Next:** Volcano Valley.

---

## 2026-12-09: Difficulty and the croc (0.12.0)
**Phase:** P1 gameplay · **Build:** PR preview release
**What:** (D-026)
- Speed: top 32 → 38 m/s, time constant 75 → 100 s (~31 m/s at 2 min, ~35 at 3); hard cap 42 m/s with chili or rocket on top.
- Obstacles: rows spread with the speed (up to 1.65× by 5 km) so forced lane switches stay possible; breathers between sections 24 → 15 m (1 km to 5 km); past 3.5 km only tier-2 sections.
- Croc: 12 s per bump before it drops back (was 9). One bump from the bite: red screen edges pulse, the croc comes closer (z 2.9) so its head shows, snapping, and the warning reads "ONE MORE BUMP AND IT BITES!". No red during the start-of-run chase.
- Dev: `--bot_skill=0..1` for the autopilot (misses some obstacles, looks less far ahead, rethinks lanes less often).
**Why:** Keval picked "Difficulty and the croc": the game should get hard by 2–3 minutes, and the croc should be a threat you can see.
**How:** a fixed 1.2× row spread was tried first and was unfair: at 35 m/s, "BB." then ".BB" 13 m apart can't be dodged and even the perfect bot died there. Speed-scaled spread fixed it.
**Result:** bot at skill 0.85, seeds 1–8: died at 11, 37, 41, 86, 95, 169, 229, 270 s (median ~90 s; before: ~141 s). Perfect bot: seeds 3, 7, 12 alive at the 300 s cap, seed 9 died on a pillar at 204 s. No script errors. Screenshot: croc alarm.
**Next:** Keval's phone test; the numbers are guesses until he plays them.

---

## 2026-12-09: Missions and player level (0.11.0)
**Phase:** P1 gameplay · **Build:** PR preview release
**What:** `scripts/core/missions.gd` (D-025): three missions from 11 kinds (coins / distance / waterfalls in one run, flip combo, perfect flips, tunnels, toot rockets, bridges and fallen trees gone under, power-ups, total coins, runs), goals scaled by level, dealt from a seeded sequence. Done: popup in the run, +100 XP, +50 coins, replaced at the next run. XP also from distance (1 per 25 m, paid once even with a revive). Levels: 200 + 100(n−1) XP, +100 × n coins, score ×(1 + 0.1(n−1)) on run score and tricks. Menu: a level / XP / missions panel under a smaller title; game over: the same card with "LEVEL UP!". Save gains xp, level, missions, m_seq.
**Why:** Keval tested PR 5 + 6 ("looks good"; both merged) and picked missions next: the look is close, and nothing yet brings a player back after a few runs.
**Result:** bot seeds 12 and 3 alive at the cap, no script errors (gameplay unchanged). Screenshots: menu, game over.
**Next:** Keval's phone test; tune goals after a few real runs.

---

## 2026-12-09: Toot rocket (0.10.0)
**Phase:** P1 gameplay · **Build:** PR preview release
**What:** the toot is now a power-up (D-024). Beans fire a toot rocket: the raft rises to 8.5 m on a green jet and wobbles, flies at 1.5× for 4 s (+0.5 s per upgrade level) over every obstacle, collects a line of sky coins in its lane (lanes still switch), and the croc drops back two steps; then it falls back with 0.8 s of grace. The TOOT button, gas meter and boost are gone; flips no longer need gas; perfect flips give points only. HUD: a TOOT ROCKET timer bar. Tutorial: "Eat BEANS for a TOOT ROCKET!". Upgrade "Toot Tank" → "Toot Rocket" (same save id). Dev: `--power=beans`.
**Why:** Keval: the toot felt forced. Claude's read: a self-refilling boost button is never a real decision and adds a fifth control; as a rare, visible pickup it becomes a highlight. Keval picked this from three options.
**How:** while rocketing (and falling from it), collisions, ramps, turtles, dives and jumps are off; the tunnel camera only drops when the raft is low; the boost FOV widening is off during the rocket so the hero stays big.
**Result:** bot seeds 12 and 3 alive at the cap, no script errors, both took beans twice. Screenshots of a rocket.
**Next:** Keval's phone test.

---

## 2026-12-09: Phone feedback on the obstacle pass (0.9.1)
**Phase:** P2 visual polish · **Build:** PR 5 preview release
**Feedback (Keval, phone):** rocks and pillars float (the water is clear now); the gate walls are one piece repeated; remove the rolling drum; no constant bubbles, a V-shaped foam wake instead; a splash on landing with water on the camera; he wanted a real tunnel (two lanes blocked by big rock, one lane through); the waterfall lip looks bad with the clear water, and why does the raft jump at the lip; the forest is a little too dense.
**What:**
- Grounded obstacles (rocks, spikes, columns, ruin walls) have their underwater part stretched down to the bed (`ObstacleKit.grounded`).
- Gates are rock tunnels: Env_Rock_Arch_01 over the open lane, Env_Rock_Cliff_02 over the walled lanes out to the banks, 5 m deep, base on the bed; they hit along their length. Sections now block two lanes.
- The drifting (rolling) barrel is gone: "D" places a rock.
- Wake: a V of foam arms (`shaders/wake.gdshader`) streaming back from the stern; the spray particles only fire on lane changes.
- Landing: a bigger splash ring and drops on the camera (`scripts/fx/lens_drops.gd`, drawn circles, cheap).
- Waterfall: the lip launch (6 m/s up) was a design choice for air time over the drop; now it only tips over (1.2 m/s) and falls. The water rushes and goes opaque over the last 10 m, the face and the pool are bright white water (the clear water showed the step as a grey band).
- Forest: near trees 0.75 → 0.6, mid 0.6 → 0.48, overhangs 0.28 → 0.22 per step (about 20 % fewer; also ~25k fewer triangles in view).
**Result:** bot seeds 12 and 3 (fixed 60 fps) alive at the cap, no script errors. Screenshots: tunnels, grounded rocks, waterfall lip, scenery.
- Keval: "tunnels are still gates, I said a mid-long tunnel to go through." Tunnels are now 18 m long: the arch is stretched along the river by its roof (7.2 m of its 14.6 m depth; the longer feet are clipped to the ends), the rock beside it runs the full length, a shade darker. Opening 3.2 m × 5.5 m; the camera drops low (2.5 m), closer and straight behind while you're in one, so it never clips the rock. Sections spaced for the length. Bot seeds 12/3 alive at the cap, no errors.
**Next:** Keval's phone test.

---

## 2026-12-09: Obstacle pass: what you see is what hits you (0.9.0)
**Phase:** P2 visual polish · **Build:** PR preview release
**What:**
- Keval: obstacles poke into the next lane and you pass through them ("feels like I'm about to crash but not"); wants Subway-Surfers-style lane blockers, "make it professional"; coins sometimes sit inside obstacles; the fallen tree looks bad.
- Every jungle obstacle is a pack model fitted to its lane (`scripts/world/obstacle_kit.gd`): at most 2.3 m wide, never turned so it pokes sideways, lit with the hero key light (0.75).
- Hit areas are spans across the river, as wide as the model's own box (D-022). Inside a span = crash; touching its edge = bump.
- New obstacles: ruin **gates** (a wall bank to bank, arches over the open lanes: ride through), **ruin columns** (too tall to jump), **ruin walls along a lane** (long, like a train), a **shipwreck** over two lanes (long). Nine new jungle sections use them.
- Fallen tree: a whole canopy tree (Forest_01) lying across the river, roots on one bank, crown on the other, alternating with the rope bridge (dive). Logs are always pack driftwood (no more bark cylinders).
- Coins never inside an obstacle: after a section is built, coins in a jumpable obstacle go over it, coins under a bridge/tree go low, coins in a tall one are removed. Coins are 0.9× (were 1.25×).
**Why:** the old jungle models were scaled by height only and spun at random (rock spikes up to 3 m wide), while the hit was a fixed 1.95 m.
**How:** `ObstacleKit.fitted()` centres a model, base at 0, inside w×h×d. Bot: long obstacles count from their front; anything taller than 2 m is never jumped. Canoe tried for the long one-laner, dropped: it looks low enough to jump. Headless (dummy renderer) prints harmless "Parameter m is null" errors for the merged meshes; none under GL.
**Result / feedback:** bot seeds 12, 3, 7 (fixed 60 fps): alive at the 300 s cap, no script errors. Screenshots: each new obstacle close up, and a run.
**Next:** Keval's phone test (fps, readability of gates and walls); then scenery.

---

## 2026-12-09: Clear river water (prototype)
**Phase:** P2 visual polish · **Build:** PR preview release
**What:** see-through river like the Synty pack's: a river bed mesh (`river_bed.gdshader`: sand, pebbles, stones, weeds, caustics, depth-tinted) under a thin, alpha-blended surface. See `docs/ART.md` (Clear water).
**Why:** Keval asked whether matching the pack's clear water with a visible bed would improve the look. Claude: yes, probably more than the obstacle pass; the opaque water read as a canal.
**How:** first try left the bed grey-green and murky: the bed itself must carry the water colour (absorption tint), with the surface nearly clear. Grazing-angle opacity kept low, or the low chase camera sees no bed at all.
**Result / feedback:** bot seed 12 unchanged, no errors. Screenshots before/after (run and menu). Phone fps not measured yet.
**Phone test (Keval):** "looks good", about 55+ fps on Low (was ~60). Trimmed the bed shader a little (one noise call, fewer vertices).
**Next:** bed props (Synty rocks, weeds) only if fps allows; then the obstacle pass.

---

## 2026-12-09: Capybara on a bamboo raft (0.8.0)
**Phase:** P2 visual polish · **Build:** CI APK from the PR
**What:**
- Keval on the 0.7.1 pig and donut: "not working… not looking good at all". The Meshy pig reverted to the old model (now a 300-coin unlock); the donut look stays for the donut rafts.
- Concept sheet in Meshy (capybara/bamboo, monkey/log canoe, frog/lily pad, all low-poly): Keval picked the capybara (D-021).
- Capybara: Meshy image → 3D → remesh 3k → texture, then `tools/bake_glb.py` bakes one colour per face (no texture, 352 KB), recolours the hat khaki. Replaces `tools/fit_glb.py`.
- Bamboo raft in code (`LowPolyStyle.bamboo_raft`); rafts have a `kind`. Capybara + bamboo are the free starters; save v2 moves old default saves (pig + strawberry) onto them and keeps everything owned.
- A rider whose model is missing falls back to the pig.
- Keval: "the model looks good in Meshy but bad in the game" (pig and capybara). Cause: the sun is behind the chase camera, so the hero got flat front light, and the hero shader lifted the dark side to 55 %: facets vanished. Fix: modes 4/5 shade with a key light fixed to the camera (up-left) + a cool rim. Also: camera 7.2 → 6.5 m back, 4.4 → 4.0 up; rider ×1.15 (`Raft.ANIMAL_SCALE`); a soft contact patch under the rider; tutorial hints moved above the hero (they covered it).
**Why:** the smooth painted pig clashed with the flat Synty world; jungle animal + jungle vehicle fits the setting and gives the shop a roster to sell.
**How:** first bake converted colours to linear: Godot uses glTF vertex colours as they are, so the capybara came out red. Kept sRGB. Meshy's "Image" workspace URL is `/workspace?sidebar=image`.
**Result / feedback:** bot seed 12 (fixed 60 fps) no script errors; screenshots menu + run. Keval also said the toot feels forced; Claude's view in D-021, undecided. Keval: "never always agree with what I say."
**Phone test (Keval, after the lighting fix):** "good this feels good actually". PR builds now publish a `toot-run-pr-<n>` release so the APK installs straight from the phone.
**Next:** the obstacle pass (Claude's pick), or the roster / scenery / toot decision.

---

## 2026-12-09: New pig, riding motion, chunkier donut (0.7.1)
**Phase:** P2 visual polish · **Build:** CI APK from the PR
**What:**
- New pig rider made in Meshy (Nano Banana Pro concepts → image to 3D → remesh 5k triangles → texture, PBR off), replacing the Fart Rafting pig that looked like a pink block. `tools/fit_glb.py` stands it on y=0, scales it to 1.3 m and shrinks the texture to 1024 px (1.5 MB → 243 KB).
- Textured animals skip the low-poly simplify path and use the jungle shader's new mode 5 (texture + the hero's wrapped light).
- Riding motion: the animal leans against lane changes and springs back, looks into the turn, bobs a beat behind the raft.
- Donut rebuilt: chunkier ring, icing as a raised layer with a lip and tapered drips, toasted dough under the icing, bigger sprinkles. All five icing colours more saturated; the starter strawberry is now hot pink so the pig reads against it.
**Why:** Keval: "I don't like the obstacles, the main pig and raft, and the scenery needs a few changes." Polish before more P1 features; hero first.
**How:** Meshy's text-to-3D page 404'd; used its image workspace, then image to 3D. Its CDN is blocked from the cloud, so Keval uploaded the GLB. Godot extracts the embedded texture to `pig_0.jpg` on import (committed). The bot run must use `--fixed-fps 60` to be deterministic.
**Result / feedback:** bot seed 12 (jungle, fixed 60 fps) identical to before, no script errors. Screenshots: menu close-up and in-run from behind.
**Next:** Keval's look at the APK; then the obstacle pass, then scenery.

---

## 2026-12-09: Food power-ups and waterfall checkpoints (0.7.0)
**Phase:** P1 core loop · **Build:** CI APK from the PR
**What:**
- `PowerUps` (`scripts/core/power_ups.gd`): **chili** = fire dash (4 s, speed ×1.45, smash whatever you hit for +50, ride through bridges, croc drops back); **cabbage** = shield bubble (one hit or 20 s); **soda** = double jump (10 s, one air jump per airtime, `Raft.extra_jumps`); the magnet moved in here too. HUD bars for each.
- Foods spawn in the gap after about one section in three (`River.FOOD_CHANCE` 0.3, from 250 m), never in the coin line's lane; beans join the same table.
- Waterfalls are **checkpoints**: "CHECKPOINT n!", a chest in each lane after the landing (20 coins +10 per checkpoint; taking one takes the row). Game over shows checkpoints reached.
- Low-poly code-made chili, cabbage, soda can and chest (`RiverMeshes`), same flat style as the coins and beans. The Synty packs have no chili or soda; a Generic-pack chest is an option later.
- Dev: `--power=…`, `--food_showcase`; the bot prints `PICKUP` lines.
**Why:** Keval picked "food power-ups + checkpoints" as the first P1 step (D-020 accepted).
**How:** first try used the "glow" material: white emission washed the foods out to grey blobs at 10 m; plain vertex colour reads clearly. Scale 1.5.
**Result / feedback:** bot: seeds 5 and 12 (jungle) and 12 (classic) run 300 s with no script errors, ~10 checkpoints and 8–20 power-ups per run. Screenshots: foods and chest in the river; shield bubble, flames and fizz on the raft.
**Next:** Keval's playtest (frequency, durations, chest payout), then missions + player level.

---

## 2026-12-09: Repo cleanup, game.gd refactor, jungle builds in CI
**Phase:** P0 foundation · **Commits:** see PR · **Build:** first CI jungle APK once `ASSETS_TOKEN` is set
**What:**
- Docs rewritten for Toot Run: README, CLAUDE.md, `docs/GDD.md`, `docs/ART.md`, `docs/TECH.md`, `docs/ROADMAP.md` (new P0–P5 plan), `docs/ASSETS.md`; `docs/TOOT_RUN.md` split into those. Snowboard docs moved to `docs/archive/snow-rush/`. Decisions D-018 to D-020.
- `game.gd` 984 → ~600 lines: `GameAudio` (music, SFX pool, toots), `WorldLook` (sun, sky, fog, hills, biome blend), `RunFx` (particles), `CrocChase` (danger, chase, bite), `PerfMonitor` (FPS line, adaptive resolution), `DevFlags` (command line, batch stats). Dropped the classic look's never-shown vignette and dead glow settings.
- `tools/prepare_jungle.py`: the manual pack steps (copy used FBX, downscale textures, `mats.json`) as one script.
- CI: fetches the pack from the private `Game-assets` repo with `ASSETS_TOKEN`, a 300 s bot smoke test that fails on script errors, version from `VERSION` (0.6.0) + run number, builds on pull requests too. App name "Toot Run" (was "Toot Run (proto)").
**Why:** Keval chose P0 (automated builds, cleanup) before new features. Every APK was an 8-step hand job, and the root docs still described Snow Rush.
**How:** The bot run is deterministic per seed, so the refactor was checked by diffing its output: seeds 7 and 12 with the pack, seed 12 without, identical before and after. Screenshots before and after match.
**Result / feedback:** —
- Repo: renamed to `toot-run`; `main` is now Toot Run; the snowboard game is on branch `snow-rush-archive`. CI builds and publishes from `main`.
**Next:** Keval adds `ASSETS_TOKEN`; then P1 (power-ups, checkpoints, missions).

---

## 2026-12-05: Toot Run: where it stands, and the go/no-go plan
**What:** Keval asked whether it's worth moving forward. The answer: yes, as a time-boxed bet. Strong: the look, about 60 fps, the controls, a silly recognisable hook, the Fart Rafting tie-in. Risky: the fun is unproven, the genre is crowded, the pig is weak, there's no progression loop yet, and it's untested on low-end phones. Agreed: one milestone, then a closed test with about 10 people, then go/no-go. No more visual work before that. `docs/TOOT_RUN.md` is rewritten as the hand-over (status, the jungle build steps, controls, obstacles, look, budget, dev flags, the milestone).
**Next:** waterfall upgrade gates + food power-ups.

---

## 2026-12-05: Toot Run: a real boost, calmer barrels, no croc obstacles (0.5.2)
**Phase:** gameplay · **Build:** TootRunJungle.apk 0.5.2-boost (code 12), sent by hand
**Keval on 0.5.1:** the boost should speed up much more, so it feels like a boost. The dive is good. The low-poly pig is "not at all" right: do something later. The drifting barrel's rolling looked weird. Remove the crocodile as an obstacle.
**What:**
- Boost: an instant surge (speed at least 1.5× the target at once), ×1.75 held for the whole boost (1.4 s), speed approaching it at 40 m/s² during a boost, then fading at 0.6/s. The camera widens by up to 14° while boosting (`CameraRig.boost`).
- Drifting barrels float upright, bobbing and turning slowly (no rolling).
- No croc obstacles: "C" in the patterns becomes barrels (sections renamed). The chasing croc stays.
**Later:** the pig needs a proper model (the auto-simplified one isn't good enough).

---

## 2026-12-05: Toot Run: jump/boost split, dive, low-poly raft and pig (0.5.1)
**Phase:** gameplay + look · **Build:** TootRunJungle.apk 0.5.1-lowpoly-raft (code 11), sent by hand
**Keval on 0.5.0:** couldn't jump at all, it always boosted. Jump should work as before (no gas), with the toot boost separate. The duck isn't good at all: think of something. Remodel the raft and pig to match the pack.
**What:**
- Controls: tap or swipe up = jump (free); a round TOOT! button bottom right = boost (`TouchInput.boost_rect`: a finger there boosts and nothing else; keyboard Shift / B). The button greys out when gas is low. Space / ↑ / W jump.
- Dive replaces the duck: swipe down and the raft plunges under the water for 0.85 s (splash in, bubbles, splash out), clearing bridges and fallen trees.
- Low-poly raft and animals (`scripts/style/lowpoly.gd`): the animal models simplified to about 30 % with Godot's mesh optimiser (`ImporterMesh.generate_lods`, meshoptimizer), flat faces, vertex colours kept. The donut is rebuilt as a chunky faceted ring (icing with drips, dough, a wooden deck, chunky sprinkles). Both use the jungle shader (mode 4, vertex colour) with wrapped light so the shaded side reads against the river; no outlines. Crocs (obstacle and chaser) are faceted the same way.
- Dev: `--dive` holds a dive in still test shots.
**Next:** Keval's feel on the controls and dive, and whether the low-poly pig is right or needs a hand-made model.

---

## 2026-12-05: Toot Run: new controls + jungle obstacles (0.5.0)
**Phase:** gameplay · **Build:** TootRunJungle.apk 0.5.0-jungle-obstacles (code 10), sent by hand
**Keval:** on 0.4.5, Low ran 55–62 and High 50–55 fps. The log looked like a tiny stick, the stone arch read as a gate across the water, the rope bridge floated with nothing under it. He approved every proposed obstacle idea and asked that jumping cost no gas: toot gas becomes a quick boost.
**What:**
- Controls: tap = jump (free); swipe up (↑ / W / Shift) = toot boost (30 gas: speed ×1.45 easing back, the croc drops back one step); hold in the air = flip (no longer drains gas). Air toots are gone. Gas refills slowly on the water, from beans, and from perfect flips.
- The stone arch over the river is removed. Bridges rest on a rock pillar on each bank (`_anchor`).
- Obstacles (`JungleObs`, `river.gd`):
  - a fat bark log (jump);
  - barrel clusters (jump; replace the fallen palm "t");
  - tall rock pillars as boulders (they must look unjumpable);
  - crocs that surface as you come near (jump; the old cartoon croc for now);
  - barrels drifting across the lanes, arriving in their row's lane at the raft;
  - a giant fallen tree across the river, alternating with the rope bridge (duck).
- Features the raft reacts to (`River.features`, `Game._feature_step`):
  - turtles (the pack's animated turtle: a bounce like a ramp);
  - whirlpools (slow ×0.72 and a spin);
  - rapids (bumpy hops).
- Water decals (`shaders/water_decal.gdshader`): foam rings round obstacles, a turning whirlpool, choppy rapids.
- 10 new jungle-only sections; jungle pieces come up twice as often.
- Dev: `--showcase` / `--showcase_at=d` (one of each at fixed distances, for close-up renders) and `--obstacles`. Settings "DEV: CLEAR RIVER" (renamed, off by default) hides all obstacles.
- The bot now avoids crocs and drifting barrels, won't cut across a lane with something right ahead, and stays put unless another lane is clearly better. Two seeds ran 7.7 km clean.
**Next:** Keval's feel and FPS feedback; the croc and turtle sizes; then raft and pig (and the croc) restyled.

---

## 2026-12-05: Toot Run: no shadows, no tree swapping (0.4.5)
**Phase:** look-dev · **Build:** TootRunJungle.apk 0.4.5-no-pop (code 9), sent by hand
**Feedback on 0.4.4:** High 40–55 fps, Low a steady 60–61. Keval prefers Low: smoother and it looks better. Remove shadows completely. Trees still changed as they came near: not just colour, the whole shape (card → full model), right in the focus area.
**Fixes:**
- No shadows in the jungle look, at any quality (`apply_settings`).
- No card swapping (`JungleDecor.SWAP_CARDS = false`): trees by the river are always full models; background trees are always cards. Nothing changes shape in view. To pay for it: fewer near-layer big trees (the overhanging row carries the look), the light cliff only, one batch per model (no separate shadow copies). About 130k scenery triangles, 96 batch draw calls, no shadow pass.
**Lesson:** LOD swaps of hand-made cards are very visible in a runner, where everything comes straight at the camera's focus. Only swap well inside the haze, or not at all.
**Next:** Keval's FPS on High and Low.

---

## 2026-12-05: Toot Run: tree colour pop, 30 fps, blue water (0.4.4)
**Phase:** look-dev · **Build:** TootRunJungle.apk 0.4.4-jungle-perf (code 8), sent by hand
**Feedback on 0.4.3:** far trees yellowish, then suddenly coloured as they come close; 30 fps on 1x (fine to cut density or shadows for 60); the water's good but too green, make it blue.
**Fixes:**
- Colour pop: the far cards were tinted far brighter and yellower than the full models (palms 2.6×). Their tints now match the full models' average leaf colour, measured from the textures (`treeForest` 0.88/1.12/0.6), and cards get little light through them (`translucency` 0.12).
- FPS: shadow map 1024, hard filter, 32 m shadow distance; full detail within 30 m (40 m chunks); a shorter draw range (80 m, fog to 130 m); fewer near big trees (palms in their place), overhangs, vines, tropical bushes, cliffs and shafts; fewer edge plants. Scenery was 105k triangles + shadows; now about 107–200k counted with shadows.
- Water: deep blue / sky-blue shallows, self-lit 0.42.
**Next:** Keval's FPS. If it's still under 60: graphics Low (shadows off) is the next lever.

---

## 2026-12-05: Toot Run: fixes from Keval's phone test of 0.4.2 (40 fps at 1x)
**Phase:** look-dev · **Build:** TootRunJungle.apk 0.4.3-jungle-fixes (code 7), sent by hand
**Feedback:** the water was too shiny (a flat white surface); trees disappeared past ~3000 m, with none at all by 5000 m; the forest was good but the plain zone (Pirate Cove) far too bright; the waterfall edge flickered; 40 fps at 1x.
**Fixes:**
- Vanishing scenery: each batch chunk's culling box had a fixed height, and the river drops 7 m per waterfall, so after about four falls the trees were culled. The box now sits at the chunk's own height (`DecorBatch._get_chunk(…, y)`).
- Waterfall flicker: the water mesh (a vertex every 1.5 m) and the banks (cut every 2 m) stayed with the camera while the 2.5 m lip scrolled through them, so the lip's shape jittered. Both are now snapped to the world (`push_globals`: position z = fposmod(dist, step)).
- Water: no specular and much less sky reflection in the jungle look.
- Pirate Cove → "Palm Jungle": the forest's light and banks, palms and banana mixed with canopy trees.
- FPS: the soft shadow filter goes to low, 40 m chunks (fewer draw calls), full-detail trees within 38 m, slightly fewer overhanging trees.
- The dev jump (`--start_dist`) now lands at the right river level (the test renders showed the world sunk below the camera).
**Next:** Keval's FPS on 0.4.3.

---

## 2026-12-05: Toot Run: jungle tunnel (dense canopy, backlit sun, sun haze), obstacles off
**Phase:** look-dev · **Build:** TootRunJungle.apk 0.4.2-jungle-tunnel (code 6), sent by hand
**What:** Keval's feedback on 0.4.1: the light shafts were flickering stripes, not light; he wants a dense big jungle with the stream running through it, lighting like the pack's shots, and no obstacles for now.
- Obstacles and ramps off: Settings → "DEV: NO OBSTACLES" (on by default; the autotest keeps them).
- Canopy tunnel: big trees (Forest LOD2) overhang both banks, leaning in, with vines; dense near and mid layers; the hills are hidden (the distance is haze).
- Distance detail: each big tree also has its 12-triangle card. `DecorBatch` tiers: 30 m chunks, full models closer than 42 m, cards beyond.
- Light: the sun is ahead and low (backlit), warm, with warm olive shade. Leaves glow when lit from behind. Haze glows warm towards the sun (`haze_col` in `river_world.gdshaderinc`, fake in-scattering, in the bank, water and jungle shaders). A colour grade (saturation 1.15, contrast 1.06).
- Shafts: static soft beams over the river, strongest looking towards the sun (no stripes, no flicker).
- Water: self-lit so it stays turquoise in the shade; softer sun reflection.
- Shadows only from the overhanging trees, which dapple the water.
- Tried glow: it smeared the coins into white blobs; off.
**Honest limit:** Godot's mobile renderer has no volumetric fog, bloom quality or the post grading of the pack's desktop renders. The look comes from shadows, backlight, haze and grading instead.
**Result:** about 200–310k triangles counted (shadow pass included), 180–240 draw calls; the autotest is clean.
**Next:** Keval's FPS and look feedback. Pirate Cove is still open and bright (not a jungle).

---

## 2026-12-05: Toot Run: jungle look pass (light, sky, water, canopy, sun shafts) + dev "never die"
**Phase:** look-dev · **Build:** TootRunJungle.apk 0.4.1-jungle-look (code 5), sent by hand
**What:** Aimed at the pack's own screenshots: golden side sun (shadows from the big trees only, 45 m), cool blue shade, haze from 28 m; a painted sky (`shaders/jungle_sky.gdshader`: blue overhead to a pale horizon, a sun glow, wind-swept streaks and low puffs); clear water (sandy, pebbly bed and caustics in the shallows, deep teal in the middle and in pools, foam patches racing to the camera, sun glints); banks textured with the pack's grass, damp sand and sandstone; canopy trees (Forest LOD2) and red pohutukawa crowding the banks, some leaning over the water with vines; fake sun shafts (`shaders/sun_shaft.gdshader`, additive beams turned to the camera). Far big trees are 12-triangle cards. Rocks are tinted warm sandstone. The far hills are only a haze silhouette. The fallen-palm obstacle is gone (it becomes a log in the jungle). Settings → "DEV: NEVER DIE": a crash puts you back on at once, with obstacles cleared and a full tank.
**How:** shader globals `jungle_look` and `sun_dir`. River, bank and the jungle shader branch on `jungle_look`; the classic look is unchanged. `DecorBatch.shadow_keys`; pooled nodes no longer cast shadows unless set (obstacles do).
**Result:** reads as rapids through a jungle. Cost: about 150–220k triangles plus the shadow pass (300–400k counted), 180–230 draw calls. That's heavy: the phone's numbers decide what to cut (shadows on Low, fewer canopy trees).
**Next:** Keval's FPS on the Oppo; then raft and pig in the pack's style.

---

## 2026-12-05: Toot Run: Synty POLYGON Tropical Jungle scenery (v0.4 jungle)
**Phase:** look-dev · **Build:** TootRunJungle.apk (`com.kditlabs.tootrun.jungle`, 0.4.0-jungle), sent by hand
**What:** Keval bought Synty POLYGON Tropical Jungle (one-time licence, D-017) after a phone test with the free Starter pack (`TootSyntyTest.apk`: scenery batched, density 1–8×, FPS meter). The river is dressed with it: three zones, one per waterfall (Jungle River, Lost Ruins, Pirate Cove), each with its own palette and scenery layers (edge plants, palms leaning over the water, mid trees, a far wall of 12-triangle tree cards), plus landmarks (rock arch over the river, wrecks, a dock with tiki torches, ruins, a volcano). Obstacles: Synty rocks, boulders, barrels (cove), driftwood logs, the rope bridge (duck), a fallen palm (duck); ramps of bark planks with driftwood rails.
**How:** `Jungle.mesh(name, lod, scale)` builds one ArrayMesh from a pack FBX at a chosen LOD, with `shaders/jungle.gdshader` on each surface; textures come from Synty's material list (`assets/jungle/mats.json`). Foliage: vertex colour blue = leaf (alpha cut), else bark; red = wind weight. Rocks: one-sample projection along the face's main axis, plus moss on top. `DecorBatch`: one MultiMesh per model per 60 m of river, freed behind the camera, hidden past 110 m. `JungleDecor` holds the zones, scenery tables, landmarks and obstacle models. The adaptive 3D resolution drops to 60 % under 50 fps. Without the pack (CI builds), the game runs the classic biomes.
**Licence:** Synty files are never committed (the repo is public): `assets/jungle/` is gitignored, and Synty forbids feeding its models to generative AI.
**Result:** about 100–140k triangles and 190–230 draw calls per frame. An 8.4 km autotest ran clean.
**Feedback (Keval):** not yet close to the pack's own screenshots: too bright. He wants their water, light (sun shafts), sky and big trees, with rapids running through a jungle. He also wants the fallen-palm obstacle removed. Raft and pig come later.
**Next:** the environment look pass (light and grade, sky, water, canopy, sun shafts).

---

## 2026-12-05: Toot Run: cartoon style by default + stylized nature models
**What:** Keval kept the animal, found the code-made trees and rocks "so bad", and asked for proper CC0 models. Poly Haven is realistic photo-scans (wrong for a cartoon game), so I used Quaternius' Ultimate Stylized Nature (CC0), through a Godot port on GitHub (the cloud session can only download from GitHub). 63 models; textures downscaled from 4K to 1024 (was 228 MB). The cartoon style is now the default.
**How:** `Nature.mesh(name, rock_tex, height, max_w)`; `River.DECOR` per biome; the river's rock/boulder obstacles use the pack's rocks. Fixed: FBX node rotation (models lay flat), canyon rocks spilling over the water (footprint cap `max_w`).
**Result:** a large visual step. Performance: 155–177 draw calls and 73–161k triangles after the cuts (no scenery shadows, a 95 m draw range, no coin outlines). The bot still runs clean.
**Next:** Keval's phone check (FPS meter in Settings); ramps, logs and bridges still code-made; then the gameplay list.

---

## 2026-12-05: Toot Run "cartoon" style test (Cut the Rope / Where's My Water target)
**What:** `--style=cartoon`: a warm key light, lavender ambient so shadows are coloured, not grey; a soft two-tone light ramp; glossy candy highlights; a warm rim; painterly top-to-bottom gradients; outlines in a darker purple-ish shade of each object's own colour; candy-blue water with soft rounded foam, drifting sparkles and a dark edge line; painted-blob grass; soft glow and a vignette.
**Why:** Keval disliked all of toy / cel / voxel and wants a proper cartoon look like Cut the Rope / Where's My Water.
**Result:** v1 was overexposed (ramp and pig face blown out); v2 toned down exposure, glow and highlights and has stronger outlines. Closer, but the models themselves (proportions, painted textures, the character's face) are now the limit, not the lighting.

---

## 2026-12-03: Toot Run art style test (toy / cel / voxel)
**What:** a dev flag `--style=flat|toy|cel|voxel` that renders the same game in four styles. Comparison sheets of Pine Creek, Red Canyon and the menu were sent to Keval. The default stays flat until he picks.
**How:** `scripts/style/art_style.gd`: every procedural mesh passes through `ArtStyle.process` in `Meshes._finish`. Toy/cel get smooth normals and an inverted-hull outline pass (`shaders/outline.gdshader`). Voxel rebuilds each mesh from cubes (surface sampled into a grid, hidden faces dropped, light baked per face), the animal and the donut included. Lighting per style is in `shaders/style_light.gdshaderinc` (wrapped soft / 3 bands / lambert); water and banks get crisp foam, or blocky patterns and terraces.
**Found:** the older cone/cylinder/sphere builders wind triangles inside out. Flat shading hid it; outlines exposed it. `ArtStyle._fix_inside_out` flips a mesh when most of its triangles face its spine.
**Next:** Keval picks a style; then the style pass becomes real (props redesigned for it, not just filtered), then toot charge jump → upgrades + waterfall gates → new obstacles and food power-ups.

---

## 2026-12-03: Toot Run v0.2: curved world, waterfalls, biomes, sections, duck, juice
**What:** curved world; real 7 m waterfalls you fly off; three biomes (Pine Creek, Red Canyon, Jungle Falls) switching at each waterfall; 19 hand-made sections in place of random rows; swipe down to duck under footbridges and fallen trunks; squash and stretch, head turns and toot strain on the animal; slow-mo + FOV punch on PERFECT; speed lines, coin sparkles, waterfall spray, camera roll; far hills in place of the snowy mountains. Details in `docs/TOOT_RUN.md`.
**Why:** Keval wants it to look polished (Subway Surfers as the bar), not like a generic AI-made game, and asked for the best version to try. We agreed: stay on Godot for native performance.
**How:** global shader params + a shared include (`river_world.gdshaderinc`) for the curve and the stepped river level. CPU mirror `River.level_at` / `hard_level`, with a render reference eased after the raft so the waterfall drop is a camera dive, not a jump. Two palettes in the water/bank shaders, switching at `pal_d` (the next waterfall).
**Result:** bot over 7 seeds: no script errors; it reaches the 300 s cap (8.4 km) on 5 of them; it died twice on rocks with an empty toot meter. Screenshots of every biome, the waterfall approach and the dive look right.
**Next:** Keval plays it. Open: a proper rigged and animated hero animal (the biggest remaining gap), difficulty for humans (the bot is too good to judge by), more section variety.

---

## 2026-12-03: Toot Run builds: APK release + GitHub Pages
**What:** CI on `toot-runner` now publishes the APK as the `toot-run-latest` pre-release and the web build to `gh-pages` (https://kevaldhol24.github.io/snow-rush/). Added a "Web" export preset (no threads, Compatibility renderer).
**Why:** Keval couldn't find the APK. The Actions artifact is a zip at the bottom of the run page, needs a login and doesn't show in the mobile app.
**Result:** the local web export (39 MB, mostly the 35 MB engine wasm) boots and plays in headless Chrome.

---

## 2026-12-03: Toot Run prototype (branch `toot-runner`)
**Phase:** side project, prototype · **Commits:** this commit · **Build:** CI debug APK from the `toot-runner` branch (`TootRun-apk` artifact)
**What:** a new game on this Godot project. An endless 3-lane river runner with Fart Rafting's animals on a donut raft: swipe = lane, tap = toot jump, tap in the air = air toot, hold in the air = flip, toot meter, ramps, coins, toot beans, magnet, a croc that closes in on each bump, shop (10 animals, 5 icings, 4 upgrades), revive. Details: `docs/TOOT_RUN.md`.
**Why:** Keval wanted a new runner reusing Fart Rafting (TootRapids). We discussed lanes vs free steer and he agreed to soft 3 lanes (D-016), because one finger can't steer and also tap/hold.
**How:** the snowboard-only code was removed on this branch (rider, track, terrain, generator, world, bump probe; `main` keeps it). Kept: CI, export, UI kit (restyled screens), `Meshes` helpers, the fog shader, `Pool`, dev shots/autopilot pattern. The animals were exported from TootRapids' own `makeAnimal()` to glTF (vertex colours) by a Node script; the raft, water, banks and croc are new code. Audio: TootRapids' CC0 toots/SFX and Keval's music. New package id `com.kditlabs.tootrun` so it installs next to Snow Rush.
**Result:** headless bot over 8 seeds: no script errors; it dies at a median of ~2.4 km / ~105 s (bot limits: late lane picks, landing on rocks). xvfb screenshots of menu, shop, gameplay, flip, croc look right.
**Next:** Keval plays the APK → feel of tap-to-jump latency (fires on release), flip timing, speed curve, croc rule; then name / orientation / brand.

## 2026-11-12: Steering sensitivity + Phase 1 sign-off, merged to main
**Phase:** 1 → **done** (Keval's go) · **Commits:** sensitivity commit + this docs/merge commit · **Build:** `SnowRush-v0.3.1-phase1-debug.apk` (versionCode 5, sent in chat)
**Feedback (Keval, on v0.3.0):** "it is good but now it is a little bit uncontrollable, like too much sensitive. And let's now work on phase 2, looks and graphics." → treated as the Phase 1 go, with the sensitivity fix included.
**What:** full lock needs more finger travel (0.36/0.27/0.20 of screen width, was 0.24/0.17/0.12); response curve `|x|^1.6`; max heading 62 → 55°; heading chase 6.5 → 4.0/s; max yaw rate 2.4 → 1.6 rad/s; camera heading swing 0.4 → 0.3, smoothed on its own (3/s).
**Result:** autotest 10 seeds: ghost_fail 0, no errors, median ≈ 17.7 km (min 2.5 km on seed 3, max 60+ km).
**Merge:** `phase-1-wip` merged into `main` locally (with Keval's `de811d0` pointer commit; CLAUDE.md note updated for Phase 2). Push is still blocked from the cloud session (GitHub not linked), so it ships as a git bundle with `main` + `phase-1-wip`.
**Not done from Phase 1 (carried to Phase 2):** feature visuals still `queue_free` per feature; on-device FPS measurement.
**Next:** Phase 2 look-dev. Asset packs are still not in the repo (Quaternius/Kenney sites are blocked from the cloud; only KayKit adventurers + Kenney starter kits are on GitHub). Start with what needs no packs: snow shader, carve trails, lighting/sky, particles.

## 2026-11-12: Carve steering (D-014), always downhill + faster (D-015)
**Phase:** 1 (awaiting go/no-go) · **Commits:** `580643c` + this docs/build commit · **Build:** `SnowRush-v0.3.0-phase1-debug.apk` (versionCode 4, sent in chat)
**Feedback (Keval, on v0.2.1):** "the steering is still not satisfying, not matching with how real skiing works." He shared a YouTube reference (`youtu.be/sPD1V024ziM`), but YouTube is not reachable from the cloud session, so I asked him for the file or the game name. Discussed options; he chose heading-based carving: "okay lets do that". Also: "make the way downhill only … long way for flat surface, I want to remove that, it should be like constant downhill", "increase initial speed and move the upper limit far more".
**What:**
- **Rider (`rider.gd`):** new `heading` (board/travel direction vs the fall line, max ±62°) and `steer_step()`. Drag = target heading; the board chases it (`TURN_K` 6.5, max `TURN_RATE` 2.4 rad/s, 25% in the air). Release → back to the fall line. Travel: `du = v·sin(h)`, `da = v·cos(h)` (Game splits it). At the run edge the bank turns the board back in. Lean = `atan(v·ω/g)·0.45`, clamped ±18° (from the turn, not the sideways speed). Visual yaw = true heading. Spray scales with carve intensity.
- **Speed (`game.gd`):** speed is now a state. Target = curve `26 + 8(1−e^{−t/10}) + 0.07t`, capped at 50 m/s (≈ 4 min), × slope/tuck/landing mods × `(1 − 0.45·(1−cos h))`. It approaches the target at +6 m/s² and bleeds at −10 m/s². So cutting across the slope costs speed, and pointing down earns it back.
- **Camera:** swings 40% behind the heading (position + look point); roll from yaw rate; the FOV ramp now spans 26–50 m/s.
- **Run width:** `HALF_W` 12 → 18, `EDGE` 13.5 → 19.5; scatter count × `HALF_W/12` keeps obstacle density per m².
- **Downhill only:** "flat" (12°) removed from the section weights (forced `--section=flat` now 18°); power-ups moved to cruise (50%). Min slope ~18°.
- **Bot:** aims the board at the safe-line point `0.55·v` ahead; `--weave` makes it carve S-turns (screenshots).

**Why:** D-014, D-015 (see DECISIONS).
**Result:**
- Autotest 10 seeds: **ghost_fail 0**, no script errors, no bad_landing. Deaths (m): 6463, 7654, 9496, 17133, 17590; 5 alive at the 240 s cap (44–45 km, 50 m/s).
- `--weave` screenshots: body turned to the travel direction, lean into the turn, camera swung behind the board, 95–103 km/h at the start.

**Watch on device:** turn rate (2.4 rad/s ≈ 12 m radius at 30 m/s: maybe too tight or too loose); speed bleed when carving (`SCRUB`, the 0.45 factor); finger travel for full lock (sensitivity setting); readability at 180 km/h (obstacle reaction time; may need lower density at top speed).
**Next:** Keval tests v0.3.0 → tune turn rate / bleed / sensitivity from his notes → go/no-go.

## 2026-11-12: Phase 1 feedback round 1: bumps, steering feel, no-obstacle crashes, pass-through props
**Phase:** 1 (awaiting go/no-go) · **Commits:** `35e4e9d`, `8ed0ae1`, `25efb0e` + this docs/build commit · **Build:** `SnowRush-v0.2.1-phase1-debug.apk` (versionCode 3, sent in chat)
**Feedback (Keval, on v0.2.0-phase1):** "the surface has too many bumps, not feeling good." "Touch input works but the way it reacts feels a little off." "Sometimes it crashes without obstacles, maybe because of bumps." On steering: "the player tilts, which is not the correct way to steer on snow"; "when the player is on the far sides the camera stays in the center, feels off." Also: "some rocks are hiding under snow, impossible to spot, and trees and some rocks are transparent, the player goes through. Keep this in the plan so we don't miss it."
**What / why / how:**
- **Bumps (measured):** new `scenes/dev/bump_probe.tscn` rides feature-free terrain at 22/30/36 m/s. Before: **26 hops/km at 30 m/s, 52/km at 36 m/s** (0.25 s each), RMS vertical accel 74–140 m/s². The 8.5 m roller wave and ~12 m-wavelength noise exceeded gravity + stick at speed. Fix: rollers 48 m + 27 m swells; noise 0.18 → 0.04 on the run (rough only near the banks). After: **~0 hops/km**, RMS 7–17 m/s².
- **No-obstacle crashes (root cause):** in the air, flick-up always started a backflip, even 0.1 s before touchdown. Landing with > 35% of the flip left = `bad_landing`. Bump hops + accidental up-flicks while steering = random crashes. Fix: flips need ≥ 0.34 s to touchdown (worst case "sketchy"), otherwise the flick is ignored.
- **Accidental gestures:** a vertical flick now needs 70 px (was 55) and a 1.8:1 ratio (was 1.4). Sideways (spin) flicks only count within 0.3 s of touch-down, so steering corrections never trigger a 360.
- **Rider tilt:** max roll ~30° → ~10°; the board/body yaws toward the direction of travel instead (1.4× → 1.7×). The proper sideways stance and poses stay in Phase 2 (D-011).
- **Camera:** lateral follow 0.75 → 1.0. With the narrow portrait view (±19° horizontal), at u = 12 the rider was ~21° off-axis, i.e. at or past the screen edge.
- **Pass-through trees:** pine hitbox 0.65 → 1.15 m (canopy ~1.8–2.6 m). Still clear of the safe line (SAFE_CLEAR 2.6 m).
- **Pass-through decor:** non-colliding scatter (pines from u = 13.8, rocks from **12.5**, poles at 12.6) overlapped the rider clamp (13.5). Now everything starts at `EDGE + radius`.
- **Buried rocks:** rocks/boulders are flat-bottomed and centred on the ground point, so the uphill side buried them. Now they sit on the highest ground under the footprint, are taller (y 0.9 → 1.25) and have hit height 0.85 → 1.05.

**Result:** 10-seed autotest: ghost_fail 0 on all, no script errors, **0 bad_landing deaths** (2 before). 5 bots alive at the 240 s cap (37+ km), shortest run 3.9 km (pine). Screenshots (rocks, forest) sent: smoother snow, rider centred, subtle lean, rocks standing proud.
**Still open / planned (added to ROADMAP):** rock readability at distance (small dark shapes; real rock models with snow caps in Phase 2); Keval to re-test whether steering still feels off. If it does, next candidates: the moving finger anchor (finger center shifts after an overshoot), and a "slides sideways rather than carves" feel (max lateral 8.5 m/s ≈ 16° across the slope). Both need discussion before changing.
**Next:** Keval tests v0.2.1 → go/no-go.

## 2026-11-12: Phase 1: downhill look, camera, cliff edge, 10-seed autotest, first Phase 1 APK
**Phase:** 1 (awaiting Keval's go/no-go) · **Commits:** `f466684`, `eb16e86`, `574159a` + this docs/build commit · **Build:** `SnowRush-v0.2.0-phase1-debug.apk` (versionCode 2, sent in chat; installs over v0.1)
**What:**
- **Camera framing** (`camera_rig.gd`): back 6.0 → 7.6 m, height +2.3 → +3.7 m. Rider now sits at ~68–70% screen height; horizon at ~15–20%; pitch down the fall line ~23°.
- **Downhill read** (`Meshes.mountains()` → camera-relative backdrop): a hazy forested valley floor 150 m *below* the camera (250–880 m out) with two broad mountain ranges rising out of it to about eye level. Replaces the 650 m ring of tall spikes whose bases hid behind the slope edge.
- Sky "ground" colour = valley haze (anything below the horizon is never snow-white); fog colour bluer `(0.72, 0.80, 0.93)`.
- Terrain shader: faint streaks along the fall line (UV = lateral m / along-path m) as a perspective cue for slope direction and pitch.
- **Cliff edge** (`Meshes.cliff_band`): jagged lip where ~45% of columns break through as rock, standing 0.35–0.8 m proud; rock crags (`_crag`) rise above the edge on both sides, **outside** the rideable width (centres ≥ `EDGE + 3.2` m). Visual only, no collision change.
- Version bumped to `0.2.0-phase1` / code 2.

**Why:** DEVLOG NEXT items 1–5. Keval: "doesn't feel like downhill" (D-004). Diagnosis from the baseline stills: the far terrain faded into a whitish fog, and the sky's below-horizon colour was the same white, so the snow seemed to run on to the horizon. The mountain bases sat behind the slope edge, so the peaks looked like they rose from snow at the rider's own level. Nothing in view was clearly *below* you. The cliff from the chase cam was a flat blue stripe (the rock face points downhill, away from the camera).

**How:**
- Geometry reasoning: the slope's far edge sits ~19–20° below horizontal. The valley floor and mountain bases only show if they're at a *smaller* depression angle (otherwise the near slope covers them). Hence valley Y −150 at 700–880 m (≈10–12°) and peaks at about eye level, so they fit in the band between the horizon and the slope edge.
- Portrait FOV is narrow (±5 m of slope at 13 m distance), so the side crags only show on the approach, 30–60 m out. Checked with `--section=cruise,cliff` shots at t = 12–16.5 s.
- **Toolchain gotcha:** `dl.google.com` is now **blocked** in cloud sessions, so TECH.md §4's Android SDK step fails. Workaround (now in TECH.md §4): build `apksigner` from the AOSP apksig source mirror on GitHub (`LineageOS/android_tools_apksig`) with the local JDK 21 (stub out the one conscrypt line) and install it as `sdk/build-tools/34.0.0/apksigner`, plus a stub `sdk/platform-tools/adb`. Godot's non-gradle export only needs those; the APK verifies with v1+v2+v3 signatures.
- The `gh` API isn't linked in this session (code search fails), but plain `git clone` of public repos works.

**Result:**
- Screenshots (sent in chat): before/after on seed 12, forest/valley, cliff approach + edge, crevasse, frozen river, lips. Rider ~70% height ✔. The downhill read is clearly better in stills, but final judgement needs the phone at speed.
- Cliff/crevasse/river visuals checked with `--section` shots: cliff OK after the fix; crevasse = dark hole with jagged walls (prototype-grade, OK); river = cracked-ice band + jump (OK).
- **Autotest, 10 seeds** (`--autotest --quit_on_death --seed=1..10`, 240 s cap): all 10 died eventually, **ghost_fail = 0 on all**, no script errors. Distances (m): 6674, 9700, 10683, 12610, 17715, 18135, 25087, 25949, 27944, 31044 → **median ≈ 17.9 km** (target ≥ 1.5 km). Deaths: pine ×6, bad_landing ×2, log, boulder, all at 6+ km and top speed.
- Only log noise: the known headless `Parameter "m" is null` and exit leaks; one `Tweener` "target freed" warning.
- Pool high-water mark rises slowly with difficulty (seed 4: 146 at 2 min → 236 at 14 min, levelling off). Peak per-type demand, not a leak.

**Known gaps (not done, left unticked in ROADMAP):**
- Feature visuals (cliff bands, lip rocks, river planes) are still `new` + `queue_free` per feature (a few per section), so "no queue_free in play" isn't strictly true yet.
- On-device FPS not measured (needs Keval's phone; FPS + draw calls in Settings → FPS meter).
- From the last entry: `tuck` HUD feedback polish, revive edge-case check.

**Next:** Keval tests the APK on the Reno 16c → go/no-go on Phase 1 acceptance (downhill + fast from the start, one-handed carving, cliffs/lips feel natural, ≥ 55 FPS). On go: merge `phase-1-wip` → `main`. On no-go: fix per feedback. Nothing is merged until he approves.

## 2026-11-12: Phase 1 WIP: free steer + real downhill (branch `phase-1-wip`, NOT merged)
**Phase:** 1 (in progress) · **Commits:** see branch `phase-1-wip` · **Build:** none yet (no APK sent)
**What (done, runs headless + renders):**
- Restructured into `scripts/core|world|player|fx|ui|dev`. Old `level.gd`, `terrain.gd` and lane logic removed.
- `world/track.gd`: path space (u lateral, a along path). A meandering path (heading = sum of sines, radius > 250 m) and slope profile tables (per metre, 64-bit), with cliffs as steps in the drop table. Local terrain: banks, rollers, lips (kickers), crevasses, rivers. Floating origin via `to_render()` / `rebase()`.
- `world/terrain_builder.gd`: chunk meshes from direct arrays with analytic normals, plus decor MultiMesh scatter (pines, rocks, poles).
- `world/generator.gd`: sections (intro, cruise, forest, lips, cliff, rocks, logs, steep, flat, crevasse, river) on a safe-line spline. Obstacles are scattered away from the safe line and feature zones. A **ghost rider** using the real physics places coins (arcs match real jumps) and counts `ghost_failures` (fairness check).
- `world/world.gd`: streaming, pooling (`pool.gd`, no `queue_free` in play), hit tests, near-miss, feature visuals (cliff rock bands, lip rocks, river water).
- `player/rider.gd`: free carve (steer -1..1), natural take-off when the ground falls away (`surface_step`, shared with the ghost), ollie, backflip/360 in the air, slam, landing grades (perfect / good / sketchy / crash).
- `player/touch_input.gd`: drag-to-carve with a moving anchor + flicks (up = jump/flip, down = tuck/slam, left/right = spin). Keys: A/D, W/Space, S, Q/E.
- `fx/camera_rig.gd`: chase cam looking down the slope, FOV by speed, carve lean, menu orbit.
- `core/game.gd`: speed 20 → 36 m/s curve (+ slope bonus, tuck, landing speed mods), revive past openings, autotest status prints.
- UI: settings screen (steering sensitivity, graphics low/high, sound, FPS meter), landing stamps, km/h label, new tutorial text. `save.gd` gained `settings` (save version 2).
- Shaders: curved-world code removed. Terrain gets snow patch variation + glitter.
- Dev: `--section=lips,cliff` forces sections, `--autotest` bot follows the safe line, `--shots`.

**Results so far:** headless autotest seed 12: 200 s / 6.2 km, 0 ghost failures, 18 tricks, pool ~170 nodes (stable). Screenshots: lips and air work, shadows OK.

**Open issues / NEXT (pick up here):**
1. **"Downhill" read is still weak in stills.** Last tweaks (uncommitted → now in this commit): slope base 19° (steep 26°), mountain ring lowered (-260) with taller peaks, camera look point `rider_y - 5.2` 18 m ahead. Re-screenshot (`--section=cruise,cliff`) and judge. Ideas if still flat: a distant hazy valley-floor plane far below, bluer fog/haze, stronger cliff reveal.
2. The rider still sits mid-screen. Tune `camera_rig.gd` (back 6.0, height +2.3, look offset) so the rider is at ~70% screen height.
3. Verify cliff visuals (rock band) + crevasse + river visuals with `--section=cliff`, `crevasse`, `river` screenshots.
4. Run the 10-seed autotest (`--autotest --quit_on_death --seed=N`); the bot should rarely die and `ghost_fail` must be 0.
5. Then build the APK, send it to Keval, update ROADMAP checkboxes, merge `phase-1-wip` → `main`.
6. Not done yet from the Phase 1 list: perf validation on device, `tuck` HUD feedback polish, a revive edge-case check.

## 2026-11-12: Dev log started
**Phase:** 0 · **Commits:** (this commit) · **Build:** —
**What:** Added `docs/DEVLOG.md` and a rule in `CLAUDE.md` to log every task/session here.
**Why:** Keval wants one place to look back at what was done, how and why.
**Next:** Phase 1 on Keval's go.

## 2026-11-12: Repo set up + design docs
**Phase:** 0 · **Commits:** `6a25503`, `513695b`, `f5c9e16` · **Build:** — (CI builds v0.1 on push)
**What:**
- Pushed the v0.1 prototype to `kevaldhol24/snow-rush` (`main`).
- Wrote `CLAUDE.md`, `docs/GDD.md`, `ART_DIRECTION.md`, `ASSETS.md`, `TECH.md`, `ROADMAP.md`, `DECISIONS.md`.

**Why:** Keval wants a production-quality game built in phases, with docs detailed enough that a fresh session can continue without context.
**How:**
- Plan agreed in chat: free steer (D-003), real downhill slope (D-004), natural cliffs/lips (D-005), faster start (D-006), snowboard (D-008), endless + missions (D-009), visual overhaul as a release blocker (D-010/011).
- Researched free assets. Cloud sessions can only download from GitHub/npm/PyPI, so Keval downloads the other packs and commits them to `assets/third_party/` (D-012, proposed).
- Git tag push is rejected by the session proxy, so the prototype is referenced by commit `6a25503` instead of a tag.

**Result / feedback:** Docs approved in principle ("i like all you suggested"). Keval stressed the visuals must be much better than v0.1.
**Next:** Keval: download the asset packs (`ASSETS.md`). Claude: Phase 1 (core feel).

## 2026-11-12: v0.1 prototype built + playtested
**Phase:** 0 · **Commits:** `6a25503` · **Build:** `SnowRush-v0.1-debug.apk` (sent in chat)
**What:**
- Godot 4.3 lane-based (3-lane) snowboard runner.
- Procedural terrain/trees/rocks/ramps/rivers, curved-world shader, coins, magnet/boost/2×.
- Tricks: backflip on swipe up in the air, 360 on swipe left/right in the air.
- Shop: 5 boards + 3 upgrades. Save, menu/HUD/pause/game over UI, CI APK workflow.

**Why:** Keval asked for a Subway Surfers-like skiing prototype in Godot with free models, to test the fun quickly.
**How:**
- Rider: KayKit `Rogue_Hooded` (CC0, from GitHub). SFX/font: Kenney Starter Kit.
- Everything else is procedural, because Quaternius/Kenney/itch downloads are blocked in the cloud.
- Tested with a headless autopilot (`--autotest`) and xvfb screenshots. APK exported locally with the Android SDK + debug keystore (`ci/debug.keystore`).
- Gotcha: GDScript `:=` with Variant values fails to parse.

**Result / feedback (Keval):**
- Likes jumps, flips and 360 spins.
- The start is too slow.
- It doesn't feel downhill.
- Ramps look artificial; he wants natural cliffs.
- Asked about free steer vs lanes, which led to the D-003 switch.
- Not impressed by the looks.

**Next:** Design discussion → docs (entry above).
