# CLAUDE.md: start here

**Toot Run** is a mobile (Android, portrait) endless river runner in **Godot 4.3** (GL Compatibility renderer), by KDIT Labs (Keval Dhol). An animal on a donut raft rides jungle rapids, jumps, dives, flips and toot-boosts away from a crocodile.

This repo started as **Snow Rush**, a snowboarding runner. That game's code is on branch `snow-rush-archive` and its docs in `docs/archive/snow-rush/`; ignore them unless asked. Work on a branch off `main`.

## Read before doing anything
1. `docs/ROADMAP.md`: current status and what's next. Update it as you work.
2. Top entries of `docs/DEVLOG.md` (newest first): what past sessions did and Keval's feedback.
3. `docs/DECISIONS.md`: what's decided and why. Don't silently reverse a decision; add a new entry.
4. As needed: `docs/GDD.md` (design), `docs/ART.md` (look, perf budget), `docs/TECH.md` (code map, build, tests), `docs/ASSETS.md` (licences).

## How we work with Keval
- Keval playtests on his phone (Oppo Reno) and gives feedback. Claude does design, code, art pipeline and testing.
- He's terse and wants direct, honest answers with no hype. Push back with reasons when needed.
- Discuss before big changes. Each milestone ends with an APK on his phone.

## Ground rules
- **Log every session in `docs/DEVLOG.md`** (newest on top, template there), in the same commit as the work. Include Keval's feedback.
- Keep the game runnable after every commit. Small, descriptive commits. Work on a branch and open a PR.
- **Synty licence:** the jungle pack (`assets/jungle/`) is gitignored and must never be committed: this repo is public. Never feed Synty files to Meshy or any generative AI. The pack lives in the private repo `kevaldhol24/Game-assets`; `tools/prepare_jungle.py` turns it into `assets/jungle/`.
- Every third-party asset goes in the `docs/ASSETS.md` register with its licence.
- Verify before handing over: the headless bot run (no script errors) and, for visual changes, xvfb screenshots (`docs/TECH.md`). The bot run is deterministic per seed: for a pure refactor, its output must not change.
- Performance budget (`docs/ART.md`): about 60 fps on Low on Keval's phone. Every addition must fit.
- Cloud sessions can only download from GitHub, npm and PyPI. Ask Keval to upload anything else.
- Don't commit secrets. `ci/debug.keystore` is a public test key only.
