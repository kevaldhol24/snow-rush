# Toot Run: roadmap

Work top to bottom. Tick boxes as you go and keep **Current status** up to date. Each milestone ends with an APK on Keval's phone.

## Current status (9 Dec 2026)
- Playable prototype (last hand build 0.5.2, code 12). Jungle look approved, about 60 fps on Low on Keval's Oppo Reno. Controls and a first obstacle set done.
- **In progress: P0 (foundation).** Docs rewritten for Toot Run, `game.gd` split up, jungle builds automated in CI (needs the `ASSETS_TOKEN` secret).
- **P1 in progress:** food power-ups and waterfall checkpoints done (0.7.0). Missions and player level done (0.11.0). Next: scoring and the tutorial.
- **Visual polish first (Keval, 9 Dec):** the Meshy pig and donut were rejected; new hero = capybara on a bamboo raft (D-021, 0.8.0), with riding motion. Next: more riders and rafts for the shop (monkey/log canoe, frog/lily pad), obstacles done in 0.9.0 (D-022, phone test pending), then scenery (bends, varied banks, river clutter, a stronger waterfall).

## P0: Foundation
- [x] Docs for Toot Run; snowboard docs archived (`docs/archive/snow-rush/`)
- [x] `game.gd` split: `GameAudio`, `WorldLook`, `RunFx`, `CrocChase`, `PerfMonitor`, `DevFlags`
- [x] `tools/prepare_jungle.py` replaces the manual pack steps
- [x] CI builds the jungle APK from the private asset repo, with a bot smoke test
- [ ] Add the `ASSETS_TOKEN` secret (Keval) and check the first CI jungle APK on the phone
- [x] Repo renamed to `toot-run`, Toot Run on `main`, snowboard game on `snow-rush-archive`

## P1: Core loop (the fun test)
- [x] Food power-ups: chili (fire dash), cabbage (shield), soda (double jump), beans (gas); low-poly code-made models
- [x] Waterfalls as **checkpoints** with a reward chest (20 coins, +10 each next one)
- [ ] Keval's playtest of 0.7.0: power-up frequency and durations, chest payout
- [x] Missions, 3 at a time, and a player level (0.11.0, D-025)
- [ ] Near-miss and combo scoring; perfect-flip streaks
- [ ] First-run tutorial in the first 20 s (jump, lane, dive, toot)
- [x] Difficulty pass: top speed, obstacle density, the croc rule (0.12.0, D-026; tune on the phone)

## P2: Feel and juice
- [x] Hero: capybara on a bamboo raft, riding motion (0.8.0, D-021)
- [ ] Rider and raft roster in the new style: monkey + log canoe, frog + lily pad, more later
- [x] The toot: a beans power-up, the toot rocket (D-024, 0.10.0); no button or meter
- [x] Obstacles: jump = low and wide, swerve = tall, dive = overhead; fitted to the lane, hits match the model; gates, columns, long walls, wreck, fallen tree; smaller coins (0.9.0, D-022), phone test pending
- [x] Scenery variety: five distinct zones (0.13.0–0.14.0, D-027)
- [x] River bends and a bigger waterfall (0.15.0, D-029)
- [ ] Scenery: reeds/lilypads
- [ ] SFX for every action (lane swish, dive gurgle, flip whoosh, coin pitch-up, croc snap); music that rises with speed
- [ ] Haptics, hit-stop on bumps, boost and dive particles, croc tension cues (red edges + snapping croc done in 0.12.0)
- [ ] UI pass: a theme, animated menus, a game-over screen built for "one more run"

## P3: The hero
- [ ] A proper pig (hand-made low-poly; the Synty packs we own have no farm animals). Never use Synty files with generative AI
- [ ] 2–3 more animals in the same style; reactions (cheer on perfect flips, panic near the croc)

## P4: Closed test (go / no-go)
- [ ] Play Console internal testing, AAB, a private release keystore
- [ ] Analytics + crash reporting: session length, runs per session, day-1 return, where players die
- [ ] 10–20 testers, at least one low-end phone. **Go** if they replay on their own

## P5: Launch (after a go)
- [ ] Monetisation: rewarded ads (revive, double coins, free chest), a "remove ads" purchase, coin and cosmetic packs; no forced interstitials early. Later a season pass
- [ ] Device tiers for low-end phones
- [ ] Store: target API level, privacy policy, data safety, age rating, listing, icon, screenshots, trailer
- [ ] Daily reward, Play Games leaderboard, cloud save
- [ ] Final name and Fart Rafting tie-in; confirm rights to the animal models
- [ ] Localisation, accessibility settings
- [ ] Remove dev-only bits from release builds (forced FPS line, DEV settings)

## Parked ideas (Keval said yes earlier)
A charged toot jump, a duckling train, bouncy hippos, weather and seasons through palette swaps.
