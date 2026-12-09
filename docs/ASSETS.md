# Toot Run: assets and licences

## Rules
- Only CC0 / public domain, our own work, or licences that allow commercial use in games. Record **every** third-party asset in the register below (source, licence, author, use). It's needed for the store listing and the credits screen.
- **Synty packs** (`assets/jungle/`) are licensed: never commit them here (this repo is public), never feed them to Meshy or any generative AI. They live in the private repo `kevaldhol24/Game-assets`; `tools/prepare_jungle.py` builds `assets/jungle/` from it (see `docs/TECH.md`).
- Cloud sessions can download from GitHub, npm and PyPI only. Keval uploads anything else.
- Prefer glTF/GLB; FBX is fine (Godot 4.3 imports it with ufbx).

## What we own in `Game-assets` (private)
- **POLYGON Tropical Jungle** (190 FBX): trees, palms, banana, ferns, vines, rocks, cliffs, ruins, rope bridge, docks, driftwood, waterfall mesh, raft and oar, outrigger canoe, shipwreck, tiki torches, whale skeleton, coconuts, starfish, coral, giant clam, message bottle, pirate flag, an animated turtle, sun shaft and leaf FX meshes.
- **POLYGON Generic** (~470 models): building kit, cliffs, hills, river ground pieces, lilypads, logs, mushrooms; props incl. coins, coin piles, chests, barrels, crates, sacks, potions, food (bread, meat, vegetables); generic humans.
- **Not in either pack:** a pig or any farm animal.

The snowboard game's asset shortlist is in `docs/archive/snow-rush/ASSETS_SHORTLIST.md`.

## Asset register
| Asset | Source | Licence | Author | Used for |
|---|---|---|---|---|
| coin/jump/land/fall/break .ogg | github.com/KenneyNL/Starter-Kit-3D-Platformer | CC0 (Kenney) | Kenney | SFX |
| Lilita One font | via Kenney Starter Kit 3D Platformer | SIL OFL 1.1 | Juan Montoreano | UI font |
| wind/whoosh/splash/powerup .wav | generated (Python) | own | KDIT Labs | SFX |
| Coins, ramps, classic water and banks | procedural code | own | KDIT Labs | Toot Run |
| 10 animals `assets/animals/*.glb` (Toot Run) | exported from Fart Rafting (kevaldhol24/TootRapids `src/world/Animals.ts`) | own | KDIT Labs | Toot Run riders |
| Pig rider `assets/animals/pig.glb` (+ extracted `pig_0.jpg`) | made by KDIT Labs in Meshy (image → 3D from a Meshy-generated concept, 9 Dec 2026), fitted with `tools/fit_glb.py` | own; Meshy paid plan: the creator owns the output, commercial use allowed | KDIT Labs | Toot Run default rider (replaces the Fart Rafting pig) |
| toot-1..9, pop, splash, boost, boing, smash, fall, stall .mp3 (Toot Run) | freesound.org via TootRapids `public/CREDITS.txt` (kuchtaa, KataVlogsYT, Breviceps, Under7dude, ycbcr, oldedgar, Cheeseman2354, FlashTrauma, Laumark, swordofkings128, qubodup, reelworldstudio, egomassive, v0idation, LittleRainySeasons) | CC0 | see TootRapids CREDITS.txt | Toot Run SFX |
| bump, pickup, click .mp3 (Toot Run) | Kenney via TootRapids | CC0 | Kenney | Toot Run SFX |
| music-menu, music-rumble-1 .mp3 (Toot Run) | original music made for Fart Rafting | own | KDIT Labs | Toot Run music |
| Ultimate Stylized Nature (classic fallback scenery): 63 FBX models `assets/nature/models/`, textures downscaled to 1024 px (normal maps dropped) `assets/nature/textures/` | Quaternius (quaternius.com), via the Godot port github.com/walterpalladino/godot-quaternius-ultimate-stylized-nature | CC0 (models/textures); the port's repo is MIT, notice kept in `assets/nature/LICENSE-godot-port.txt` | Quaternius (credit appreciated) | Toot Run banks, canyon walls, palms, in-river rocks |
| Synty **POLYGON Tropical Jungle** (Nature Biomes) + POLYGON Generic source files (Toot Run scenery, obstacles): FBX + textures in `assets/jungle/` (**gitignored, never committed**) | syntystore.com, order SS-451058 (Keval, Dec 2026) | Synty one-time licence: perpetual, any engine, unlimited projects, 5 seats; no redistribution of source files; **no use with generative AI** (never feed to Meshy etc.) | not required | Toot Run banks, landmarks, river obstacles |
