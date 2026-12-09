class_name JungleDecor
extends RefCounted
## The river dressed with Synty's Tropical Jungle: three zones (a new one after each waterfall), their colours,
## the bank scenery in layers (edge plants, near palms, mid trees, a far wall of 12-triangle tree cards), landmarks
## (wrecks, docks, ruins, a rock arch over the river, a volcano) and the obstacles' models.
## All scenery goes into River.batch (one draw call per model per stretch of river).

var r # River

func _init(river) -> void:
	r = river

const ZONES := [
	{"name": "JUNGLE RIVER", "rocks": "jungle", "rock_tex": "Rocks_Dark_Green.png",
		"deep": Color(0.02, 0.36, 0.56), "shallow": Color(0.46, 0.92, 1.1),
		"grass_a": Color(0.3, 0.36, 0.1), "grass_b": Color(0.42, 0.48, 0.14), "dirt": Color(0.56, 0.4, 0.24),
		"stone_a": Color(0.5, 0.42, 0.32), "stone_b": Color(0.62, 0.52, 0.4),
		"fog": Color(0.8, 0.84, 0.68), "sky": Color(0.12, 0.45, 0.86), "hills": Color(0.24, 0.4, 0.34),
		"sun": Color(1.0, 0.84, 0.56), "sun_e": 2.0, "sun_rot": Vector3(-28, 196, 0), "amb": Color(0.62, 0.6, 0.44)},
	{"name": "LOST RUINS", "rocks": "jungle", "rock_tex": "Rocks_Dark_Green.png",
		"deep": Color(0.02, 0.32, 0.5), "shallow": Color(0.44, 0.88, 1.05),
		"grass_a": Color(0.24, 0.32, 0.09), "grass_b": Color(0.36, 0.44, 0.12), "dirt": Color(0.5, 0.36, 0.22),
		"stone_a": Color(0.48, 0.42, 0.32), "stone_b": Color(0.6, 0.52, 0.4),
		"fog": Color(0.7, 0.78, 0.6), "sky": Color(0.14, 0.44, 0.78), "hills": Color(0.2, 0.32, 0.26),
		"sun": Color(1.0, 0.8, 0.5), "sun_e": 1.9, "sun_rot": Vector3(-24, 168, 0), "amb": Color(0.54, 0.56, 0.42)},
	{"name": "PALM JUNGLE", "rocks": "jungle", "rock_tex": "Rocks_Dark_Green.png",
		"deep": Color(0.02, 0.37, 0.58), "shallow": Color(0.48, 0.94, 1.12),
		"grass_a": Color(0.32, 0.38, 0.11), "grass_b": Color(0.44, 0.5, 0.15), "dirt": Color(0.58, 0.42, 0.25),
		"stone_a": Color(0.5, 0.42, 0.32), "stone_b": Color(0.62, 0.52, 0.4),
		"fog": Color(0.82, 0.85, 0.68), "sky": Color(0.12, 0.45, 0.86), "hills": Color(0.24, 0.4, 0.34),
		"sun": Color(1.0, 0.85, 0.58), "sun_e": 2.0, "sun_rot": Vector3(-30, 186, 0), "amb": Color(0.62, 0.6, 0.44)},
]

# Scenery per zone and layer: [model names, LOD, weight, scale range, lean (radians, towards the water)].
const P1 := ["Env_Tree_Palm_01", "Env_Tree_Palm_03", "Env_Tree_Palm_04"]
const BAN := ["Env_Tree_Banana_01", "Env_Tree_Banana_03"]
const BUSH := ["Env_Bush_Palm_01", "Env_Bush_Palm_02"]
const FERN := ["Env_Fern_01", "Env_Fern_02", "Env_Fern_04"]
const GRASS := ["Env_Grass_Tall_Clump_02", "Env_Grass_Tall_Clump_03"]
const CARDS := ["Env_Tree_Forest_01", "Env_Tree_Forest_02", "Env_Tree_Forest_03"]
const ROCK_S := ["Env_Rock_01", "Env_Rock_03", "Env_Rock_Round_01"]
const BIG := ["Env_Tree_Forest_02", "Env_Tree_Forest_03"] # the canopy trees (LOD2: 3.5k triangles)
const RED := ["Env_Tree_Pohutukawa_04"] # red-flowering tree (LOD1: 2.1k)
const CLIFF := ["Env_Rock_Cliff_01"]
# Swapping a tree for its card at a distance changes its shape in plain view: off. Trees by the river are
# always full models, the background is always cards.
const SWAP_CARDS := false
# trees with a far card (LOD3)
const LOD_CARD := ["Env_Tree_Forest_01", "Env_Tree_Forest_02", "Env_Tree_Forest_03", "Env_Tree_Palm_01", "Env_Tree_Palm_03", "Env_Tree_Palm_04", "Env_Tree_Palm_02"]

const SCENERY := [
	{ # jungle river: big canopy trees right at the water, red trees, banana, ferns; sandstone
		"edge": [[FERN, 1, 4, [1.0, 1.6]], [GRASS, 1, 3, [0.9, 1.5]], [["Env_Flowers_01", "Env_Flowers_02"], 2, 1, [0.8, 1.2]],
			[BAN, 1, 1.6, [0.8, 1.1], 0.3], [["Env_Bush_Tropical_01"], 1, 0.5, [1.0, 1.5], 0.0],
			[["Env_Grass_Bush_01", "Env_Ground_Cover_02"], 1, 2, [0.8, 1.3]], [ROCK_S, 0, 1.5, [0.35, 0.7]],
			[["Env_Flower_Pitcher_01"], 2, 0.5, [0.6, 0.9]]],
		"near": [[BIG, 2, 0.7, [1.1, 1.6], 0.1], [P1, 1, 1.0, [1.0, 1.3], 0.15], [RED, 1, 0.4, [1.3, 1.7], 0.0], [BAN, 1, 1.5, [0.9, 1.2], 0.05],
			[["Env_Bush_Tropical_01"], 1, 0.5, [1.1, 1.6], 0.0], [P1, 1, 1.0, [0.9, 1.2], 0.3], [CLIFF, 0, 0.6, [0.6, 0.9]]],
		"mid": [[CARDS, 3, 4.0, [1.2, 1.6], 0.0], [CLIFF, 0, 0.35, [1.0, 1.4]],
			[BUSH, 2, 1.0, [1.2, 1.6], 0.0], [P1, 2, 0.8, [1.1, 1.4], 0.1]],
		"far": [[CARDS, 3, 6, [0.8, 1.2]], [["Env_Tree_Palm_01", "Env_Tree_Palm_03"], 3, 1, [1.1, 1.5]],
			[["Env_Tree_Pohutukawa_01", "Env_Tree_Pohutukawa_02"], 2, 1.2, [1.2, 1.6]]],
	},
	{ # lost ruins: darker, denser canopy, ruins among the roots
		"edge": [[FERN, 1, 5, [1.0, 1.6]], [GRASS, 1, 2, [0.9, 1.4]], [BAN, 1, 1.2, [0.8, 1.1], 0.3], [["Env_Ground_Cover_01", "Env_Ground_Cover_03"], 1, 2, [0.9, 1.4]],
			[ROCK_S, 0, 1.5, [0.3, 0.7]], [["Env_Flower_Pitcher_02"], 2, 0.6, [0.6, 1.0]]],
		"near": [[BIG, 2, 0.9, [1.2, 1.6], 0.1], [["Bld_Ruins_Column_01", "Bld_Ruins_Column_02"], 0, 1.4, [0.7, 1.0], 0.12],
			[["Env_Bush_Tropical_01"], 1, 0.5, [1.2, 1.7], 0.0], [["Env_Rock_Spike_01", "Env_Rock_Spike_02"], 0, 0.8, [0.6, 1.0]],
			[BAN, 1, 0.8, [0.9, 1.2], 0.0], [RED, 1, 0.5, [1.2, 1.6], 0.0]],
		"mid": [[CARDS, 3, 4.4, [1.2, 1.6], 0.0], [["Bld_Ruins_Column_03"], 0, 0.6, [0.9, 1.2]],
			[CLIFF, 0, 1.0, [1.0, 1.4]], [BUSH, 2, 1.0, [1.2, 1.6], 0.0]],
		"far": [[CARDS, 3, 8, [0.9, 1.3]], [["Env_Tree_Pohutukawa_01", "Env_Tree_Pohutukawa_02"], 2, 0.6, [1.0, 1.4]]],
	},
	{ # palm jungle: the forest with palms and banana mixed in, red trees, sandstone
		"edge": [[FERN, 1, 4, [1.0, 1.6]], [GRASS, 1, 3, [0.9, 1.5]], [BAN, 1, 1.6, [0.8, 1.1], 0.3],
			[["Env_Bush_Tropical_01"], 1, 0.5, [1.0, 1.5], 0.0], [ROCK_S, 0, 1.5, [0.35, 0.7]],
			[["Env_DriftWood_02", "Env_DriftWood_04"], 0, 0.8, [0.8, 1.1]], [["Env_Flowers_01", "Env_Flowers_02"], 2, 1, [0.8, 1.2]]],
		"near": [[["Env_Tree_Palm_01", "Env_Tree_Palm_03", "Env_Tree_Palm_04"], 1, 3, [1.0, 1.35], 0.3], [BIG, 2, 1.6, [1.1, 1.5], 0.1],
			[BAN, 1, 1.5, [0.9, 1.2], 0.05], [RED, 1, 0.4, [1.3, 1.7], 0.0], [CLIFF, 0, 0.5, [0.6, 0.9]]],
		"mid": [[CARDS, 3, 3.0, [1.2, 1.6], 0.0], [P1, 2, 2.0, [1.1, 1.5], 0.1], [CLIFF, 0, 0.35, [1.0, 1.4]]],
		"far": [[CARDS, 3, 5, [0.9, 1.3]], [["Env_Tree_Palm_01", "Env_Tree_Palm_03"], 3, 2, [1.2, 1.6]]],
	},
]

# models that cast shadows (big, close to the water)
const SHADOW := ["Env_Tree_Forest_022", "Env_Tree_Forest_032", "Env_Tree_Forest_012", "Env_Tree_Pohutukawa_041", "Env_Tree_Banana_011", "Env_Tree_Banana_031"]

static var _shaft: QuadMesh
static func shaft_mesh() -> QuadMesh:
	if _shaft == null:
		_shaft = QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sun_shaft.gdshader")
		_shaft.material = m
	return _shaft

# Landmarks: one now and then, on a bank: [model, LOD, scale, x from the water's edge, lean]
const LANDMARKS := [
	[["Env_Rock_Cliff_02", 0, 1.0, 9.0], ["Env_Rock_Spikes_01", 0, 0.8, 12.0], ["Env_Monolith_01", 0, 0.8, 8.0],
		["Prop_ShipWreck_02", 0, 0.8, 7.0]],
	[["Bld_Ruins_Archway_01", 0, 1.0, 6.5], ["Bld_Ruins_Archway_02", 0, 0.9, 8.0], ["Bld_Ruins_Wall_01", 0, 0.9, 6.0],
		["Env_Monolith_02", 0, 0.7, 16.0], ["Bld_Giant_Column_01", 0, 0.8, 11.0]],
	[["Env_Dock_01", 0, 1.0, 0.6], ["Veh_Outrigger_Canoe_01", 0, 1.0, 2.5], ["Env_Rock_Cliff_02", 0, 1.0, 9.0],
		["Env_Monolith_01", 0, 0.8, 8.0]],
]

var next_landmark := 60.0
var next_arch := 420.0
var next_far := 150.0

func reset() -> void:
	next_landmark = 60.0
	next_arch = 420.0
	next_far = 150.0

func zone_at(d: float) -> int:
	return r.biome_at(d) % 3

func _pick(groups: Array, rng: RandomNumberGenerator) -> Array:
	var total := 0.0
	for g in groups:
		total += g[2]
	var p := rng.randf() * total
	for g in groups:
		p -= g[2]
		if p <= 0.0:
			return g
	return groups[-1]

func _put(name: String, lod: int, d: float, x: float, y: float, spin: float, sc: float, lean := 0.0, side := 1, shadow := false) -> void:
	var m := Jungle.mesh(name, lod)
	var b := Basis(Vector3.UP, spin)
	if lean != 0.0:
		b = Basis(Vector3(0, 0, 1), side * lean) * b
	var key := name + str(lod)
	if shadow:
		r.batch.shadow_keys[key] = true
	var t := Transform3D(b.scaled(Vector3.ONE * sc), Vector3(x, y, -d))
	if SWAP_CARDS and lod < 3 and name in LOD_CARD:
		# detail close up, the 12-triangle card further away
		r.batch.tiers[key] = 1
		var fk := name + "3far"
		r.batch.tiers[fk] = 2
		r.batch.add_basis(fk, Jungle.mesh(name, 3), d, t.origin, t.basis)
	r.batch.add_basis(key, m, d, t.origin, t.basis)

func _layer(z: int, layer: String, d: float, side: int, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var g := _pick(SCENERY[z][layer], rng)
	var names: Array = g[0]
	var nm: String = names[rng.randi() % names.size()]
	var x: float = side * rng.randf_range(x0, x1)
	var sc: float = rng.randf_range(g[3][0], g[3][1])
	var lean: float = rng.randf_range(0.4, 1.0) * g[4] if g.size() > 4 else 0.0
	var dd := d + rng.randf_range(-2.0, 2.0)
	var y: float = r._bank_y(abs(x)) - 0.15 + r.level_at(dd)
	_put(nm, g[1], dd, x, y, rng.randf() * TAU, sc, lean, side)
	if layer == "near" and nm in BIG:
		# vines hanging from its canopy on the water's side
		for v in rng.randi_range(0, 1):
			var vn: String = "Env_Vines_04"
			var vx: float = x - side * rng.randf_range(0.5, 3.0) * sc
			_put(vn, 0, dd + rng.randf_range(-2.0, 2.0), vx, y + 7.5 * sc * rng.randf_range(0.85, 1.0), rng.randf() * TAU, rng.randf_range(0.8, 1.1))

## Scenery for one step down the river.
func decor(d: float, dens: int, rng: RandomNumberGenerator) -> void:
	var z := zone_at(d)
	var W: float = River.HALF_W
	for side in [-1, 1]:
		for k in dens:
			for i in 2:
				if rng.randf() < 0.55:
					_layer(z, "edge", d, side, W + 0.3, W + 2.6, rng)
			if rng.randf() < 0.6: # a little less dense (Keval, 9 Dec): was 0.75
				_layer(z, "near", d, side, W + 2.4, W + 8.5, rng)
			if rng.randf() < 0.48: # was 0.6
				_layer(z, "mid", d, side, W + 8.5, W + 18.0, rng)
			for i in 2:
				_layer(z, "far", d, side, W + 16.0, W + 38.0, rng)
	# overhang: a big tree right at the water, leaning in, its canopy over the edge of the river
	for s3 in [-1, 1]:
		if rng.randf() > 0.22: # was 0.28
			continue
		var nm: String = BIG[rng.randi() % BIG.size()]
		var x3: float = s3 * rng.randf_range(W + 1.4, W + 3.2)
		var dd3 := d + rng.randf_range(-2.0, 2.0)
		var y3: float = r._bank_y(abs(x3)) - 0.2 + r.level_at(dd3)
		var sc3 := rng.randf_range(1.25, 1.55)
		_put(nm, 2, dd3, x3, y3, rng.randf() * TAU, sc3, rng.randf_range(0.1, 0.2), s3, true)
		for v in rng.randi_range(1, 2):
			var vx: float = x3 - s3 * rng.randf_range(1.5, 4.5)
			var vn: String = "Env_Vines_03" if rng.randf() < 0.08 else "Env_Vines_04"
			_put(vn, 0, dd3 + rng.randf_range(-3.0, 3.0), vx, y3 + rng.randf_range(7.5, 10.0) * sc3 * 0.85, rng.randf() * TAU, rng.randf_range(0.9, 1.3))
	# sun shafts slanting down between the trees
	if rng.randf() < 0.15:
		var w := rng.randf_range(3.0, 6.0)
		var l := rng.randf_range(24.0, 34.0)
		var pos := Vector3(rng.randf_range(-W - 4.0, W + 4.0), r.level_at(d) + rng.randf_range(7.0, 10.0), -d)
		r.batch.add_basis("shaft", shaft_mesh(), d, pos, Basis.IDENTITY.scaled(Vector3(w, l, 1.0)))
	# rocks in the white water at the edges
	if rng.randf() < 0.35:
		var s := -1 if rng.randf() < 0.5 else 1
		_put(ROCK_S[rng.randi() % ROCK_S.size()], 0, d, s * rng.randf_range(W - 0.9, W - 0.1), -0.35 + r.level_at(d), rng.randf() * TAU, rng.randf_range(0.35, 0.6))
	if d >= next_landmark:
		next_landmark = d + rng.randf_range(70.0, 130.0)
		_landmark(z, d, rng)
	if d >= next_far:
		next_far = d + rng.randf_range(160.0, 260.0)
		_far_feature(z, d, rng)
	if d >= next_arch:
		next_arch = d + rng.randf_range(600.0, 900.0)
		if z == 0 and r.next_falls(d) - d > 30.0:
			# a natural stone arch over the whole river
			pass # the stone arch over the river read as a gate across the water (Keval): gone

func _landmark(z: int, d: float, rng: RandomNumberGenerator) -> void:
	var l: Array = LANDMARKS[z][rng.randi() % LANDMARKS[z].size()]
	var side := -1 if rng.randf() < 0.5 else 1
	var x: float = side * (River.HALF_W + l[3] + rng.randf_range(0.0, 2.0))
	var spin := rng.randf() * TAU
	if l[0] == "Env_Dock_01":
		# a jetty out of the bank, its torches and a flag
		spin = -side * PI * 0.5
		_put("Env_Dock_01", 0, d, side * (River.HALF_W + 0.2), -0.6 + r.level_at(d), spin, 1.0)
		_put("Env_Dock_Stairs_01", 0, d + 3.6, side * (River.HALF_W + 0.6), -0.6 + r.level_at(d), spin, 1.0)
		for k in [-1, 1]:
			_put("Prop_Tiki_Torch_02", 0, d + k * 2.2, side * (River.HALF_W + 2.6), r._bank_y(River.HALF_W + 2.6) + r.level_at(d), 0.0, 1.3)
		_put("Prop_PirateFlag_01", 0, d - 6.0, side * (River.HALF_W + 6.0), r._bank_y(River.HALF_W + 6.0) + r.level_at(d), side * PI * 0.5, 0.9)
		return
	_put(l[0], l[1], d, x, r._bank_y(abs(x)) - 0.3 + r.level_at(d), spin, l[2])

## Far scenery: a volcano or a cliff wall beyond the jungle.
func _far_feature(z: int, d: float, rng: RandomNumberGenerator) -> void:
	var side := -1 if rng.randf() < 0.5 else 1
	if z != 1 and rng.randf() < 0.55:
		_put("Env_Volcano_01", 0, d + 60.0, side * rng.randf_range(70.0, 95.0), 2.0 + r.level_at(d), rng.randf() * TAU, rng.randf_range(2.2, 3.0))
	else:
		_put("Env_Rock_Cliff_03", 0, d + 30.0, side * rng.randf_range(48.0, 60.0), 5.0 + r.level_at(d), rng.randf() * TAU, rng.randf_range(1.4, 2.0))

## Cliffs either side of a waterfall's lip, standing on the lower water.
func falls_feature(f: float, rng: RandomNumberGenerator) -> void:
	for side in [-1, 1]:
		_put("Env_Rock_Cliff_02", 0, f + 2.0, side * (River.HALF_W + 4.5), r.level_at(f + 6.0) - 0.5, rng.randf_range(-0.4, 0.4) + (PI if side < 0 else 0.0), 1.0)
		_put("Env_Rock_Spike_02", 0, f - 1.5, side * (River.HALF_W - 0.2), r.level_at(f - 2.0) - 0.4, rng.randf() * TAU, 0.7)

# ------------------------------------------------------------------ obstacles
static func _fit(name: String, lod: int, h: float, w: float) -> float:
	var a := Jungle.mesh(name, lod).get_aabb()
	return min(h / max(a.size.y, 0.01), w / max(max(a.size.x, a.size.z), 0.01))

## {mesh, y, spin (null = random)} for an obstacle in zone z.
static func obstacle(kind: String, z: int, v: int) -> Dictionary:
	match kind:
		"rock":
			if z == 2 and v % 3 == 0:
				var s := _fit("Prop_Barrel_01", 0, 1.1, 1.2)
				return {"key": "j_barrel", "mesh": Jungle.mesh("Prop_Barrel_01", 0, s), "y": -0.15}
			var nm: String = ["Env_Rock_01", "Env_Rock_02", "Env_Rock_03", "Env_Rock_Round_01"][v % 4]
			return {"key": "j_" + nm, "mesh": Jungle.mesh(nm, 0, _fit(nm, 0, 1.3, 2.1)), "y": -0.3}
		"boulder":
			# tall rock pillars: they must look too high to jump
			var nm: String = ["Env_Rock_Spike_01", "Env_Rock_Spike_02"][v % 2]
			var a := Jungle.mesh(nm, 0).get_aabb()
			return {"key": "j_" + nm, "mesh": Jungle.mesh(nm, 0, 3.4 / a.size.y), "y": -0.4}
		"log":
			var nm: String = ["Env_DriftWood_01", "Env_DriftWood_03", "Env_DriftWood_05"][v % 3]
			var a := Jungle.mesh(nm, 0).get_aabb()
			return {"key": "j_" + nm, "mesh": Jungle.mesh(nm, 0, 2.9 / a.size.x), "y": -0.2, "spin": 0.0}
		"bridge":
			return {"key": "j_bridge", "mesh": Jungle.mesh("Bld_RopeBridge_01", 0), "y": 2.35, "spin": PI * 0.5}
	return {}

## A jump ramp of bark planks with driftwood rails (the same size as RiverMeshes.ramp).
static var _ramp: ArrayMesh
static func ramp(width: float, length: float, height: float) -> ArrayMesh:
	if _ramp:
		return _ramp
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var quads := [
		# top (planks run across: the bark's stripes along x), sides, back
		[Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(hw, height, -length), Vector3(-hw, height, -length), Vector2(width * 0.35, length * 0.9)],
		[Vector3(-hw, -0.4, 0), Vector3(-hw, 0, 0), Vector3(-hw, height, -length), Vector3(-hw, -0.4, -length), Vector2(length * 0.35, 0.5)],
		[Vector3(hw, -0.4, -length), Vector3(hw, height, -length), Vector3(hw, 0, 0), Vector3(hw, -0.4, 0), Vector2(length * 0.35, 0.5)],
		[Vector3(-hw, -0.4, -length), Vector3(-hw, height, -length), Vector3(hw, height, -length), Vector3(hw, -0.4, -length), Vector2(width * 0.35, 0.6)],
	]
	for q in quads:
		var uv: Vector2 = q[4]
		var uvs := [Vector2(0, 0), Vector2(uv.x, 0), Vector2(uv.x, uv.y), Vector2(0, uv.y)]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_uv(uvs[i])
			st.add_vertex(q[i])
	st.generate_normals()
	var out := st.commit()
	out.surface_set_material(0, Jungle.material({"Albedo": "Palm_Bark_01"}))
	# driftwood rails along both sides, sloping with the ramp
	var log := Jungle.mesh("Env_DriftWood_02", 0)
	var a := log.get_aabb()
	var s := (length + 0.6) / a.size.x
	var slope := atan2(height, length)
	for side in [-1, 1]:
		var b := Basis(Vector3(1, 0, 0), slope) * Basis(Vector3.UP, PI * 0.5) * Basis.IDENTITY.scaled(Vector3(s, 0.7, 0.7))
		var t := Transform3D(b, Vector3(side * (hw + 0.05), height * 0.5 - 0.05, -length * 0.5))
		var st2 := SurfaceTool.new()
		st2.append_from(log, 0, t)
		st2.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, log.surface_get_material(0))
	_ramp = out
	return out
