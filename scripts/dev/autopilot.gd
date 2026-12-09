class_name Autopilot
extends RefCounted
## Dev bot for headless runs (--autotest): picks the cheapest lane ahead, toot-jumps low stuff, ducks under
## bridges and trunks, flips off ramps and waterfalls, lets go in time to land.

## --bot_skill=0..1 (default 1 = the perfect bot): below 1 it plays more like a person, to measure difficulty:
## it looks less far ahead, rethinks its lane only every `react` seconds, and now and then misses a jump / dive
## or a lane change (decided once per obstacle, seeded, so runs stay repeatable).
var skill := clampf(float(DevFlags.value("--bot_skill=", "1.0")), 0.0, 1.0)
var _rng := RandomNumberGenerator.new()
var _think := 0.0

func _missed(o: Dictionary) -> bool:
	if skill >= 1.0:
		return false
	if not o.has("bot_miss"):
		_rng.seed = int(o.d * 13.0) + int(float(o.get("x", 0.0)) * 7.0) + 1
		o["bot_miss"] = _rng.randf() < (1.0 - skill) * 0.12
	return o.bot_miss

func drive(g, delta: float) -> bool:
	var r: Raft = g.raft
	var rv: River = g.river
	var look: float = g.speed * lerpf(0.45, 0.8, skill) + 4.0
	_think -= delta
	var rethink := _think <= 0.0
	if rethink:
		_think = lerpf(0.55, 0.0, skill)
	var cost := [0.0, 0.0, 0.0]
	var near := [999.0, 999.0, 999.0] # nearest obstacle per lane
	var near_kind := ["", "", ""]
	for o in rv.obstacles:
		if o.dead:
			continue
		var half: float = o.depth if o.long else 0.0
		var dd: float = o.d - half - g.dist # to its front (a long one: we're beside it until its back passes)
		if dd < -1.0 - 2.0 * half:
			continue
		if dd > look:
			break
		if _missed(o) and dd < g.speed * 0.5:
			continue # didn't see this one coming
		var lanes := []
		for l in 3:
			for sp in o.spans:
				if r.lane_x(l) > sp.x - 0.9 and r.lane_x(l) < sp.y + 0.9:
					lanes.append(l)
					break
		if o.has("x_end"):
			# a drifting barrel: where it is now and where it'll be when it reaches us
			var arrive := clampi(int(round(o.x_end / Raft.LANE_W)) + 1, 0, 2)
			lanes = [o.lane] if arrive == o.lane else [o.lane, arrive]
		for l in lanes:
			var c := 4.0 # jump / duck: fine but not free
			if o.h > 2.0:
				c = 40.0 # too tall to jump: a pillar, a ruin wall, a wreck, a wall
			elif o.kind in ["croc", "drift"]:
				c = 18.0 # jumpable, but long: steer round it
			cost[l] += c * (1.5 if dd < g.speed * 0.6 else 1.0)
			if dd < near[l]:
				near[l] = dd
				near_kind[l] = o.kind
	for f in rv.features:
		var fd: float = f.d - g.dist
		if fd > 0.0 and fd < look and f.kind == "whirl":
			cost[f.lane] += 6.0
	var best := r.lane
	var best_cost := 1e9
	for l in 3:
		var c: float = cost[l] + abs(l - r.lane) * 1.5
		for rp in rv.ramps:
			var dd: float = rp.d - g.dist
			if dd > 0.0 and dd < look and rp.lane == l:
				c -= 6.0
		if c < best_cost:
			best_cost = c
			best = l
	if best != r.lane and best_cost > cost[r.lane] - 5.0:
		best = r.lane # not clearly better: stay put
	if best != r.lane:
		var nxt: int = r.lane + (1 if best > r.lane else -1)
		if near[nxt] < 6.0 and near_kind[nxt] != "bridge":
			best = r.lane # don't cut across something right in front of us
	if best != r.lane and abs(r.x - r.lane_x(r.lane)) < 0.05 and rethink:
		r.move(1 if best > r.lane else -1)
	# deal with what's right in front of us in our lane
	var dd_l: float = near[r.lane]
	var kind: String = near_kind[r.lane]
	if kind != "" and dd_l > 0.2:
		var tt: float = dd_l / max(g.speed, 1.0)
		if kind == "bridge" or kind == "trunk":
			if r.grounded and tt < 0.45:
				r.duck()
		elif kind not in ["boulder", "pillar", "ruinwall", "wreck", "gate"]:
			if r.grounded:
				if tt < 0.4:
					r.toot()
			elif tt < 0.45:
				var y_then: float = r.y + r.vy * tt - 0.5 * Raft.GRAVITY * tt * tt
				if y_then < 1.2:
					r.toot()
	# flips: hold if there is time for a whole one before touchdown
	var hold := false
	if not r.grounded:
		var ttl := r.time_to_land()
		var left: float = TAU - fposmod(r.flip, TAU)
		if r.flip > 0.01 and left < TAU - 0.01:
			hold = left / Raft.FLIP_RATE < ttl - 0.05
		elif ttl > TAU / Raft.FLIP_RATE + 0.12 and r.gas > 25.0:
			hold = true
	return hold
