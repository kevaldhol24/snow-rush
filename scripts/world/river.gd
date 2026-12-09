class_name River
extends Node3D
## The river: water + banks (stepped at waterfalls, curved by the shaders), hand-designed sections of obstacles,
## coins and pickups, three biomes that change at each waterfall, and bank scenery.
## Everything is placed by absolute distance `d`; a node sits at z = dist - d (the raft stays at z = 0), and at
## y = its own height + level_at(d) - ref, where `ref` is the render reference level Game eases after the raft.

const HALF_W := 6.5 # water half width (3 lanes of 2.8 m + white water)
const AHEAD := 175.0
const BEHIND := 14.0
const FALLS_H := 9.5 # was 7 (D-029: a bigger drop)
const FALL_LEN := 2.5 # keep in step with river_world.gdshaderinc
const FALLS_FIRST := 640.0
const FALLS_GAP := [720.0, 860.0]
const FALLS_CLEAR := 38.0 # no obstacles this close before a falls
const RAMP_LEN := 4.0
const RAMP_H := 1.3

# obstacles: h = height to clear (jump over), r = half width across, depth = half length along the river.
# Overhead ones (trunk, bridge) have a gap under them: bottom..top; duck under, or be above top.
# long: hits along its whole length (a train-like obstacle: steer into its side and you bounce off).
# lanes: how many lanes wide (the wreck: its lane and the next). A gate's walls are its own spans.
# Jungle footprints come from ObstacleKit (one lane = ObstacleKit.FOOT wide): see `_spans`.
const RAFT_HALF := 0.7 # the raft's half width for hits (its look is ~0.9; a little forgiving)
const KINDS := {
	"rock": {"h": 0.95, "r": 0.95, "depth": 0.8, "jump": true},
	"boulder": {"h": 2.6, "r": 1.15, "depth": 1.0, "jump": false},
	"log": {"h": 0.8, "r": 1.3, "depth": 0.45, "jump": true},
	"trunk": {"over": true, "bottom": 1.1, "top": 2.0, "r": 1.4, "depth": 0.5},
	"bridge": {"over": true, "bottom": 1.1, "top": 2.2, "r": 9.0, "depth": 1.05},
	# jungle
	"barrels": {"h": 1.0, "r": 1.0, "depth": 0.9, "jump": true},
	"croc": {"h": 0.85, "r": 0.75, "depth": 1.4, "jump": true}, # surfaces as you come near
	"drift": {"h": 0.95, "r": 0.6, "depth": 0.7, "jump": true}, # a barrel drifting across the lanes
	"pillar": {"h": 99.0, "r": 0.95, "depth": 0.9, "jump": false}, # a ruin column
	"ruinwall": {"h": 99.0, "r": 1.15, "depth": 2.6, "jump": false, "long": true},
	"wreck": {"h": 99.0, "r": 2.55, "depth": 3.8, "jump": false, "long": true, "lanes": 2},
	"gate": {"h": 99.0, "r": 0.0, "depth": 9.0, "jump": false, "long": true}, # rock tunnel
}

const CLASSIC_BIOMES := [
	{"name": "PINE CREEK", "rocks": "grey", "rock_tex": "Rocks.png",
		"deep": Color(0.04, 0.42, 0.58), "shallow": Color(0.16, 0.72, 0.78),
		"grass_a": Color(0.30, 0.58, 0.22), "grass_b": Color(0.50, 0.76, 0.30), "dirt": Color(0.55, 0.45, 0.30),
		"stone_a": Color(0.45, 0.43, 0.41), "stone_b": Color(0.62, 0.60, 0.57),
		"fog": Color(0.74, 0.86, 0.95), "sky": Color(0.22, 0.52, 0.92), "hills": Color(0.36, 0.58, 0.5),
		"sun": Color(1.0, 0.96, 0.88), "sun_e": 1.3, "sun_rot": Vector3(-42, 150, 0), "amb": Color(0.62, 0.72, 0.9)},
	{"name": "RED CANYON", "rocks": "red", "rock_tex": "Rocks_Red_Desert.png",
		"deep": Color(0.03, 0.42, 0.48), "shallow": Color(0.2, 0.72, 0.68),
		"grass_a": Color(0.86, 0.6, 0.36), "grass_b": Color(0.94, 0.72, 0.46), "dirt": Color(0.78, 0.44, 0.27),
		"stone_a": Color(0.72, 0.38, 0.24), "stone_b": Color(0.86, 0.52, 0.33),
		"fog": Color(1.0, 0.8, 0.62), "sky": Color(0.3, 0.5, 0.88), "hills": Color(0.85, 0.48, 0.32),
		"sun": Color(1.0, 0.8, 0.6), "sun_e": 1.35, "sun_rot": Vector3(-26, 120, 0), "amb": Color(0.85, 0.7, 0.75)},
	{"name": "JUNGLE FALLS", "rocks": "jungle", "rock_tex": "Rocks_Dark_Green.png",
		"deep": Color(0.02, 0.36, 0.34), "shallow": Color(0.12, 0.62, 0.48),
		"grass_a": Color(0.16, 0.42, 0.16), "grass_b": Color(0.28, 0.58, 0.22), "dirt": Color(0.42, 0.32, 0.2),
		"stone_a": Color(0.38, 0.4, 0.36), "stone_b": Color(0.5, 0.52, 0.47),
		"fog": Color(0.66, 0.84, 0.76), "sky": Color(0.25, 0.58, 0.78), "hills": Color(0.2, 0.45, 0.3),
		"sun": Color(1.0, 0.98, 0.85), "sun_e": 1.2, "sun_rot": Vector3(-55, 160, 0), "amb": Color(0.6, 0.78, 0.72)},
]

## With the Synty jungle pack present, the three biomes are its jungle zones.
static var BIOMES: Array = JungleDecor.ZONES if Jungle.available() else CLASSIC_BIOMES

## Hand-made sections: [metres from the section start, "LCR"]. Lane tokens:
## . empty  r rock  B boulder  l log  ^ ramp  t trunk from the nearest bank (lanes 0 / 2 only)
## c 5-coin line  a coin arc (over a jump)  u toot beans  m magnet. "===" = footbridge across the river.
## tier: from which difficulty tier it can show up.
const SECTIONS := [
	{"name": "warmup", "tier": 0, "rows": [[0, "r.."], [16, "..r"], [32, ".l."]]},
	{"name": "first ramp", "tier": 0, "rows": [[0, "c^c"], [20, ".a."]]},
	{"name": "log line", "tier": 0, "rows": [[0, ".c."], [14, "lll"], [14, ".a."]]},
	{"name": "duck the bridge", "tier": 0, "rows": [[0, ".c."], [16, "==="], [26, "c.c"]]},
	{"name": "boulder pair", "tier": 0, "rows": [[0, "B.B"], [0, ".c."], [18, ".r."], [18, "a.a"]]},
	{"name": "breather", "tier": 0, "rows": [[0, "c.c"], [20, ".u."], [24, "c.c"]]},
	{"name": "trunks", "tier": 0, "rows": [[0, "t.."], [0, ".c."], [18, "..t"], [18, "c.."]]},
	{"name": "slalom", "tier": 1, "rows": [[0, "BB."], [16, ".BB"], [32, "BB."], [16, "..c"], [32, "c.."]]},
	{"name": "corridor", "tier": 1, "rows": [[0, "B.B"], [12, "B.B"], [24, "B.B"], [0, ".c."], [36, ".l."], [36, ".a."]]},
	{"name": "ramp over rocks", "tier": 1, "rows": [[0, "B^B"], [16, "rrr"], [30, "c.c"]]},
	{"name": "bridge then logs", "tier": 1, "rows": [[0, "==="], [18, "lll"], [18, "..a"]]},
	{"name": "trunk weave", "tier": 1, "rows": [[0, "t.B"], [16, "B.t"], [8, ".c."], [32, "r.r"]]},
	{"name": "magnet run", "tier": 1, "rows": [[0, ".m."], [10, "c.c"], [26, "r.r"], [26, ".c."], [40, "c.c"]]},
	{"name": "ramp choice", "tier": 1, "rows": [[0, "^B^"], [22, ".l."], [28, "c.c"]]},
	{"name": "toot test", "tier": 2, "rows": [[0, "lll"], [15, "rrr"], [0, "a.a"]]},
	{"name": "zigzag fast", "tier": 2, "rows": [[0, "B.B"], [11, "BB."], [22, ".BB"], [33, "B.B"]]},
	{"name": "bridge sandwich", "tier": 2, "rows": [[0, "l.l"], [12, "==="], [26, "rlr"]]},
	{"name": "ramp gauntlet", "tier": 2, "rows": [[0, "B^B"], [12, "BrB"], [24, "B.B"], [36, "lll"]]},
	{"name": "mixed bag", "tier": 2, "rows": [[0, "t.r"], [14, "Bl."], [28, "..t"], [28, "c.."], [42, "B.B"]]},
	# jungle only: b barrels (C too: crocs were removed as obstacles), D barrel drifting across, T turtle (bounce), W whirlpool, R rapids
	{"name": "barrel hop", "tier": 0, "jungle": true, "rows": [[0, "b.."], [16, "..b"], [16, "c.."], [30, ".l."]]},
	{"name": "turtle ride", "tier": 0, "jungle": true, "rows": [[0, ".T."], [0, "c.c"], [12, ".a."], [30, "r.r"]]},
	{"name": "whirl dodge", "tier": 0, "jungle": true, "rows": [[0, "W.."], [16, "..W"], [16, "c.."], [32, ".c."]]},
	{"name": "barrel lane", "tier": 1, "jungle": true, "rows": [[0, ".C."], [0, "c.c"], [18, "C.."], [32, "..b"]]},
	{"name": "drifters", "tier": 1, "jungle": true, "rows": [[0, "D.."], [24, "..D"], [24, "c.."], [42, ".c."]]},
	{"name": "rapids run", "tier": 1, "jungle": true, "rows": [[0, "R.R"], [0, ".c."], [18, ".R."], [18, "c.c"], [34, "b.b"]]},
	{"name": "fallen tree", "tier": 1, "jungle": true, "rows": [[0, "b.b"], [16, "==="], [30, ".C."]]},
	{"name": "turtle leap", "tier": 1, "jungle": true, "rows": [[0, "T.."], [10, "a.."], [14, ".BB"], [28, "..T"]]},
	# jungle set pieces (ObstacleKit): P ruin column, K ruin wall along a lane (long), ZZ wreck over two lanes (long),
	# a row with "#" = a rock tunnel: rock over the "#" lanes, an arch over the "." lane (ride through)
	{"name": "the gate", "tier": 0, "jungle": true, "rows": [[0, ".c."], [16, "#.#"], [16, ".c."], [36, "r.r"], [36, ".a."]]},
	{"name": "columns", "tier": 0, "jungle": true, "rows": [[0, "P.P"], [0, ".c."], [20, ".P."], [20, "c.c"]]},
	{"name": "wall lanes", "tier": 0, "jungle": true, "rows": [[0, "K.K"], [0, ".c."], [26, ".l."], [26, ".a."]]},
	{"name": "shipwreck", "tier": 1, "jungle": true, "rows": [[0, "ZZ."], [0, "..c"], [30, ".ZZ"], [30, "c.."]]},
	{"name": "side door", "tier": 1, "jungle": true, "rows": [[0, "c.."], [16, ".##"], [16, "c.."], [36, "..b"], [36, "c.."]]},
	{"name": "two doors", "tier": 1, "jungle": true, "rows": [[0, "##."], [0, "..c"], [34, ".##"], [34, "c.."]]},
	{"name": "wall weave", "tier": 1, "jungle": true, "rows": [[0, "K.."], [0, ".c."], [18, "..K"], [36, "K.."], [36, "..c"]]},
	{"name": "ruins run", "tier": 2, "jungle": true, "rows": [[0, "#.#"], [16, ".l."], [16, ".a."], [36, "##."], [56, ".P."], [56, "c.c"]]},
	{"name": "wreck and gate", "tier": 2, "jungle": true, "rows": [[0, "ZZ."], [0, "..c"], [26, "#.#"], [46, "P.P"], [46, ".c."]]},
	{"name": "barrel alley", "tier": 2, "jungle": true, "rows": [[0, "C.C"], [14, ".C."], [28, "C.C"], [28, ".c."]]},
	{"name": "jungle mix", "tier": 2, "jungle": true, "rows": [[0, "W.b"], [14, ".D."], [30, "..C"], [30, "T.."], [44, "B.B"]]},
]

var water: MeshInstance3D
var banks: Array = []
var water_mat: ShaderMaterial
var bed: MeshInstance3D
var bed_mat: ShaderMaterial
var bank_mat: ShaderMaterial
var pool: Pool
var rng := RandomNumberGenerator.new()

## Food power-ups (`Game` / `PowerUps` apply them): dropped in the gap after a section.
const FOODS := ["chili", "cabbage", "soda", "beans"]
const FOOD_CHANCE := 0.3
const FOOD_FROM := 250.0 # metres: none in the first stretch

var obstacles: Array = [] # {kind, d, lane, x, h, r, depth, node, dead, y0, over, bottom, top}
var ramps: Array = [] # {d, lane, x, node, used, y0}
var pickups: Array = [] # {type, d, x, y, node, taken}
var decor: Array = [] # {d, node, y0}
var features: Array = [] # jungle: {kind "turtle"/"whirl"/"rapids", d, lane, x, len, node, used}
var falls: Array = [] # absolute distances
var cursor := 0.0
var next_decor := 0.0
var sections_made := 0
var ref := 0.0 # render reference level (Game eases it after the raft)
var pal_from := 0 # biome index before `pal_d`
var batch: DecorBatch # batched bank scenery (jungle)
var jungle := false
var jd: JungleDecor
var pal_d := 0.0

func _ready() -> void:
	pool = Pool.new(self)
	jungle = Jungle.available()
	if jungle:
		batch = DecorBatch.new()
		add_child(batch)
		jd = JungleDecor.new(self)
	water_mat = ShaderMaterial.new()
	water_mat.shader = preload("res://shaders/river.gdshader")
	water_mat.set_shader_parameter("half_width", HALF_W)
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF_W * 2.0 + 0.6, 260)
	pm.subdivide_width = 10
	pm.subdivide_depth = 170
	water.mesh = pm
	water.material_override = water_mat
	water.position = Vector3(0, 0, -105)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.extra_cull_margin = 60.0
	add_child(water)
	if jungle:
		# clear water: a bed under the see-through surface (river_bed.gdshader)
		bed_mat = ShaderMaterial.new()
		bed_mat.shader = preload("res://shaders/river_bed.gdshader")
		bed_mat.set_shader_parameter("half_width", HALF_W)
		bed = MeshInstance3D.new()
		var bm := PlaneMesh.new()
		bm.size = pm.size
		bm.subdivide_width = 10
		bm.subdivide_depth = 170
		bed.mesh = bm
		bed.material_override = bed_mat
		bed.position = water.position
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.extra_cull_margin = 60.0
		add_child(bed)
	bank_mat = ShaderMaterial.new()
	bank_mat.shader = preload("res://shaders/bank.gdshader")
	bank_mat.set_shader_parameter("water_edge", HALF_W)
	if Jungle.available():
		bank_mat.set_shader_parameter("ground_tex", load(Jungle.DIR + "tex/Grass_Texture_01.png"))
		bank_mat.set_shader_parameter("rock_tex", load(Jungle.DIR + "tex/RockWall_Texture_01.png"))
	for s in [-1, 1]:
		var b := MeshInstance3D.new()
		b.mesh = _bank_mesh(s)
		b.material_override = bank_mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.extra_cull_margin = 60.0
		add_child(b)
		banks.append(b)

const BANK_XS := [HALF_W - 0.4, HALF_W + 1.0, HALF_W + 4.0, HALF_W + 14.0, HALF_W + 40.0]
const BANK_YS := [-0.4, 0.7, 1.1, 2.4, 9.0]

## A bank strip cut every 2 m along the river, so the shader can step it down at waterfalls.
func _bank_mesh(side: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 22.0
	while z > -240.0:
		var z1 := z - 2.0
		for i in BANK_XS.size() - 1:
			var a := Vector3(BANK_XS[i] * side, BANK_YS[i], z)
			var b := Vector3(BANK_XS[i + 1] * side, BANK_YS[i + 1], z)
			var c := Vector3(BANK_XS[i + 1] * side, BANK_YS[i + 1], z1)
			var d := Vector3(BANK_XS[i] * side, BANK_YS[i], z1)
			if side > 0:
				st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
				st.add_vertex(a); st.add_vertex(d); st.add_vertex(c)
			else:
				st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
				st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
		z = z1
	st.generate_normals()
	return st.commit()

func reset(seed_v: int) -> void:
	rng.seed = seed_v
	for lst in [obstacles, ramps, pickups, decor]:
		for e in lst:
			pool.give(e.node)
		lst.clear()
	for f in features:
		f.node.queue_free()
	features.clear()
	falls.clear()
	falls.append(FALLS_FIRST)
	if batch:
		batch.clear()
		batch.cap = 10 * clampi(int(Save.settings.density), 1, 3) + 10
		jd.reset()
	cursor = 40.0
	next_decor = -BEHIND
	sections_made = 0
	ref = 0.0
	pal_from = 0
	pal_d = FALLS_FIRST
	_apply_palette()
	update(0.0)

func lane_x(l: int) -> float:
	return (l - 1) * Raft.LANE_W

# ------------------------------------------------------------------ levels, biomes
func _ensure_falls(upto: float) -> void:
	if falls.is_empty():
		falls.append(FALLS_FIRST)
	while falls[-1] < upto:
		falls.append(falls[-1] + rng.randf_range(FALLS_GAP[0], FALLS_GAP[1]))

func level_at(d: float) -> float:
	var l := 0.0
	for f in falls:
		if d <= f:
			break
		var t: float = clamp((d - f) / FALL_LEN, 0.0, 1.0)
		l -= FALLS_H * t * t * (3.0 - 2.0 * t)
	return l

## The level the raft rides at: steps down a whole falls the moment it passes the lip (it's flying by then).
func hard_level(d: float) -> float:
	var n := 0
	for f in falls:
		if d > f:
			n += 1
	return -FALLS_H * n

func biome_at(d: float) -> int:
	var n := 0
	for f in falls:
		if d > f + 2.0:
			n += 1
	return n % BIOMES.size()

func next_falls(d: float) -> float:
	for f in falls:
		if f > d:
			return f
	return 1e9

## Push the river frame to the shaders: flow, the 4 falls nearest ahead, the base level, the palettes.
func push_globals(dist: float) -> void:
	RenderingServer.global_shader_parameter_set("flow", dist)
	# keep the water's and banks' vertices fixed to the world (not to the camera), so a waterfall lip always
	# falls on the same vertices instead of jittering between them as the river scrolls
	water.position.z = -105.0 + fposmod(dist, 260.0 / 170.0)
	if bed:
		bed.position.z = water.position.z
	for b in banks:
		b.position.z = fposmod(dist, 2.0)
	var near := []
	var passed := 0
	for f in falls:
		if f < dist - 40.0:
			passed += 1
		elif near.size() < 4:
			near.append(f)
	while near.size() < 4:
		near.append(1e9)
	RenderingServer.global_shader_parameter_set("falls_d", Vector4(near[0], near[1], near[2], near[3]))
	RenderingServer.global_shader_parameter_set("level_base", -FALLS_H * passed - ref)
	RenderingServer.global_shader_parameter_set("falls_h", FALLS_H)
	# palettes: the shaders show the next biome past pal_d; move on once the old one is out of sight
	if dist > pal_d + 20.0:
		while dist > pal_d + 20.0:
			pal_from = biome_at(pal_d + 5.0)
			pal_d = next_falls(pal_d + 1.0)
		_apply_palette()

func _apply_palette() -> void:
	var a: Dictionary = BIOMES[pal_from]
	var b: Dictionary = BIOMES[(pal_from + 1) % BIOMES.size()]
	water_mat.set_shader_parameter("deep", a.deep)
	water_mat.set_shader_parameter("shallow", a.shallow)
	water_mat.set_shader_parameter("deep_b", b.deep)
	water_mat.set_shader_parameter("shallow_b", b.shallow)
	water_mat.set_shader_parameter("pal_d", pal_d)
	for k in ["grass_a", "grass_b", "dirt", "stone_a", "stone_b"]:
		bank_mat.set_shader_parameter(k, a[k])
		bank_mat.set_shader_parameter(k + "2", b[k])
	bank_mat.set_shader_parameter("pal_d", pal_d)
	bank_mat.set_shader_parameter("canopy_shade", float(a.get("shade", 1.0)))

# ------------------------------------------------------------------ streaming
func update(dist: float) -> void:
	_ensure_falls(dist + AHEAD + 400.0)
	push_globals(dist)
	while cursor < dist + AHEAD:
		_make_section()
	while next_decor < dist + AHEAD:
		_make_decor(next_decor)
		next_decor += rng.randf_range(3.5, 6.0)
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
			n.position.y = e.y0 + level_at(e.d) - ref
			if e.has("move"):
				_move_obstacle(e, e.d - dist)
			i += 1
	var j := 0
	while j < features.size():
		var f: Dictionary = features[j]
		if f.d < dist - BEHIND:
			f.node.queue_free()
			features.remove_at(j)
			continue
		f.node.position = Vector3(f.x, f.y0 + level_at(f.d) - ref, dist - f.d)
		j += 1
	if batch:
		batch.follow(dist, ref)

func animate(t: float) -> void:
	for p in pickups:
		if not p.taken:
			p.node.rotation.y = t * 3.0 + p.d * 0.3
	for o in obstacles:
		if o.kind == "log":
			o.node.rotation.z = sin(t * 1.7 + o.d) * 0.05

# ------------------------------------------------------------------ generation
func _tier(d: float) -> int:
	if d < 500.0:
		return 0
	if d < 1500.0:
		return 1
	if d < 3500.0:
		return 2
	return 3 # only the hardest sections (tier 2), closer together

func _make_section() -> void:
	var nf := next_falls(cursor)
	# the waterfall gets its own stretch: coins down the middle, then the lip and the flight
	if cursor + 60.0 > nf - FALLS_CLEAR:
		_coin_line(1, nf - 14.0, 5, 0.0)
		_falls_feature(nf)
		cursor = nf + 48.0
		return
	var tier := _tier(cursor)
	var start := cursor
	var pick := []
	for s in SECTIONS:
		if s.get("jungle", false) and not jungle:
			continue
		if s.tier <= tier and (tier == 0 or s.tier >= tier - 1):
			pick.append(s)
			if jungle and s.get("jungle", false):
				pick.append(s) # the new jungle pieces come up twice as often
	var sec: Dictionary = pick[rng.randi() % pick.size()]
	if sections_made == 0:
		sec = SECTIONS[1] # always open with the first ramp
	sections_made += 1
	# space rows out a little more as the river speeds up (same reaction time)
	# rows inside a section spread with the speed, so a forced lane switch is always possible (fair); it gets
	# harder through shorter breathers between sections, harder sections and the speed itself (D-026)
	var stretch: float = lerp(1.0, 1.65, clamp(cursor / 5000.0, 0.0, 1.0))
	var flip := rng.randf() < 0.5 # mirror half of them
	var end := 0.0
	for row in sec.rows:
		var d: float = cursor + row[0] * stretch
		var s: String = row[1]
		if flip:
			s = s.reverse()
		_place_row(d, s)
		end = max(end, row[0] * stretch)
	var gap: float = lerp(24.0, 15.0, clamp((cursor - 1000.0) / 4000.0, 0.0, 1.0)) # breathers shrink
	cursor += end + rng.randf_range(gap - 4.0, gap + 4.0) * stretch
	var coin_lane := -1
	if rng.randf() < 0.5:
		coin_lane = rng.randi_range(0, 2)
		_coin_line(coin_lane, cursor - 14.0, 4, 0.0)
	# a food power-up in the gap before the next section (never in the coin line's lane)
	if cursor > FOOD_FROM and rng.randf() < FOOD_CHANCE:
		var fl := rng.randi_range(0, 2)
		if fl == coin_lane:
			fl = (fl + 1 + rng.randi_range(0, 1)) % 3
		_pickup(FOODS[rng.randi() % FOODS.size()], cursor - 9.0, lane_x(fl), 0.6)
	_unclip_pickups(start - 30.0)

## Nothing to collect inside an obstacle: over something you jump, coins lift to just above it; inside a wall,
## a pillar or a wreck they go; under a bridge they stay low enough to dive for.
func _unclip_pickups(from_d: float) -> void:
	var i := pickups.size() - 1
	while i >= 0:
		var p: Dictionary = pickups[i]
		if p.d < from_d or p.taken:
			i -= 1
			continue
		var drop := false
		for o in obstacles:
			if o.has("move") or abs(float(o.d) - float(p.d)) > o.depth + 1.4:
				continue
			var inside := false
			for sp in o.spans:
				if p.x > sp.x - 0.5 and p.x < sp.y + 0.5:
					inside = true
			if not inside:
				continue
			if o.over:
				if p.y > o.bottom - 0.4 and p.y < o.top + 0.4:
					p.y = min(p.y, o.bottom - 0.5)
			elif o.h < 5.0:
				p.y = max(p.y, o.h + 0.8) # over the top: a jump collects it
			else:
				drop = true
		if drop:
			pool.give(p.node)
			pickups.remove_at(i)
		else:
			p.y0 = p.y
			p.node.position.y = p.y
		i -= 1

func _place_row(d: float, s: String) -> void:
	if s == "===":
		_obstacle("bridge", 1, d)
		return
	if s.contains("#"):
		_gate(s.replace("c", ".").replace("a", "."), d) # a ruin wall with arches over the open lanes
	for l in 3:
		var ch := s[l]
		if ch == "Z":
			if l < 2 and s[l + 1] == "Z" and (l == 0 or s[l - 1] != "Z"):
				_obstacle("wreck", l, d) # over lanes l and l + 1
			continue
		if jungle and ch == "t":
			ch = "b" # no fallen palms in the jungle: barrels
		match ch:
			"b": _obstacle("barrels", l, d)
			"C": _obstacle("barrels", l, d) # no croc obstacles (Keval): the croc only chases
			"D": _obstacle("rock", l, d) # the rolling drum was dropped (Keval): a rock in its place
			"T": _feature("turtle", l, d)
			"W": _feature("whirl", l, d)
			"R": _feature("rapids", l, d)
			"r": _obstacle("rock", l, d)
			"B": _obstacle("boulder", l, d)
			"P": _obstacle("pillar" if jungle else "boulder", l, d)
			"K": _obstacle("ruinwall" if jungle else "boulder", l, d)
			"l": _obstacle("log", l, d)
			"t": _obstacle("trunk", l, d)
			"^": _ramp(l, d)
			"c": _coin_line(l, d - 6.0, 5, 0.0)
			"a": _coin_arc(l, d, 5)
			"u": _pickup("beans", d, lane_x(l), 0.6)
			"m": _pickup("magnet", d, lane_x(l), 0.7)
	# coins up over the flight path after a ramp
	for l in 3:
		if s[l] == "^":
			for i in 6:
				var t := float(i + 1) / 7.0
				_pickup("coin", d + RAMP_LEN + 3.0 + i * 3.2, lane_x(l), 2.2 + sin(t * PI) * 3.2)

var _last_kind := ""
var _last_d := -1e9
var _last_v := 0
func _obstacle(kind: String, lane: int, d: float) -> void:
	if Save.settings.get("dev_clear_river", false) and not Engine.has_meta("autotest"):
		return
	if jungle and kind == "trunk":
		kind = "log" # no fallen palms in the jungle look
	var k: Dictionary = KINDS[kind]
	var n: MeshInstance3D
	var seed_v := rng.randi_range(0, 11)
	if kind == _last_kind and absf(d - _last_d) < 6.0:
		# neighbours in a row or a short run never repeat the same model (Keval: clusters of one stone)
		seed_v = _last_v + 1 + rng.randi_range(0, 2)
	_last_kind = kind
	_last_d = d
	_last_v = seed_v
	var pal: String = BIOMES[biome_at(d)].rocks
	var x := lane_x(lane)
	if jungle:
		n = _jungle_obstacle(kind, lane, d, seed_v)
		if kind == "trunk":
			lane = 0 if lane <= 1 else 2
			x = lane_x(lane)
		elif kind == "bridge":
			x = 0.0
		n.position.x = x if kind != "trunk" else (-1.0 if lane == 0 else 1.0) * HALF_W
		if kind == "wreck":
			x = lane_x(lane) + Raft.LANE_W * 0.5 # between its two lanes
			n.position.x = x
		var r: float = k.r
		if kind in ["rock", "boulder", "pillar", "log", "barrels", "ruinwall", "wreck"]:
			r = n.mesh.get_aabb().size.x * 0.5 # fitted, centred: the hit is exactly as wide as the model
		var e0 := {"kind": kind, "d": d, "lane": lane, "x": x, "r": r, "depth": k.depth, "node": n, "dead": false, "y0": n.position.y,
			"over": k.get("over", false), "h": k.get("h", 0.0), "bottom": k.get("bottom", 0.0), "top": k.get("top", 0.0),
			"long": k.get("long", false), "spans": _spans(kind, x, r)}
		if kind == "croc":
			e0["move"] = "croc"
		elif kind == "drift":
			e0["move"] = "drift"
			e0["x_end"] = x
			e0["dir"] = -1.0 if lane == 0 else (1.0 if lane == 2 else (1.0 if rng.randf() < 0.5 else -1.0))
		obstacles.append(e0)
		obstacles.sort_custom(func(a, b): return a.d < b.d)
		return
	match kind:
		"rock":
			var rn := "Rock_%d" % (seed_v % 5 + 1)
			var tex: String = BIOMES[biome_at(d)].rock_tex
			n = pool.take("nrock%s%s" % [rn, tex], Nature.mesh(rn, tex, 1.15, 2.0))
			n.rotation.y = rng.randf() * TAU
			n.position.y = -0.2
		"boulder":
			var rn := "Rock_%d" % ((seed_v + 2) % 5 + 1)
			var tex: String = BIOMES[biome_at(d)].rock_tex
			n = pool.take("nboulder%s%s" % [rn, tex], Nature.mesh(rn, tex, 2.9, 2.6))
			n.rotation.y = rng.randf() * TAU
		"log":
			n = pool.take("log", RiverMeshes.log_mesh(2.8))
			n.rotation.y = rng.randf_range(-0.12, 0.12)
		"trunk":
			# from the nearest bank, reaching over this lane only
			lane = 0 if lane <= 1 else 2
			x = lane_x(lane)
			var side := -1.0 if lane == 0 else 1.0
			n = pool.take("trunk%s%d" % [pal, int(side)], RiverMeshes.trunk(4.8, pal))
			n.scale = Vector3(-side, 1, 1)
		"bridge":
			n = pool.take("bridge", RiverMeshes.bridge(HALF_W * 2.0 + 2.4))
			x = 0.0
	n.position.x = x
	if kind == "trunk":
		n.position.x = (-1.0 if lane == 0 else 1.0) * HALF_W
	var e := {"kind": kind, "d": d, "lane": lane, "x": x, "r": k.r, "depth": k.depth, "node": n, "dead": false, "y0": 0.0,
		"over": k.get("over", false), "h": k.get("h", 0.0), "bottom": k.get("bottom", 0.0), "top": k.get("top", 0.0),
		"long": k.get("long", false), "spans": _spans(kind, x, k.r)}
	obstacles.append(e)
	obstacles.sort_custom(func(a, b): return a.d < b.d)

## Where an obstacle hits, across the river: [Vector2(x_min, x_max)]. One lane: its fitted footprint.
func _spans(kind: String, x: float, r: float) -> Array:
	if kind == "bridge":
		return [Vector2(-HALF_W, HALF_W)]
	return [Vector2(x - r, x + r)]

## A ruin wall across the river: one obstacle whose spans are its walled lanes (pattern "#" = wall, "." = arch).
func _gate(pattern: String, d: float) -> void:
	if not jungle:
		for l in 3:
			if pattern[l] == "#":
				_obstacle("boulder", l, d)
		return
	if Save.settings.get("dev_clear_river", false) and not Engine.has_meta("autotest"):
		return
	var o := ObstacleKit.gate(pattern)
	var n := pool.take(o.key, o.mesh)
	n.position = Vector3(0.0, o.y, 0.0)
	var spans := []
	for l in 3:
		if pattern[l] == "#":
			var a := lane_x(l) - Raft.LANE_W * 0.5
			var b := lane_x(l) + Raft.LANE_W * 0.5
			if l == 0:
				a = -HALF_W - 3.0
			if l == 2:
				b = HALF_W + 3.0
			if not spans.is_empty() and abs(spans[-1].y - a) < 0.01:
				spans[-1].y = b
			else:
				spans.append(Vector2(a, b))
	var open_l := pattern.find(".")
	obstacles.append({"kind": "gate", "d": d, "lane": open_l, "x": lane_x(open_l), "r": 0.0, "depth": KINDS.gate.depth, "node": n,
		"dead": false, "y0": o.y, "over": false, "h": 99.0, "bottom": 0.0, "top": 0.0, "long": true, "spans": spans,
		"pattern": pattern})
	obstacles.sort_custom(func(a, b): return a.d < b.d)

## True from just before a rock tunnel until the camera is out of it (the camera drops low inside).
func tunnel_near(d: float) -> bool:
	for o in obstacles:
		if o.kind == "gate" and d > o.d - o.depth - 14.0 and d < o.d + o.depth + 7.0:
			return true
		if o.d > d + 40.0:
			break
	return false

## Dev (--showcase): one of each jungle obstacle at known distances after d0, for close-up checks.
func showcase(d0: float) -> void:
	var keep: bool = Save.settings.get("dev_clear_river", false)
	Save.settings.dev_clear_river = false
	_obstacle("log", 0, d0); _obstacle("barrels", 1, d0); _obstacle("drift", 2, d0)
	_obstacle("rock", 0, d0 + 30.0); _obstacle("boulder", 1, d0 + 30.0); _obstacle("pillar", 2, d0 + 30.0)
	_feature("turtle", 0, d0 + 60.0); _feature("whirl", 1, d0 + 60.0); _feature("rapids", 2, d0 + 60.0)
	_obstacle("pillar", 0, d0 + 90.0); _obstacle("ruinwall", 2, d0 + 90.0)
	_obstacle("wreck", 0, d0 + 120.0)
	_gate("#.#", d0 + 150.0)
	_gate(".##", d0 + 180.0)
	_obstacle("bridge", 1, d0 + 210.0)
	_obstacle("bridge", 1, d0 + 240.0)
	# variety: a row of rocks and a row of tall rocks (neighbours never the same model), then a ramp
	for l in 3:
		_obstacle("rock", l, d0 + 270.0)
	_obstacle("boulder", 0, d0 + 285.0); _obstacle("boulder", 1, d0 + 285.0)
	_ramp(2, d0 + 300.0)
	Save.settings.dev_clear_river = keep

## Dev (--food_showcase): the power-ups and a chest in a row, for close-ups.
func food_showcase(d0: float) -> void:
	_pickup("chili", d0, lane_x(0), 0.6); _pickup("cabbage", d0, lane_x(1), 0.6); _pickup("soda", d0, lane_x(2), 0.6)
	_pickup("chest", d0 + 8.0, lane_x(1), 0.0)

## Crocs rise from under the water as the raft comes near; drifting barrels slide across the lanes, arriving in
## their row's lane at the raft.
func _move_obstacle(e: Dictionary, dd: float) -> void:
	var n: Node3D = e.node
	if e.move == "croc":
		var up := 1.0 - smoothstep(12.0, 24.0, dd)
		n.position.y += lerp(-1.4, 0.0, up)
		n.visible = up > 0.02
	elif e.move == "drift":
		var x: float = clamp(e.x_end - e.dir * max(dd, 0.0) * 0.3, -HALF_W + 0.6, HALF_W - 0.6)
		e.x = x
		e.spans = [Vector2(x - e.r, x + e.r)]
		e.lane = clampi(int(round(x / Raft.LANE_W)) + 1, 0, 2)
		n.position.x = x
		# floating upright: bobbing and turning slowly as it drifts
		var t: float = Time.get_ticks_msec() * 0.001 + e.d
		n.position.y += sin(t * 2.6) * 0.08
		n.rotation.y = t * 0.6 * e.dir
		n.rotation.z = sin(t * 1.9) * 0.08

## Turtles (bounce), whirlpools (slow, spin) and rapids (bumps): not obstacles, the game reacts in `feature_at`.
func _feature(kind: String, lane: int, d: float) -> void:
	if not jungle:
		return
	var n: Node3D
	var x := lane_x(lane)
	var y0 := 0.0
	var ln := 2.4
	match kind:
		"turtle":
			n = Node3D.new()
			var t := JungleObs.turtle()
			t.scale = Vector3.ONE * 1.35
			t.rotation.y = PI # swimming the way we go
			n.add_child(t)
			var ring := JungleObs.decal(0, Vector2(3.2, 3.2))
			ring.position.y = 0.05
			n.add_child(ring)
			y0 = -0.05
		"whirl":
			n = JungleObs.decal(1, Vector2(3.6, 3.6))
			y0 = 0.06
			ln = 3.4
		"rapids":
			n = JungleObs.decal(2, Vector2(2.8, 7.0))
			y0 = 0.06
			ln = 6.5
	add_child(n)
	features.append({"kind": kind, "d": d, "lane": lane, "x": x, "len": ln, "node": n, "used": false, "y0": y0})

## The feature under the raft (same lane, within its length), or {}.
func feature_at(x: float, dist: float) -> Dictionary:
	for f in features:
		var dd: float = f.d - dist
		if dd > f.len:
			break
		if abs(dd) < f.len * 0.5 and abs(f.x - x) < 1.3:
			return f
	return {}

## Obstacles from the jungle pack. A trunk is a palm grown out of the bank, lying low across one lane.
func _jungle_obstacle(kind: String, lane: int, d: float, v: int) -> MeshInstance3D:
	var z := jd.zone_at(d)
	var n: MeshInstance3D
	if kind == "trunk":
		var side := -1.0 if lane <= 1 else 1.0
		var nm := "Env_Tree_Palm_03"
		var m := Jungle.mesh(nm, 1, 0.55)
		n = pool.take("j_trunk", m)
		n.scale = Vector3.ONE
		n.rotation = Vector3(0, 0, side * deg_to_rad(76.0))
		n.position.y = 0.55
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		return n
	if kind in ["croc", "drift"]:
		var mesh: Mesh = LowPolyStyle.croc() if kind == "croc" else Jungle.mesh("Prop_Barrel_01", 0, 1.1)
		n = pool.take("j_" + kind, mesh)
		n.rotation = Vector3.ZERO
		if kind == "drift":
			n.position.y = -0.15
		else:
			n.scale = Vector3.ONE * 0.8
			n.rotation.y = PI # jaws towards the raft
			n.position.y = 0.05
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return n
	# fitted to their footprints (ObstacleKit): no random turns that poke into the next lane
	var ok := {}
	match kind:
		"rock": ok = ObstacleKit.rock(v)
		"boulder": ok = ObstacleKit.pillar(v, false)
		"pillar": ok = ObstacleKit.pillar(v, true)
		"log": ok = ObstacleKit.driftwood(v)
		"bridge":
			if v % 2 == 1: # every other one: a fallen tree in place of the rope bridge
				ok = ObstacleKit.fallen_tree(v / 2)
		"barrels": ok = ObstacleKit.barrels(v)
		"ruinwall": ok = ObstacleKit.ruin_wall(v)
		"wreck": ok = ObstacleKit.wreck(v)
	if not ok.is_empty():
		n = pool.take(ok.key, ok.mesh)
		n.position.y = ok.y
		# real shadows (High only) from what's in the river; the tunnels are too big for the short shadow map
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind == "gate" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if kind != "bridge" and kind != "gate":
			_blob(n)
		var foam := {"rock": 3.0, "boulder": 3.4, "pillar": 3.0, "log": 3.2, "barrels": 2.8}
		if foam.has(kind):
			_foam(n, foam[kind])
		return n
	var o := JungleDecor.obstacle(kind, z, v)
	n = pool.take(o.key, o.mesh)
	if kind == "bridge":
		_anchor(n, false)
	n.scale = Vector3.ONE
	n.rotation = Vector3(0, o.spin if o.has("spin") else rng.randf() * TAU, 0)
	if kind == "log":
		n.rotation.y = rng.randf_range(-0.15, 0.15)
	n.position.y = o.y
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in ["rock", "boulder"]:
		_foam(n, 3.0 if kind == "rock" else 3.8)
	return n

## A rock pillar under each end of a bridge (rope bridge: length along local z, deck at 2.35; fallen tree: along
## x, at 1.72), standing on the bank, so it rests on something.
func _anchor(n: Node3D, along_x: bool) -> void:
	if n.has_meta("anchored"):
		return
	n.set_meta("anchored", true)
	var rock := Jungle.mesh("Env_Rock_Cliff_01", 0)
	var h: float = 1.72 if along_x else 2.35
	for e in [-1, 1]:
		var p := MeshInstance3D.new()
		p.mesh = rock
		p.position = Vector3(e * 8.6, -h + 0.2, 0.0) if along_x else Vector3(0.0, -h + 0.2, e * 8.6)
		p.scale = Vector3(0.75, (h - 0.3) / 8.1 + 0.05, 0.75)
		p.rotation.y = e * 0.7
		n.add_child(p)

## A foam ring on the water round an obstacle, so it reads from far away (once per pooled node).
## A soft shadow on the river bed under an obstacle, sized to its model (D-030: shadows that cost nothing).
func _blob(n: MeshInstance3D) -> void:
	if n.has_meta("blob") or n.mesh == null:
		return
	n.set_meta("blob", true)
	var a := n.mesh.get_aabb()
	var b := JungleObs.decal(3, Vector2(snappedf(a.size.x * 1.25 + 0.6, 0.5), snappedf(a.size.z * 1.25 + 0.6, 0.5)))
	b.position = Vector3(a.get_center().x, ObstacleKit.BED + 0.08 - n.position.y, a.get_center().z)
	n.add_child(b)

func _foam(n: Node3D, size: float) -> void:
	if n.has_meta("foam"):
		return
	n.set_meta("foam", true)
	var f := JungleObs.decal(0, Vector2(size, size))
	f.position.y = 0.06 - n.position.y
	n.add_child(f)

func _ramp(lane: int, d: float) -> void:
	if Save.settings.get("dev_clear_river", false) and not Engine.has_meta("autotest"):
		return
	var n := pool.take("ramp", JungleDecor.ramp(2.5, RAMP_LEN, RAMP_H) if jungle else RiverMeshes.ramp(2.5, RAMP_LEN, RAMP_H))
	n.position = Vector3(lane_x(lane), 0, 0)
	ramps.append({"d": d, "lane": lane, "x": lane_x(lane), "node": n, "used": false, "y0": 0.0})
	ramps.sort_custom(func(a, b): return a.d < b.d)

func _pickup(type: String, d: float, x: float, y: float) -> void:
	var n: MeshInstance3D
	match type:
		"coin":
			n = pool.take("coin", Meshes.coin())
			n.scale = Vector3.ONE * 0.9 # smaller: reads as a pickup next to lane-wide obstacles
		"beans":
			n = pool.take("beans", RiverMeshes.beans())
			n.scale = Vector3.ONE * 1.3
		"magnet":
			n = pool.take("magnet", Meshes.magnet())
		"chili":
			n = pool.take("chili", RiverMeshes.chili())
			n.scale = Vector3.ONE * 1.5
		"cabbage":
			n = pool.take("cabbage", RiverMeshes.cabbage())
			n.scale = Vector3.ONE * 1.5
		"soda":
			n = pool.take("soda", RiverMeshes.soda())
			n.scale = Vector3.ONE * 1.5
		"chest":
			n = pool.take("chest", RiverMeshes.chest())
	n.position = Vector3(x, y + 0.6, 0)
	_far_cheap(n, 85.0)
	pickups.append({"type": type, "d": d, "x": x, "y": y + 0.6, "y0": y + 0.6, "node": n, "taken": false})

## Coins up in the sky along a toot rocket's path: one every 3.5 m from d0 to d1 in lane l.
func sky_coins(d0: float, d1: float, l: int, y: float) -> void:
	var d := d0
	while d < d1:
		_pickup("coin", d, lane_x(l), y)
		d += 3.5

func _coin_line(lane: int, d: float, count: int, y: float) -> void:
	for i in count:
		_pickup("coin", d - (count - 1 - i) * 3.0, lane_x(lane), y)

## Coins following a toot jump's arc over something at d.
func _coin_arc(lane: int, d: float, count: int) -> void:
	for i in count:
		var t := float(i) / (count - 1)
		_pickup("coin", d - 7.0 + t * 14.0, lane_x(lane), sin(t * PI) * 1.9 + 0.2)

## A waterfall at f: lip rocks either side and coins down the flight in every lane.
func _falls_feature(f: float) -> void:
	var pal: String = BIOMES[biome_at(f - 5.0)].rocks
	if jungle:
		jd.falls_feature(f, rng)
	for s in ([] if jungle else [-1, 1]):
		var n := pool.take("lip%s%d" % [pal, s], RiverMeshes.lip_rocks(pal))
		n.position = Vector3(s * (HALF_W - 0.6), 0, 0)
		n.scale = Vector3(s, 1, 1)
		decor.append({"d": f, "node": n, "y0": 0.0})
	# heights above the lower water along the flight (lip kick ~6 m/s, gravity 30, ~20 m/s forward)
	var hs := [FALLS_H + 1.0, FALLS_H + 1.3, FALLS_H + 0.9, FALLS_H - 0.2, FALLS_H - 2.0, FALLS_H - 4.4, 1.2]
	for l in 3:
		for i in hs.size():
			var d := f + 3.0 + i * 3.4
			# y is relative to level_at(d), which is already the lower water past the lip
			_pickup("coin", d, lane_x(l), hs[i] - 0.6)
	# the checkpoint chest, one in each lane after the landing (taking one takes the row)
	for l in 3:
		_pickup("chest", f + 36.0, lane_x(l), 0.0)

## Bank scenery from the stylized nature pack, per biome: [model names, height range, chance weight, near/far].
const DECOR := [
	[ # pine creek
		[["PineTree_1", "PineTree_2", "PineTree_3", "PineTree_4", "PineTree_5"], [9.0, 14.0], 4, "far"],
		[["NormalTree_1", "NormalTree_2", "NormalTree_3", "NormalTree_4", "NormalTree_5"], [7.0, 11.0], 3, "far"],
		[["BirchTree_1", "BirchTree_2", "BirchTree_3"], [7.0, 10.0], 1, "far"],
		[["Bush", "Bush_Flowers", "Bush_Large", "Bush_Small_Flowers"], [1.0, 2.0], 3, "near"],
		[["Rock_1", "Rock_2", "Rock_3", "Rock_4", "Rock_5"], [0.8, 2.2], 2, "near"],
		[["Flower_1_Clump", "Flower_2_Clump", "Flower_3_Clump", "Grass_Large"], [0.5, 0.9], 4, "near"],
	],
	[ # red canyon: huge red rocks close to the water are the canyon walls
		[["Rock_1", "Rock_2", "Rock_3", "Rock_4", "Rock_5"], [12.0, 22.0], 4, "wall"],
		[["DeadTree_1", "DeadTree_2", "DeadTree_3", "DeadTree_4", "DeadTree_5"], [3.5, 6.0], 2, "near"],
		[["Rock_1", "Rock_2", "Rock_3", "Rock_4", "Rock_5"], [0.8, 2.5], 3, "near"],
		[["Plant_1", "Plant_2", "Grass_Small"], [0.6, 1.2], 2, "near"],
	],
	[ # jungle
		[["PalmTree_1", "PalmTree_2", "PalmTree_3", "PalmTree_4", "PalmTree_5"], [8.0, 13.0], 5, "far"],
		[["Bush_Large", "Bush_Large_Flowers", "Bush_Flowers"], [1.4, 2.6], 3, "near"],
		[["Plant_1", "Plant_2", "Plant_Flowers"], [1.0, 2.0], 3, "near"],
		[["Flower_4_Clump", "Flower_5_Clump", "Grass_Large"], [0.5, 1.0], 3, "near"],
		[["Rock_1", "Rock_2", "Rock_3"], [1.0, 2.4], 1, "near"],
	],
]

func _make_decor(d: float) -> void:
	if jungle:
		jd.decor(d, clampi(int(Save.settings.density), 1, 3), rng)
		return
	var b: int = biome_at(d)
	var rock_tex: String = BIOMES[b].rock_tex
	var groups: Array = DECOR[b]
	var total := 0
	for g in groups:
		total += g[2]
	for side in [-1, 1]:
		for k in 2:
			if rng.randf() < 0.2:
				continue
			var pick := rng.randi() % total
			var g: Array = groups[0]
			for gg in groups:
				pick -= gg[2]
				if pick < 0:
					g = gg
					break
			var names: Array = g[0]
			var nm: String = names[rng.randi() % names.size()]
			var hgt: float = rng.randf_range(g[1][0], g[1][1])
			var x: float
			match g[3]:
				"wall": x = side * rng.randf_range(HALF_W + 5.0, HALF_W + 10.0)
				"near": x = side * rng.randf_range(HALF_W + 0.8, HALF_W + 6.0)
				_: x = side * rng.randf_range(HALF_W + 2.5, HALF_W + 13.0)
			var tex := rock_tex if nm.begins_with("Rock") else ""
			# the mesh is made at a reference height; each one is scaled to its own height
			var ref_h := 10.0 if hgt > 5.0 else (2.0 if hgt > 1.2 else 1.0)
			# footprint caps: canyon walls stay off the water, trees and bushes don't sprawl
			var max_w := ref_h * (0.55 if g[3] == "wall" else 1.4)
			var n := pool.take("nat%s%s%.0f" % [nm, tex, ref_h], Nature.mesh(nm, tex, ref_h, max_w))
			n.scale = Vector3.ONE * (hgt / ref_h)
			n.rotation.y = rng.randf() * TAU
			n.position.x = x
			_far_cheap(n, 95.0)
			decor.append({"d": d + rng.randf_range(-2.0, 2.0), "node": n, "y0": _bank_y(abs(x)) - 0.1})
	# rocks poking out of the white water at the edges
	if rng.randf() < 0.3:
		var s := -1 if rng.randf() < 0.5 else 1
		var nm := "Rock_%d" % rng.randi_range(1, 5)
		var n := pool.take("edge%s%s" % [nm, rock_tex], Nature.mesh(nm, rock_tex, 0.9, 1.6))
		n.position.x = s * rng.randf_range(HALF_W - 0.8, HALF_W)
		n.rotation.y = rng.randf() * TAU
		decor.append({"d": d, "node": n, "y0": -0.25})

## Scenery and pickups: no shadows (the sun's shadow map is for the raft and what's in the river), and not
## drawn past `far` m from the camera (they're in the fog by then).
func _far_cheap(n: GeometryInstance3D, far: float) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = far
	n.visibility_range_end_margin = 8.0
	n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

func _bank_y(ax: float) -> float:
	for i in BANK_XS.size() - 1:
		if ax <= BANK_XS[i + 1]:
			return lerp(float(BANK_YS[i]), float(BANK_YS[i + 1]), (ax - BANK_XS[i]) / (BANK_XS[i + 1] - BANK_XS[i]))
	return BANK_YS[-1]

# ------------------------------------------------------------------ queries
## First live obstacle the raft overlaps, or {}. `head` = how tall the raft is right now (ducking = low).
func hit_test(x: float, y: float, dist: float, head: float) -> Dictionary:
	for o in obstacles:
		if o.dead:
			continue
		var dd: float = o.d - dist
		if dd > 3.0:
			break
		# no hits once we're past its middle: coming down on the back of a rock just splashes (long ones: all along)
		if dd > o.depth + 0.75 or dd < (-o.depth - 0.3 if o.long else -0.4):
			continue
		# across: the nearest of its spans; the raft's centre inside one is head-on (core), its edge only a clip
		var gap := 1e9
		var hx := 0.0
		for sp in o.spans:
			var g: float = max(sp.x - x, x - sp.y)
			if g < gap:
				gap = g
				hx = clamp(x, sp.x, sp.y)
		if gap > RAFT_HALF:
			continue
		if o.over:
			# overhead: clear if the top of the raft is under its bottom, or the raft is above it
			if y + head <= o.bottom or y >= o.top:
				continue
		elif y >= o.h:
			continue
		o["hx"] = hx
		o["core"] = gap <= 0.0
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
