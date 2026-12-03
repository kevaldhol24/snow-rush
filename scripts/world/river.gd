class_name River
extends Node3D
## The river: water + banks that scroll, lane obstacles in rows, coins, beans, ramps and bank scenery.
## Everything is placed by absolute distance `d`; a node sits at z = dist - d (the raft stays at z = 0).

const HALF_W := 6.5 # water half width (3 lanes of 2.8 m + white water)
const AHEAD := 150.0
const BEHIND := 14.0

# obstacle kinds: h = height to clear, r = half width across, depth = half length along the river
const KINDS := {
	"rock": {"h": 0.95, "r": 0.95, "depth": 0.8, "jump": true},
	"boulder": {"h": 2.6, "r": 1.15, "depth": 1.0, "jump": false},
	"log": {"h": 0.8, "r": 1.3, "depth": 0.45, "jump": true},
}
const RAMP_LEN := 4.0
const RAMP_H := 1.3

var water: MeshInstance3D
var banks: Array = []
var water_mat: ShaderMaterial
var bank_mat: ShaderMaterial
var pool: Pool
var rng := RandomNumberGenerator.new()

var obstacles: Array = [] # {kind, d, lane, x, h, r, depth, node, dead}
var ramps: Array = [] # {d, lane, x, node, used}
var pickups: Array = [] # {type, d, x, y, node, taken}
var decor: Array = [] # {d, node}
var next_row := 0.0
var next_decor := 0.0
var rows_made := 0
var last_all_jump := -10
var last_free_lane := 1

func _ready() -> void:
	pool = Pool.new(self)
	water_mat = ShaderMaterial.new()
	water_mat.shader = preload("res://shaders/river.gdshader")
	water_mat.set_shader_parameter("half_width", HALF_W)
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF_W * 2.0 + 0.6, 240)
	pm.subdivide_width = 12
	pm.subdivide_depth = 120
	water.mesh = pm
	water.material_override = water_mat
	water.position = Vector3(0, 0, -100)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	bank_mat = ShaderMaterial.new()
	bank_mat.shader = preload("res://shaders/bank.gdshader")
	bank_mat.set_shader_parameter("water_edge", HALF_W)
	for s in [-1, 1]:
		var b := MeshInstance3D.new()
		b.mesh = _bank_mesh(s)
		b.material_override = bank_mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		banks.append(b)

## A bank strip: a sloped rocky edge out of the water, then flat meadow rising gently to the side.
func _bank_mesh(side: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := [HALF_W - 0.3, HALF_W + 1.2, HALF_W + 4.0, HALF_W + 14.0, HALF_W + 40.0]
	var ys := [-0.3, 0.7, 1.1, 2.2, 7.0]
	var z0 := 20.0
	var z1 := -220.0
	for i in xs.size() - 1:
		var a := Vector3(xs[i] * side, ys[i], z0)
		var b := Vector3(xs[i + 1] * side, ys[i + 1], z0)
		var c := Vector3(xs[i + 1] * side, ys[i + 1], z1)
		var d := Vector3(xs[i] * side, ys[i], z1)
		if side > 0:
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
			st.add_vertex(a); st.add_vertex(d); st.add_vertex(c)
		else:
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	st.generate_normals()
	return st.commit()

func reset(seed_v: int) -> void:
	rng.seed = seed_v
	for lst in [obstacles, ramps, pickups, decor]:
		for e in lst:
			pool.give(e.node)
		lst.clear()
	next_row = 45.0
	next_decor = -BEHIND
	rows_made = 0
	last_all_jump = -10
	last_free_lane = 1
	update(0.0)

func lane_x(l: int) -> float:
	return (l - 1) * Raft.LANE_W

# ------------------------------------------------------------------ streaming
func update(dist: float) -> void:
	water_mat.set_shader_parameter("flow", dist)
	bank_mat.set_shader_parameter("flow", dist)
	while next_row < dist + AHEAD:
		_make_row(next_row, dist)
	while next_decor < dist + AHEAD:
		_make_decor(next_decor)
		next_decor += rng.randf_range(3.0, 6.0)
	for lst in [obstacles, ramps, pickups, decor]:
		var i := 0
		while i < lst.size():
			var e: Dictionary = lst[i]
			if e.d < dist - BEHIND:
				pool.give(e.node)
				lst.remove_at(i)
				continue
			var n: Node3D = e.node
			n.position.z = dist - e.d
			i += 1

func animate(t: float) -> void:
	for p in pickups:
		if not p.taken:
			p.node.rotation.y = t * 3.0 + p.d * 0.3
	for o in obstacles:
		if o.kind == "log":
			o.node.rotation.z = sin(t * 1.7 + o.d) * 0.05

# ------------------------------------------------------------------ generation
func _difficulty(d: float) -> float:
	return clamp((d - 150.0) / 2200.0, 0.0, 1.0)

func _make_row(d: float, _dist: float) -> void:
	var diff := _difficulty(d)
	rows_made += 1
	var gap: float = lerp(30.0, 19.0, diff) + rng.randf_range(-3.0, 4.0)
	if d < 60.0:
		# opening: a coin line into the first ramp
		_coin_line(1, d - 18.0, 6, 0.0)
		_ramp(1, d)
		next_row = d + gap
		return
	var roll := rng.randf()
	var pattern := "single"
	if roll < 0.16:
		pattern = "ramp"
	elif roll < 0.16 + 0.22 * (0.4 + diff):
		pattern = "double"
	elif roll < 0.5 + 0.1 * diff and rows_made - last_all_jump > 3:
		pattern = "logs"
	elif roll < 0.62:
		pattern = "coins"
	match pattern:
		"single":
			var l := rng.randi_range(0, 2)
			var k: String = ["rock", "boulder", "log"][rng.randi_range(0, 2)]
			_obstacle(k, l, d)
			var free := _pick_other(l)
			_coin_line(free, d - 6.0, 5, 0.0)
			if KINDS[k].jump and rng.randf() < 0.5:
				_coin_arc(l, d, 4)
			last_free_lane = free
		"double":
			var free := rng.randi_range(0, 2)
			for l in 3:
				if l == free:
					continue
				var k: String = "boulder" if rng.randf() < 0.55 else ("rock" if rng.randf() < 0.5 else "log")
				_obstacle(k, l, d)
			_coin_line(free, d - 8.0, 6, 0.0)
			last_free_lane = free
		"logs":
			# all three lanes blocked by low stuff: toot-jump over it
			last_all_jump = rows_made
			for l in 3:
				_obstacle("log" if rng.randf() < 0.65 else "rock", l, d)
			_coin_arc(rng.randi_range(0, 2), d, 5)
		"ramp":
			var l := rng.randi_range(0, 2)
			_ramp(l, d)
			# a boulder or two to make you take it
			if diff > 0.25:
				for o in 3:
					if o != l and rng.randf() < 0.5 + diff * 0.4:
						_obstacle("boulder", o, d + RAMP_LEN * 0.5)
			# coins up in the air past the lip, and a bean can sometimes
			for i in 6:
				var t := float(i + 1) / 7.0
				_pickup("coin", d + RAMP_LEN + 3.0 + i * 3.2, lane_x(l), 2.2 + sin(t * PI) * 3.2)
			if rng.randf() < 0.45:
				_pickup("beans", d + RAMP_LEN + 12.0, lane_x(l), 4.6)
			gap += 8.0
		"coins":
			var l := rng.randi_range(0, 2)
			_coin_line(l, d - 4.0, 8, 0.0)
			if rng.randf() < 0.35:
				_pickup("beans", d + 26.0, lane_x(rng.randi_range(0, 2)), 0.6)
			elif rng.randf() < 0.18:
				_pickup("magnet", d + 26.0, lane_x(rng.randi_range(0, 2)), 0.7)
			gap *= 0.7
	next_row = d + gap

func _pick_other(l: int) -> int:
	var o := rng.randi_range(0, 1)
	var opts := []
	for i in 3:
		if i != l:
			opts.append(i)
	return opts[o]

func _obstacle(kind: String, lane: int, d: float) -> void:
	var k: Dictionary = KINDS[kind]
	var n: MeshInstance3D
	var seed_v := rng.randi_range(0, 5)
	match kind:
		"rock":
			n = pool.take("rock%d" % seed_v, RiverMeshes.rock(seed_v, 0.95))
			n.rotation.y = rng.randf() * TAU
		"boulder":
			n = pool.take("boulder%d" % seed_v, RiverMeshes.rock(seed_v + 10, 2.3))
			n.rotation.y = rng.randf() * TAU
			n.scale = Vector3(1.2, 1.0, 1.1)
		"log":
			n = pool.take("log", RiverMeshes.log_mesh(2.8))
			n.rotation.y = rng.randf_range(-0.12, 0.12)
	n.position = Vector3(lane_x(lane), 0, 0)
	obstacles.append({"kind": kind, "d": d, "lane": lane, "x": lane_x(lane), "h": k.h, "r": k.r, "depth": k.depth, "node": n, "dead": false})

func _ramp(lane: int, d: float) -> void:
	var n := pool.take("ramp", RiverMeshes.ramp(2.5, RAMP_LEN, RAMP_H))
	n.position = Vector3(lane_x(lane), 0, 0)
	ramps.append({"d": d, "lane": lane, "x": lane_x(lane), "node": n, "used": false})

func _pickup(type: String, d: float, x: float, y: float) -> void:
	var n: MeshInstance3D
	match type:
		"coin":
			n = pool.take("coin", Meshes.coin())
			n.scale = Vector3.ONE * 1.25
		"beans":
			n = pool.take("beans", RiverMeshes.beans())
			n.scale = Vector3.ONE * 1.3
		"magnet":
			n = pool.take("magnet", Meshes.magnet())
	n.position = Vector3(x, y + 0.6, 0)
	pickups.append({"type": type, "d": d, "x": x, "y": y + 0.6, "node": n, "taken": false})

func _coin_line(lane: int, d: float, count: int, y: float) -> void:
	for i in count:
		_pickup("coin", d - (count - 1 - i) * 3.0, lane_x(lane), y)

## Coins following a toot jump's arc over something at d.
func _coin_arc(lane: int, d: float, count: int) -> void:
	for i in count:
		var t := float(i) / (count - 1)
		_pickup("coin", d - 7.0 + t * 14.0, lane_x(lane), sin(t * PI) * 1.9 + 0.2)

func _make_decor(d: float) -> void:
	for side in [-1, 1]:
		if rng.randf() < 0.25:
			continue
		var x: float = side * rng.randf_range(HALF_W + 2.0, HALF_W + 16.0)
		var roll := rng.randf()
		var n: MeshInstance3D
		if roll < 0.55:
			var v := rng.randi_range(0, 2)
			n = pool.take("pine%d" % v, Meshes.pine(v, false))
			n.scale = Vector3.ONE * rng.randf_range(0.9, 1.5)
		elif roll < 0.85:
			var v := rng.randi_range(0, 3)
			n = pool.take("bush%d" % v, RiverMeshes.bush(v))
			n.scale = Vector3.ONE * rng.randf_range(0.8, 1.3)
		else:
			var v := rng.randi_range(0, 5)
			n = pool.take("bankrock%d" % v, RiverMeshes.rock(v + 20, 1.2))
			n.scale = Vector3.ONE * rng.randf_range(0.8, 1.6)
		n.rotation.y = rng.randf() * TAU
		n.position = Vector3(x, _bank_y(abs(x)), 0)
		decor.append({"d": d + rng.randf_range(-1.5, 1.5), "node": n})
	# white-water rocks poking out at the edges
	if rng.randf() < 0.35:
		var s := -1 if rng.randf() < 0.5 else 1
		var v := rng.randi_range(0, 5)
		var n := pool.take("edgerock%d" % v, RiverMeshes.rock(v + 30, 0.5))
		n.position = Vector3(s * rng.randf_range(HALF_W - 0.8, HALF_W), 0, 0)
		n.rotation.y = rng.randf() * TAU
		decor.append({"d": d, "node": n})

func _bank_y(ax: float) -> float:
	var xs := [HALF_W - 0.3, HALF_W + 1.2, HALF_W + 4.0, HALF_W + 14.0, HALF_W + 40.0]
	var ys := [-0.3, 0.7, 1.1, 2.2, 7.0]
	for i in xs.size() - 1:
		if ax <= xs[i + 1]:
			return lerp(float(ys[i]), float(ys[i + 1]), (ax - xs[i]) / (xs[i + 1] - xs[i]))
	return ys[-1]

# ------------------------------------------------------------------ queries
## First live obstacle the raft overlaps, or {}.
func hit_test(x: float, y: float, dist: float) -> Dictionary:
	for o in obstacles:
		if o.dead:
			continue
		var dd: float = o.d - dist
		if dd > 3.0:
			break
		# no hits once we're past its middle: coming down on the back of a rock just splashes
		if dd > o.depth + 0.75 or dd < -0.4:
			continue
		if abs(o.x - x) > o.r + 0.65:
			continue
		if y >= o.h:
			continue
		return o
	return {}

## The ramp under the raft (same lane, between its lip and its top), or {}.
func ramp_at(x: float, dist: float) -> Dictionary:
	for r in ramps:
		var dd: float = dist - r.d
		if dd < -1.0:
			break
		if dd >= 0.0 and dd <= RAMP_LEN and abs(r.x - x) < 1.0:
			return r
	return {}
