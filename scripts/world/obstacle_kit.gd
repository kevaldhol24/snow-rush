class_name ObstacleKit
extends RefCounted
## The jungle obstacles' models, each fitted to its footprint so what you see is what hits you:
## - one lane: at most FOOT wide (lanes are 2.8 m), never turned so it pokes into the next lane;
## - two lanes (the wreck): exactly those lanes; a gate: walls over its blocked lanes, arches over the open ones.
## The hit areas (River.KINDS / River._obstacle's spans) use the same numbers.
## Obstacles get the camera key light (jungle shader `hero_shade`), so they read against the water.

const FOOT := 2.3 # width of a one-lane obstacle
const LIT := 0.75 # key light strength on obstacles (the hero has 1)

static var _cache := {}
static var _mats := {}

## A copy of `m` whose materials have the key light on.
static func lit(m: Mesh, key: String) -> ArrayMesh:
	if _cache.has("lit:" + key):
		return _cache["lit:" + key]
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(m, s, Transform3D.IDENTITY)
		st.commit(out)
		var mat := m.surface_get_material(s)
		if mat is ShaderMaterial:
			if not _mats.has(mat):
				var c := (mat as ShaderMaterial).duplicate() as ShaderMaterial
				c.set_shader_parameter("hero_shade", LIT)
				_mats[mat] = c
			mat = _mats[mat]
		out.surface_set_material(out.get_surface_count() - 1, mat)
	_cache["lit:" + key] = out
	return out

## The scale that fits a pack model inside w (across) × h (up) × d (along the river).
static func fit(name: String, w: float, h: float, d := 99.0) -> float:
	var a := Jungle.mesh(name, 0).get_aabb()
	return min(min(w / max(a.size.x, 0.01), h / max(a.size.y, 0.01)), d / max(a.size.z, 0.01))

## A pack model, fitted and lit, centred on x/z with its base at y = 0. Returns {key, mesh}.
static func fitted(name: String, w: float, h: float, d := 99.0, yaw := 0.0) -> Dictionary:
	var key := "%s_%.2f_%.2f_%.2f_%.2f" % [name, w, h, d, yaw]
	if not _cache.has(key):
		var src := Jungle.mesh(name, 0)
		var a := src.get_aabb()
		var b := Basis(Vector3.UP, yaw)
		var rot: AABB = Transform3D(b, Vector3.ZERO) * a # the turned box (yaw 0 or PI keeps the footprint)
		var s: float = min(min(w / max(rot.size.x, 0.01), h / max(rot.size.y, 0.01)), d / max(rot.size.z, 0.01))
		var c := rot.get_center() * s
		var xf := Transform3D(b.scaled(Vector3.ONE * s), Vector3(-c.x, -rot.position.y * s, -c.z))
		var out := ArrayMesh.new()
		for i in src.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(src, i, xf)
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(i))
		_cache[key] = lit(out, key)
	return {"key": "ok_" + key, "mesh": _cache[key]}

## Several fitted pieces merged into one mesh: [[name, scale, Transform3D]] (scale applied first).
static func merged(key: String, parts: Array) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var out := ArrayMesh.new()
	for p in parts:
		var src := Jungle.mesh(p[0], 0)
		var xf: Transform3D = p[2] * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(p[1])), Vector3.ZERO)
		for i in src.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(src, i, xf)
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(i))
	var l := lit(out, key)
	_cache[key] = l
	return l

# ------------------------------------------------------------------ the set
## Jump: a low rock (under 1.1 m), lane-wide.
static func rock(v: int) -> Dictionary:
	var nm: String = ["Env_Rock_01", "Env_Rock_02", "Env_Rock_03", "Env_Rock_Round_01"][v % 4]
	var r := fitted(nm, FOOT, 1.15, 2.2, PI * (v % 2))
	r["y"] = -0.25
	return r

## Swerve: a rock spike, or (in ruins) a stone column: too tall to jump.
static func pillar(v: int, ruins: bool) -> Dictionary:
	var r: Dictionary
	if ruins:
		r = fitted(["Bld_Ruins_Column_01", "Bld_Ruins_Column_02"][v % 2], 1.9, 6.0, 2.0)
		r["y"] = -0.4
	else:
		r = fitted(["Env_Rock_Spike_01", "Env_Rock_Spike_02"][v % 2], FOOT, 3.5, 2.4)
		r["y"] = -0.4
	return r

## Jump: driftwood lying across the lane.
static func driftwood(v: int) -> Dictionary:
	var r := fitted(["Env_DriftWood_01", "Env_DriftWood_03", "Env_DriftWood_05"][v % 3], FOOT, 0.9, 1.2)
	r["y"] = -0.15
	return r

## Jump: barrels bobbing together, lane-wide.
static func barrels(v: int) -> Dictionary:
	var key := "barrels%d" % (v % 2)
	if not _cache.has(key):
		var src := JungleObs.barrels(v)
		var a := src.get_aabb()
		var s: float = min(FOOT / max(a.size.x, 0.01), 1.25 / max(a.size.y, 0.01))
		var c := a.get_center() * s
		var out := ArrayMesh.new()
		for i in src.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(src, i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), Vector3(-c.x, -a.position.y * s, -c.z)))
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(i))
		_cache[key] = lit(out, key)
	return {"key": "ok_" + key, "mesh": _cache[key], "y": -0.25}

## Long swerve (like a train): a crumbling ruin wall running along one lane, ~5.4 m long, too tall to jump.
static func ruin_wall(v: int) -> Dictionary:
	var r := fitted("Bld_Ruins_Wall_02", FOOT, 3.2, 5.4, PI * 0.5 + PI * (v % 2))
	r["y"] = -0.4
	return r

## Long swerve over two lanes: a wrecked ship lying along the river.
static func wreck(v: int) -> Dictionary:
	var r := fitted(["Prop_ShipWreck_02", "Prop_ShipWreck_01"][v % 2], 2.0 * 2.8 - 0.5, 4.6, 8.0)
	r["y"] = -1.3 # settled on the bed
	return r

## A ruin wall across the whole river (bank to bank), with an arch over each open lane ("." in pattern,
## "#" = walled), like a tunnel mouth. Walls stack two courses high to match the arches.
const GATE_S := 0.42 # ruin pieces' scale: an arch opening of ~2.5 m
static func gate(pattern: String) -> Dictionary:
	var key := "gate_" + pattern
	if not _cache.has(key):
		var parts := []
		var arch_y := 0.0
		var wall := Jungle.mesh("Bld_Ruins_Wall_01", 0).get_aabb()
		var arch := Jungle.mesh("Bld_Ruins_Archway_02", 0).get_aabb()
		var ws: float = 2.9 / wall.size.x # one lane wide, a hair over so neighbours meet
		var wh: float = wall.size.y * ws
		var ah: float = arch.size.y * GATE_S
		for l in 3:
			var x := (l - 1) * 2.8
			if pattern[l] == ".":
				parts.append(["Bld_Ruins_Archway_02", GATE_S, Transform3D(Basis.IDENTITY, Vector3(x - arch.get_center().x * GATE_S, arch_y - arch.position.y * GATE_S, -arch.get_center().z * GATE_S))])
			else:
				var courses := int(ceil(ah / wh))
				for k in courses:
					var flip := Basis(Vector3.UP, PI * ((l + k) % 2))
					parts.append(["Bld_Ruins_Wall_01", ws, Transform3D(flip, Vector3(x, k * wh * 0.97, 0.0))])
		# on to the banks
		for side in [-1, 1]:
			for k in 2:
				parts.append(["Bld_Ruins_Wall_01", ws * 1.2, Transform3D(Basis(Vector3.UP, PI * k), Vector3(side * (4.2 + 2.9 * 1.2 * 0.5 + k * 2.9), k * 0.5, 0.0))])
		_cache[key] = merged(key, parts)
	return {"key": "ok_" + key, "mesh": _cache[key], "y": -0.3}

## Dive: a whole canopy tree fallen across the river: root plate on one bank, crown on the other, the trunk
## spanning the water at the bridge's height (bottom 1.1, top 2.2). Stretched along the trunk so the crown lands
## on the far bank. side = 1: roots on the left. Node y = the trunk's axis.
const TREE_Y := 1.65
static func fallen_tree(v: int) -> Dictionary:
	var side := 1.0 if v % 2 == 0 else -1.0
	var nm := "Env_Tree_Forest_01"
	var key := "fallen_%d" % int(side)
	if not _cache.has(key):
		var src := Jungle.mesh(nm, 1)
		var a := src.get_aabb()
		var crown := 7.9 - a.position.y # roots to where the crown starts (Forest_01)
		var base_x := 9.0 # roots this far out on the bank
		var L := (base_x + 7.5) / crown # stretch: the crown starts past the far bank
		var T := 0.9 # trunk ~1 m thick over the water
		# tree up (y) -> across the river; tree x -> up; tree z -> along the river (det > 0 both ways)
		var b := Basis(Vector3(0, T, 0), Vector3(side * L, 0, 0), Vector3(0, 0, -side * T))
		var xf := Transform3D(b, Vector3(-side * (base_x + L * a.position.y), 0.0, 0.0))
		var out := ArrayMesh.new()
		for i in src.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(src, i, xf)
			st.commit(out)
			var mat := src.surface_get_material(i)
			if mat is ShaderMaterial and int(mat.get_shader_parameter("mode")) == 1:
				mat = mat.duplicate() # the bark reads near black against the water: lift it
				var t: Color = mat.get_shader_parameter("trunk_tint") if mat.get_shader_parameter("trunk_tint") != null else Color.WHITE
				mat.set_shader_parameter("trunk_tint", Color(t.r * 1.7, t.g * 1.6, t.b * 1.5, t.a))
			out.surface_set_material(out.get_surface_count() - 1, mat)
		_cache[key] = lit(out, key)
	return {"key": "ok_" + key, "mesh": _cache[key], "y": TREE_Y}
