# Toot Run

An endless river runner for Android, made in **Godot 4.3** by KDIT Labs. An animal from Fart Rafting rides a donut raft down jungle rapids: it jumps, dives, flips, toot-boosts, and tries to stay ahead of a crocodile.

> **Status:** playable prototype, version in [`VERSION`](VERSION). The jungle look, controls and a first obstacle set are done; the progression loop, power-ups, sound and juice are next. See [docs/ROADMAP.md](docs/ROADMAP.md).

## Play
- **Latest APK:** [the `toot-run-latest` release](https://github.com/kevaldhol24/toot-run/releases/tag/toot-run-latest) (a debug build from the newest commit on `main`).
- **Browser:** https://kevaldhol24.github.io/toot-run/

| Input | On the water | In the air |
|---|---|---|
| Swipe left / right | Change lane | Change lane |
| Tap or swipe up | Jump | — |
| Hold | — | Flip (let go upright to land it) |
| Swipe down | Dive under the water | Slam down |
| TOOT! button | Boost (costs gas) | Boost |

Keyboard: arrows / A D lanes, Space / ↑ / W jump (hold to flip), S dive, Shift / B boost, P pause.

## Docs
| Doc | What |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Start here (for people and AI sessions) |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Where the game is, what's next, the path to launch |
| [docs/GDD.md](docs/GDD.md) | Game design: controls, obstacles, features, meta |
| [docs/ART.md](docs/ART.md) | The jungle look and the performance budget |
| [docs/TECH.md](docs/TECH.md) | Code map, building, CI, testing, dev flags |
| [docs/ASSETS.md](docs/ASSETS.md) | Asset sources and licences (register) |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Decision log |
| [docs/DEVLOG.md](docs/DEVLOG.md) | Per-session log: what, how, why |
| [docs/archive/snow-rush/](docs/archive/snow-rush/) | The snowboard game this project started as (code on branch `snow-rush-archive`) |

## Build
CI (`.github/workflows/android.yml`) builds a debug APK on every push and pull request, after a headless bot run. The Synty jungle pack is licensed and lives in a private repo; CI fetches it with the `ASSETS_TOKEN` secret. Without the pack the game falls back to its classic code-made biomes. Local builds: [docs/TECH.md](docs/TECH.md).

The debug keystore in `ci/` is a public test key. Play Store builds need a private release keystore.
