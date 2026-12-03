class_name Autopilot
extends RefCounted
## Dev bot for headless runs (--autotest): picks a clear lane, toot-jumps what it can't dodge,
## flips off ramps and big jumps, lets go in time to land.

var _flip_until := -1.0

func drive(g, _delta: float) -> bool:
	var r: Raft = g.raft
	var rv: River = g.river
	var look: float = g.speed * 0.75 + 4.0
	# danger per lane in the next stretch
	var blocked := [0.0, 0.0, 0.0]
	var jumpable := [true, true, true]
	var near := [999.0, 999.0, 999.0]
	for o in rv.obstacles:
		var dd: float = o.d - g.dist
		if dd < -1.0:
			continue
		if dd > look:
			break
		var l: int = o.lane
		blocked[l] += 1.0
		near[l] = min(near[l], dd)
		if not River.KINDS[o.kind].jump:
			jumpable[l] = false
	# prefer the ramp lane, then a clear lane, nearest first
	var best := r.lane
	var best_cost := 1e9
	for l in 3:
		var cost: float = blocked[l] * 10.0 + abs(l - r.lane) * 1.5
		if not jumpable[l]:
			cost += 20.0
		for rp in rv.ramps:
			var dd: float = rp.d - g.dist
			if dd > 0.0 and dd < look and rp.lane == l:
				cost -= 6.0
		if cost < best_cost:
			best_cost = cost
			best = l
	if best != r.lane and r.x == r.lane_x(r.lane):
		r.move(1 if best > r.lane else -1)
	# toot over something low in our lane: take off so the apex is over it; air-toot if we'd come down on it
	var in_lane: float = near[r.lane]
	if jumpable[r.lane] and in_lane > 0.3 and in_lane < 999.0:
		var tt: float = in_lane / max(g.speed, 1.0)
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
			# finish the one we started if it fits, else stop and let the assist bring it round
			hold = left / Raft.FLIP_RATE < ttl - 0.05
		elif ttl > TAU / Raft.FLIP_RATE + 0.12 and r.gas > 25.0:
			hold = true
	return hold
