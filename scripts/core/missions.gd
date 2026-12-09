class_name Missions
extends RefCounted
## Missions and the player level (D-025). Three missions at a time; each done one gives XP and a few coins and is
## swapped for a new one at the start of the next run. XP also comes from distance. Each level adds +0.1 to the
## score multiplier (shown on the menu) and pays coins. State lives in Save (xp, level, missions, m_seq).
##
## Game reports what happens with `event(kind, amount)` (totals) and `best(kind, value)` (best within this run).
## Kinds: coins, dist, flips, tunnels, rockets, falls, dives, food, runs, combo.

const MISSION_XP := 100
const MISSION_COINS := 50
const DIST_XP := 1.0 / 25.0 # per metre

## kind: [text, per-run?, goal(level)]
const TYPES := {
	"coins_run": ["Collect %d coins in one run", true],
	"dist_run": ["Ride %d m in one run", true],
	"falls_run": ["Pass %d waterfalls in one run", true],
	"combo_run": ["Land a x%d flip combo", true],
	"flips": ["Land %d perfect flips", false],
	"tunnels": ["Ride through %d tunnels", false],
	"rockets": ["Fly %d toot rockets", false],
	"dives": ["Go under %d bridges or fallen trees", false],
	"food": ["Eat %d power-ups", false],
	"coins": ["Collect %d coins", false],
	"runs": ["Play %d runs", false],
}

## What each game event counts towards.
const FEEDS := {"coins": ["coins_run", "coins"], "dist": ["dist_run"], "falls": ["falls_run"], "combo": ["combo_run"],
	"flips": ["flips"], "tunnels": ["tunnels"], "rockets": ["rockets"], "dives": ["dives"], "food": ["food"],
	"runs": ["runs"]}

static func goal_for(type: String, lv: int) -> int:
	match type:
		"coins_run": return mini(50 + 25 * lv, 600)
		"dist_run": return mini(600 + 250 * lv, 6000)
		"falls_run": return mini(1 + lv / 3, 6)
		"combo_run": return mini(2 + lv / 3, 8)
		"flips": return 3 + 2 * lv
		"tunnels": return 2 + lv
		"rockets": return 1 + lv / 2
		"dives": return 3 + lv
		"food": return 2 + lv
		"coins": return 200 + 150 * lv
		"runs": return 3 + lv / 2
	return 1

static func text(m: Dictionary) -> String:
	var t: String = TYPES[m.type][0] % m.goal
	if m.goal == 1:
		for k in [["waterfalls", "waterfall"], ["runs", "run"], ["tunnels", "tunnel"], ["rockets", "rocket"],
				["power-ups", "power-up"], ["flips", "flip"], ["bridges or fallen trees", "bridge or fallen tree"]]:
			t = t.replace(k[0], k[1])
	return t

static func xp_needed(lv: int) -> int:
	return 200 + 100 * (lv - 1)

static func score_mult() -> float:
	return minf(1.0 + 0.1 * (Save.level - 1), 3.0)

## Fill up to three missions, replacing finished ones. Call at the start of a run (and on load).
static func refresh() -> void:
	var keep := []
	for m in Save.missions:
		if not m.done and TYPES.has(m.type):
			keep.append(m)
	var rng := RandomNumberGenerator.new()
	while keep.size() < 3:
		Save.m_seq += 1
		rng.seed = Save.m_seq * 7919 + 17
		var used := keep.map(func(m): return m.type)
		var pool := TYPES.keys().filter(func(t): return t not in used)
		var t: String = pool[rng.randi() % pool.size()]
		keep.append({"type": t, "goal": goal_for(t, Save.level), "prog": 0, "done": false})
	Save.missions = keep

## A new run: per-run missions start from zero.
static func run_start() -> void:
	refresh()
	for m in Save.missions:
		if TYPES[m.type][1] and not m.done:
			m.prog = 0
	event("runs", 1)

## Something happened `amount` times. Returns the texts of missions it finished.
static func event(kind: String, amount: int) -> Array:
	return _feed(kind, amount, false)

## A per-run best (distance, flip combo, waterfalls). Returns finished mission texts.
static func best(kind: String, value: int) -> Array:
	return _feed(kind, value, true)

static func _feed(kind: String, v: int, as_best: bool) -> Array:
	var done := []
	for m in Save.missions:
		if m.done or m.type not in FEEDS.get(kind, []):
			continue
		m.prog = maxi(m.prog, v) if as_best else m.prog + v
		if m.prog >= m.goal:
			m.prog = m.goal
			m.done = true
			done.append(text(m))
			add_xp(MISSION_XP)
			Save.coins += MISSION_COINS
	return done

## Returns the levels gained.
static func add_xp(x: int) -> int:
	var gained := 0
	Save.xp += x
	while Save.xp >= xp_needed(Save.level):
		Save.xp -= xp_needed(Save.level)
		Save.level += 1
		Save.coins += level_coins(Save.level)
		gained += 1
	return gained

static func level_coins(lv: int) -> int:
	return 100 * lv
