# Toot Run: game design

## Pitch
An endless river runner with a silly, recognisable hook. An animal from Fart Rafting rides a donut raft down jungle rapids. Beans set off a toot rocket. A crocodile chases you; every bump brings it closer.

Target: Android first (portrait, one finger), web portals later. Short sessions, "one more run".

## Controls (one finger)
| Input | On the water | In the air |
|---|---|---|
| Swipe left / right | Change lane (3 lanes, 2.8 m apart) | Change lane |
| Tap or swipe up | **Jump** (free) | — |
| Hold | — | **Flip** (free; let go upright to land it) |
| Swipe down | **Dive** under the water for 0.85 s (clears bridges and fallen trees) | Slam down |

Keyboard: arrows / A D lanes, Space / ↑ / W jump (hold to flip), S dive, Shift / B boost, P pause. A touch inside the boost button only boosts.

**Toot rocket (D-024):** no button and no gas meter. Eating **beans** fires a toot rocket: 4 s (+0.5 s per "Toot Rocket" upgrade level) flying 8.5 m up, over everything including tunnels, at 1.5× speed, with a line of sky coins; the croc drops back two steps. Then you fall back to the water with 0.8 s of grace.

## The run
- Speed starts at 15 m/s and eases towards 38 m/s (time constant 100 s: ~31 at 2 min, ~35 at 3); never above 42 even with power-ups (D-026). Obstacle rows spread with the speed so every forced lane switch stays possible; breathers between sections shrink from 1 km to 5 km, and past 3.5 km only the hardest sections come.
- **Landing grades:** perfect (upright: score ×combo, short slow-mo), sloppy, belly flop (counts as a bump), big air.
- **Bumps:** clipping an obstacle while changing lanes bounces you back and the croc closes in one step. A head-on hit ends the run. The croc bites after one bump more than the Helmet upgrade allows. Twelve seconds without a bump, or a toot rocket, and it drops back a step. When one more bump means the bite, the screen edges pulse red and the croc's head shows snapping behind the raft.
- **Waterfalls** every few hundred metres: the river drops 7 m and the zone changes (Jungle River → Lost Ruins at sunset → Pirate Cove → Canyon Gorge → Volcano Valley, then round again; D-027).

## Obstacles (jungle)
- **Jump:** fat bark log; barrel clusters; low rocks.
- **Change lane:** tall rock pillars (must look unjumpable); barrels drifting across the lanes (they float upright, bob, and arrive in their row's lane at the raft).
- **Dive under:** a rope bridge or a giant fallen tree (50/50), each resting on a rock pillar on both banks.
- Ramps: bark planks with driftwood rails.
- Patterns: `River.SECTIONS`. Sections marked `"jungle": true` only appear with the pack, twice as often.

## Features (the game reacts, not obstacles)
- **Turtle:** the pack's animated turtle; a bounce like a ramp.
- **Whirlpool:** slows to ×0.72 and spins you.
- **Rapids:** bumpy hops.

## Pickups and power-ups
Coins, toot beans (toot rocket), magnet. **Food power-ups** (`PowerUps`) turn up in the gap after about one section in three, from 250 m:
| Food | Effect | Time |
|---|---|---|
| Chili | **Fire dash**: speed ×1.45, smash through anything you hit (+50 each), ride through bridges, the croc drops back | 4 s |
| Cabbage | **Toot shield**: a green bubble that takes one hit (head-on or a bump) | 20 s or one hit |
| Soda | **Fizzy double jump**: one more jump in the air, every airtime | 10 s |
| Beans | **Toot rocket**: fly high over everything, sky coins | 4 s |

The HUD shows a bar for each active one.

## Waterfall checkpoints
Each waterfall is a **checkpoint** ("CHECKPOINT n!"). A chest waits in every lane after the landing; taking one gives 20 coins, +10 more at each next checkpoint (20, 30, 40…). The game-over screen shows checkpoints reached. Upgrades make the next stretch easier rather than gating it (D-020).

## Meta (prototype level)
- Coins → **Shop**: 10 animals and 5 raft icings, all cosmetic.
- 4 upgrades ×5 levels: Toot Rocket (longer rocket), Toot Power (jump height), Bean Magnet, Helmet (bumps allowed).
- One revive per run for 200 coins.

## Planned (see ROADMAP)
Near-miss and combo scoring, a first-run tutorial. Earlier yeses from Keval: a charged toot jump, a duckling train, bouncy hippos, weather and seasons through palette swaps.

## Open questions
- The name ("Toot Run" is a placeholder) and the brand tie-in with Fart Rafting.
- The pig: hand-made low-poly, or another source (the Synty packs we own have no farm animals).
- Difficulty: tune the D-026 numbers on the phone.

## Missions and player level (D-025, `scripts/core/missions.gd`)
Three missions at a time, shown on the menu and after each run. Kinds: coins in one run, distance in one run, waterfalls in one run, a flip combo, perfect flips, tunnels ridden through, toot rockets, bridges/fallen trees gone under, power-ups eaten, coins in total, runs played. Goals grow with the level. A finished mission gives 100 XP and 50 coins and is swapped at the next run. XP also comes from distance (1 per 25 m). Level n needs 200 + 100(n−1) XP; each level pays 100 × n coins and adds +0.1 to the score multiplier (max ×3).

