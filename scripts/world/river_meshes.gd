class_name RiverMeshes
extends RefCounted
## Low-poly river props for Toot Run (flat shaded, vertex coloured, cached). Built on Meshes' helpers.

const STONE := Color(0.72, 0.68, 0.62)
const STONE_DARK := Color(0.58, 0.55, 0.52)
const MOSS := Color(0.38, 0.6, 0.25)
const BARK := Color(0.45, 0.28, 0.16)
const WOOD := Color(0.78, 0.55, 0.3)
const WOOD_DARK := Color(0.6, 0.4, 0.2)
const GRASS := Color(0.42, 0.72, 0.3)

static var _cache := {}

static func _done(key: String, st: SurfaceTool, mat_key := "vc") -> ArrayMesh:
	var m := Meshes._finish(st)
	m.surface_set_material(0, Meshes.mat(mat_key))
	_cache[key] = m
	return m

## Mid-river rock, radius ~1, height ~h. Mossy top.
static func rock(seed_v: int, h: float) -> ArrayMesh:
	var key := "rrock%d_%.1f" % [seed_v, h]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + seed_v
	var st := Meshes._begin()
	var rings := 4
	var segs := 8
	var pts := []
	for ri in rings + 1:
		var v := float(ri) / rings
		var phi := v * PI * 0.5
		var row := []
		for si in segs:
			var th := TAU * si / segs
			var rr := cos(phi) * (1.0 if ri < rings else 0.0)
			var p := Vector3(cos(th) * rr, -0.35 + sin(phi) * (h + 0.35), sin(th) * rr)
			if ri < rings:
				var j := rng.randf_range(-0.2, 0.2)
				p.x *= 1.0 + j
				p.z *= 1.0 + j
			row.append(p)
		pts.append(row)
	for ri in rings:
		for si in segs:
			var sj := (si + 1) % segs
			var col := STONE if (si + ri) % 2 == 0 else STONE_DARK
			if ri == rings - 1:
				col = MOSS if si % 3 != 0 else MOSS.darkened(0.15)
			Meshes._quad(st, pts[ri][si], pts[ri][sj], pts[ri + 1][sj], pts[ri + 1][si], col)
	return _done(key, st)

## Floating log across one lane (along x), sitting low in the water.
static func log_mesh(length: float) -> ArrayMesh:
	var key := "rlog%.1f" % length
	if _cache.has(key):
		return _cache[key]
	var st := Meshes._begin()
	var segs := 9
	var r := 0.42
	var hl := length * 0.5
	var ra := []
	var rb := []
	for i in segs:
		var a := TAU * i / segs
		var off := Vector3(0, sin(a) * r + 0.15, cos(a) * r)
		ra.append(Vector3(-hl, 0, 0) + off)
		rb.append(Vector3(hl, 0, 0) + off)
	for i in segs:
		var j := (i + 1) % segs
		var up: bool = (ra[i].y + ra[j].y) * 0.5 > r * 0.9 + 0.15
		Meshes._quad(st, ra[i], rb[i], rb[j], ra[j], MOSS if up and i % 3 == 0 else (BARK if i % 2 == 0 else BARK.darkened(0.15)))
	var end_col := Color(0.86, 0.68, 0.45)
	for i in segs:
		var j := (i + 1) % segs
		Meshes._tri(st, ra[j], ra[i], Vector3(-hl, 0.15, 0), end_col)
		Meshes._tri(st, rb[i], rb[j], Vector3(hl, 0.15, 0), end_col)
	Meshes._cone(st, Vector3(-hl * 0.3, r + 0.1, 0), 0.1, 0.6, 5, BARK)
	return _done(key, st)

## Wooden kicker on floats. Front lip at z=0 (y=0) rising to z=-length (y=height); width along x.
static func ramp(width: float, length: float, height: float) -> ArrayMesh:
	var key := "rramp%.1f_%.1f_%.1f" % [width, length, height]
	if _cache.has(key):
		return _cache[key]
	var st := Meshes._begin()
	var hw := width * 0.5
	var planks := 6
	for i in planks:
		var z0 := -length * float(i) / planks
		var z1 := -length * float(i + 1) / planks + 0.05
		var y0 := height * float(i) / planks
		var y1 := height * float(i + 1) / planks
		var col := WOOD if i % 2 == 0 else WOOD_DARK
		Meshes._quad(st, Vector3(-hw, y0, z0), Vector3(hw, y0, z0), Vector3(hw, y1, z1), Vector3(-hw, y1, z1), col)
	# sides and back
	Meshes._tri(st, Vector3(-hw, -0.3, 0), Vector3(-hw, height, -length), Vector3(-hw, -0.3, -length), WOOD_DARK.darkened(0.2))
	Meshes._tri(st, Vector3(hw, -0.3, 0), Vector3(hw, -0.3, -length), Vector3(hw, height, -length), WOOD_DARK.darkened(0.2))
	Meshes._quad(st, Vector3(-hw, -0.3, -length), Vector3(-hw, height, -length), Vector3(hw, height, -length), Vector3(hw, -0.3, -length), WOOD_DARK.darkened(0.3))
	# red/white stripe on the lip so it reads from far away
	for k in 4:
		var x0 := -hw + width * k / 4.0
		var x1 := -hw + width * (k + 1) / 4.0
		Meshes._quad(st, Vector3(x0, 0.0, 0.02), Vector3(x1, 0.0, 0.02), Vector3(x1, 0.12, -0.25), Vector3(x0, 0.12, -0.25),
			Color(0.95, 0.2, 0.2) if k % 2 == 0 else Color(1, 1, 1))
	# floats under the sides
	Meshes._frustum(st, Vector3(-hw + 0.2, -0.15, 0.2), 0.25, Vector3(-hw + 0.2, -0.15, -length - 0.2), 0.25, 6, Color(0.95, 0.5, 0.15))
	return _done(key, st)

## Can of toot beans (gas refill pickup).
static func beans() -> ArrayMesh:
	if _cache.has("beans"):
		return _cache["beans"]
	var st := Meshes._begin()
	Meshes._frustum(st, Vector3(0, -0.35, 0), 0.3, Vector3(0, 0.35, 0), 0.3, 10, Color(0.35, 0.85, 0.3))
	Meshes._frustum(st, Vector3(0, -0.1, 0), 0.305, Vector3(0, 0.12, 0), 0.305, 10, Color(1.0, 0.92, 0.4))
	Meshes._cone(st, Vector3(0, 0.35, 0), 0.3, 0.02, 10, Color(0.8, 0.82, 0.85))
	Meshes._cone(st, Vector3(0, -0.35, 0), 0.3, -0.02, 10, Color(0.7, 0.72, 0.75), 0.0, false)
	return _done("beans", st, "glow")

## Crocodile chasing from behind (faces -z, jaws open). ~3.6 m long.
static func croc() -> ArrayMesh:
	if _cache.has("croc"):
		return _cache["croc"]
	var st := Meshes._begin()
	var green := Color(0.3, 0.55, 0.25)
	var dark := Color(0.2, 0.4, 0.18)
	var belly := Color(0.85, 0.85, 0.55)
	# body: a squashed tube from tail (+z) to head (-z)
	Meshes._frustum(st, Vector3(0, 0.0, 2.2), 0.12, Vector3(0, 0.15, 1.0), 0.55, 8, dark)
	Meshes._frustum(st, Vector3(0, 0.15, 1.0), 0.55, Vector3(0, 0.2, -0.4), 0.6, 8, green)
	Meshes._frustum(st, Vector3(0, 0.2, -0.4), 0.6, Vector3(0, 0.25, -0.9), 0.45, 8, green)
	# eyes on top
	Meshes._sphere(st, Vector3(-0.25, 0.65, -0.85), 0.16, Color(1, 1, 0.85), 3, 6)
	Meshes._sphere(st, Vector3(0.25, 0.65, -0.85), 0.16, Color(1, 1, 0.85), 3, 6)
	Meshes._sphere(st, Vector3(-0.25, 0.68, -0.98), 0.07, Color(0.05, 0.05, 0.05), 2, 4)
	Meshes._sphere(st, Vector3(0.25, 0.68, -0.98), 0.07, Color(0.05, 0.05, 0.05), 2, 4)
	# jaws: upper tilted up, lower flat
	var up0 := Vector3(0, 0.45, -0.9)
	var lo0 := Vector3(0, 0.05, -0.9)
	var w := 0.38
	var upper_tip := Vector3(0, 0.72, -2.0)
	var lower_tip := Vector3(0, 0.0, -2.1)
	Meshes._quad(st, up0 + Vector3(-w, 0, 0), up0 + Vector3(w, 0, 0), upper_tip + Vector3(0.18, 0, 0), upper_tip + Vector3(-0.18, 0, 0), green)
	Meshes._quad(st, up0 + Vector3(w, -0.12, 0), up0 + Vector3(-w, -0.12, 0), upper_tip + Vector3(-0.18, -0.1, 0), upper_tip + Vector3(0.18, -0.1, 0), Color(0.9, 0.35, 0.4))
	Meshes._quad(st, lo0 + Vector3(-w, 0.1, 0), lo0 + Vector3(w, 0.1, 0), lower_tip + Vector3(0.18, 0.08, 0), lower_tip + Vector3(-0.18, 0.08, 0), Color(0.9, 0.35, 0.4))
	Meshes._quad(st, lo0 + Vector3(w, -0.05, 0), lo0 + Vector3(-w, -0.05, 0), lower_tip + Vector3(-0.18, -0.02, 0), lower_tip + Vector3(0.18, -0.02, 0), belly)
	# teeth
	for i in 5:
		var t := 0.15 + i * 0.2
		var pu := up0.lerp(upper_tip, t)
		var pl := lo0.lerp(lower_tip, t)
		for s in [-1, 1]:
			var ww: float = lerp(w, 0.18, t) * s
			Meshes._cone(st, pu + Vector3(ww * 0.9, -0.12, 0), 0.06, -0.18, 4, Color(1, 1, 0.95), 0.0, false)
			Meshes._cone(st, pl + Vector3(ww * 0.9, 0.1, 0), 0.06, 0.16, 4, Color(1, 1, 0.95), 0.0, false)
	# back ridges
	for i in 6:
		Meshes._cone(st, Vector3(0, 0.62 - i * 0.05, -0.3 + i * 0.42), 0.12, 0.25, 4, dark)
	return _done("croc", st)

## Bush for the banks.
static func bush(seed_v: int) -> ArrayMesh:
	var key := "bush%d" % seed_v
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed_v
	var st := Meshes._begin()
	for i in 3:
		var c := Vector3(rng.randf_range(-0.5, 0.5), 0.5 + rng.randf() * 0.3, rng.randf_range(-0.5, 0.5))
		Meshes._sphere(st, c, rng.randf_range(0.55, 0.85), GRASS.darkened(rng.randf_range(0.0, 0.3)), 4, 7)
	return _done(key, st)
