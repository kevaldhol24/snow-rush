class_name Autopilot
extends RefCounted
## Dev bot for headless runs (--autotest): picks the cheapest lane ahead, toot-jumps low stuff, ducks under
## bridges and trunks, flips off ramps and waterfalls, lets go in time to land.

func drive(g, _delta: float) -> bool:
	var r: Raft = g.raft
	var rv: River = g.river
	var look: float = g.speed * 0.8 + 4.0
	var cost := [0.0, 0.0, 0.0]
	var near := [999.0, 999.0, 999.0] # nearest obstacle per lane
	var near_kind := ["", "", ""]
	for o in rv.obstacles:
		if o.dead:
			continue
		var dd: float = o.d - g.dist
		if dd < -1.0:
			continue
		if dd > look:
			break
		var lanes := [o.lane]
		if o.kind == "bridge":
			lanes = [0, 1, 2]
		for l in lanes:
			var c := 4.0 # jump / duck: fine but not free
			if o.kind == "boulder":
				c = 40.0
			cost[l] += c * (1.5 if dd < g.speed * 0.6 else 1.0)
			if dd < near[l]:
				near[l] = dd
				near_kind[l] = o.kind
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
	if best != r.lane and abs(r.x - r.lane_x(r.lane)) < 0.05:
		r.move(1 if best > r.lane else -1)
	# deal with what's right in front of us in our lane
	var dd_l: float = near[r.lane]
	var kind: String = near_kind[r.lane]
	if kind != "" and dd_l > 0.2:
		var tt: float = dd_l / max(g.speed, 1.0)
		if kind == "bridge" or kind == "trunk":
			if r.grounded and tt < 0.45:
				r.duck()
		elif kind != "boulder":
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
