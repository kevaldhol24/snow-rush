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

const PALETTES := {
	"grey": [Color(0.72, 0.68, 0.62), Color(0.58, 0.55, 0.52), Color(0.38, 0.6, 0.25)],
	"red": [Color(0.86, 0.5, 0.32), Color(0.72, 0.38, 0.24), Color(0.93, 0.7, 0.45)],
	"jungle": [Color(0.5, 0.52, 0.48), Color(0.38, 0.4, 0.38), Color(0.25, 0.55, 0.2)],
}

## Mid-river rock, radius ~1, height ~h. Mossy (or sun-bleached) top. pal: grey / red / jungle.
static func rock(seed_v: int, h: float, pal := "grey") -> ArrayMesh:
	var key := "rrock%d_%.1f_%s" % [seed_v, h, pal]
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
			var pc: Array = PALETTES[pal]
			var col: Color = pc[0] if (si + ri) % 2 == 0 else pc[1]
			if ri == rings - 1:
				col = pc[2] if si % 3 != 0 else pc[2].darkened(0.15)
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

## Chili pepper (fire dash): a curved red pod, stem up. ~1 m tall.
static func chili() -> ArrayMesh:
	if _cache.has("chili"):
		return _cache["chili"]
	var st := Meshes._begin()
	var red := Color(0.95, 0.16, 0.08)
	# (centre, radius) from the tip up to the shoulder: the pod curls at the bottom
	var pts := [[Vector3(0.28, -0.5, 0), 0.02], [Vector3(0.14, -0.36, 0), 0.1], [Vector3(0.03, -0.16, 0), 0.17],
		[Vector3(-0.02, 0.06, 0), 0.22], [Vector3(0.0, 0.24, 0), 0.24], [Vector3(0.02, 0.34, 0), 0.2]]
	for i in pts.size() - 1:
		Meshes._frustum(st, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], 9, red if i % 2 == 0 else red.darkened(0.08))
	Meshes._cone(st, Vector3(0.02, 0.34, 0), 0.2, 0.06, 9, Color(0.3, 0.62, 0.18)) # calyx
	Meshes._frustum(st, Vector3(0.02, 0.38, 0), 0.05, Vector3(-0.08, 0.56, 0), 0.035, 6, Color(0.3, 0.55, 0.16)) # stem
	return _done("chili", st)

## Cabbage (toot shield): a round green head with looser outer leaves. ~0.9 m.
static func cabbage() -> ArrayMesh:
	if _cache.has("cabbage"):
		return _cache["cabbage"]
	var st := Meshes._begin()
	Meshes._sphere(st, Vector3(0, 0.0, 0), 0.36, Color(0.62, 0.86, 0.4), 5, 9)
	for i in 5:
		var a := TAU * i / 5.0
		var c := Vector3(cos(a) * 0.14, -0.08, sin(a) * 0.14)
		Meshes._sphere(st, c, 0.3, Color(0.36, 0.7, 0.26) if i % 2 == 0 else Color(0.3, 0.62, 0.22), 3, 7)
	return _done("cabbage", st)

## Soda can (fizzy double jump). ~0.85 m tall.
static func soda() -> ArrayMesh:
	if _cache.has("soda"):
		return _cache["soda"]
	var st := Meshes._begin()
	var can := Color(0.15, 0.75, 0.95)
	var silver := Color(0.85, 0.88, 0.92)
	Meshes._cone(st, Vector3(0, -0.36, 0), 0.24, -0.04, 12, silver, 0.0, false)
	Meshes._frustum(st, Vector3(0, -0.36, 0), 0.24, Vector3(0, -0.3, 0), 0.26, 12, silver)
	Meshes._frustum(st, Vector3(0, -0.3, 0), 0.26, Vector3(0, -0.05, 0), 0.26, 12, can)
	Meshes._frustum(st, Vector3(0, -0.05, 0), 0.26, Vector3(0, 0.08, 0), 0.26, 12, Color(1.0, 0.95, 0.9)) # label band
	Meshes._frustum(st, Vector3(0, 0.08, 0), 0.26, Vector3(0, 0.3, 0), 0.26, 12, can)
	Meshes._frustum(st, Vector3(0, 0.3, 0), 0.26, Vector3(0, 0.38, 0), 0.2, 12, silver)
	Meshes._cone(st, Vector3(0, 0.38, 0), 0.2, 0.0, 12, silver.darkened(0.1), 0.0, false)
	Meshes._box(st, Vector3(-0.04, 0.38, -0.1), Vector3(0.04, 0.41, 0.06), silver.darkened(0.2)) # tab
	return _done("soda", st)

## Reward chest at each waterfall checkpoint: wood, gold bands and lock. ~1.1 m wide.
static func chest() -> ArrayMesh:
	if _cache.has("chest"):
		return _cache["chest"]
	var st := Meshes._begin()
	var wood := Color(0.62, 0.36, 0.16)
	var gold := Color(1.0, 0.8, 0.2)
	Meshes._box(st, Vector3(-0.55, -0.35, -0.38), Vector3(0.55, 0.15, 0.38), wood)
	Meshes._box(st, Vector3(-0.57, 0.15, -0.4), Vector3(0.57, 0.42, 0.4), wood.lightened(0.08)) # lid
	for x in [-0.4, 0.4]:
		Meshes._box(st, Vector3(x - 0.06, -0.36, -0.41), Vector3(x + 0.06, 0.43, 0.41), gold) # bands
	Meshes._box(st, Vector3(-0.1, -0.02, 0.39), Vector3(0.1, 0.22, 0.45), gold) # lock
	return _done("chest", st)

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
	Meshes._sphere(st, Vector3(-0.28, 0.72, -0.8), 0.22, Color(1, 0.95, 0.4), 3, 7)
	Meshes._sphere(st, Vector3(0.28, 0.72, -0.8), 0.22, Color(1, 0.95, 0.4), 3, 7)
	Meshes._sphere(st, Vector3(-0.28, 0.76, -0.98), 0.09, Color(0.05, 0.05, 0.05), 2, 5)
	Meshes._sphere(st, Vector3(0.28, 0.76, -0.98), 0.09, Color(0.05, 0.05, 0.05), 2, 5)
	# jaws: upper tilted up, lower flat
	var up0 := Vector3(0, 0.45, -0.9)
	var lo0 := Vector3(0, 0.05, -0.9)
	var w := 0.38
	var upper_tip := Vector3(0, 0.5, -2.0)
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

## Tall layered sandstone pillar for Red Canyon (stacked, stepped blocks). ~h tall.
static func mesa(seed_v: int, h: float) -> ArrayMesh:
	var key := "mesa%d_%.0f" % [seed_v, h]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + seed_v
	var st := Meshes._begin()
	var y := -1.0
	var r := rng.randf_range(3.0, 4.2)
	var bands := [Color(0.86, 0.48, 0.3), Color(0.78, 0.4, 0.25), Color(0.93, 0.62, 0.4), Color(0.7, 0.34, 0.22)]
	var layers := 4 + rng.randi() % 3
	for i in layers:
		var lh := h / layers * rng.randf_range(0.8, 1.2)
		var r1 := r * rng.randf_range(0.82, 0.98)
		Meshes._frustum(st, Vector3(0, y, 0), r, Vector3(0, y + lh, 0), r1, 7, bands[i % bands.size()], i * 0.3)
		# a ledge between layers
		y += lh
		r = r1 * rng.randf_range(0.92, 1.08)
	Meshes._cone(st, Vector3(0, y, 0), r, 0.25, 7, Color(0.95, 0.72, 0.48))
	return _done(key, st)

static func cactus(seed_v: int) -> ArrayMesh:
	var key := "cactus%d" % seed_v
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 800 + seed_v
	var st := Meshes._begin()
	var g := Color(0.35, 0.62, 0.3)
	var h := rng.randf_range(2.2, 3.4)
	Meshes._frustum(st, Vector3(0, -0.2, 0), 0.32, Vector3(0, h, 0), 0.3, 7, g)
	Meshes._sphere(st, Vector3(0, h, 0), 0.3, g, 3, 7)
	for s in [-1, 1]:
		if rng.randf() < 0.8:
			var ay := rng.randf_range(0.9, h - 0.6)
			var ax: float = 0.75 * s
			Meshes._frustum(st, Vector3(0, ay, 0), 0.2, Vector3(ax, ay, 0), 0.2, 6, g.darkened(0.08))
			Meshes._frustum(st, Vector3(ax, ay - 0.1, 0), 0.21, Vector3(ax, ay + 1.0, 0), 0.19, 6, g.darkened(0.08))
			Meshes._sphere(st, Vector3(ax, ay + 1.0, 0), 0.19, g, 3, 6)
	if rng.randf() < 0.5:
		Meshes._sphere(st, Vector3(0, h + 0.3, 0), 0.12, Color(1.0, 0.45, 0.6), 2, 5)
	return _done(key, st)

static func palm(seed_v: int) -> ArrayMesh:
	var key := "palm%d" % seed_v
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 850 + seed_v
	var st := Meshes._begin()
	var lean := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
	var h := rng.randf_range(5.0, 7.0)
	var segs := 6
	var prev := Vector3(0, -0.3, 0)
	for i in segs:
		var t := float(i + 1) / segs
		var p := Vector3(lean.x * t * t * h * 0.35, t * h, lean.z * t * t * h * 0.35)
		var col := Color(0.6, 0.45, 0.3) if i % 2 == 0 else Color(0.5, 0.37, 0.24)
		Meshes._frustum(st, prev, 0.3 - 0.03 * i, p, 0.27 - 0.03 * i, 6, col)
		prev = p
	var top := prev
	var leaves := 7
	for i in leaves:
		var a := TAU * i / leaves + rng.randf() * 0.3
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP).normalized() * 0.45
		var mid := top + dir * 1.6 + Vector3(0, 0.35, 0)
		var tip := top + dir * 3.0 + Vector3(0, -0.9, 0)
		var lc := Color(0.25, 0.62, 0.22) if i % 2 == 0 else Color(0.32, 0.72, 0.28)
		Meshes._tri(st, top, mid + side, mid - side, lc)
		Meshes._tri(st, top, mid - side, mid + side, lc.darkened(0.25))
		Meshes._tri(st, mid + side, tip, mid - side, lc)
		Meshes._tri(st, mid - side, tip, mid + side, lc.darkened(0.25))
	Meshes._sphere(st, top + Vector3(0, -0.2, 0), 0.35, Color(0.45, 0.3, 0.15), 3, 6)
	return _done(key, st)

## Big jungle fern / leafy plant.
static func fern(seed_v: int) -> ArrayMesh:
	var key := "fern%d" % seed_v
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 880 + seed_v
	var st := Meshes._begin()
	var n := 9
	for i in n:
		var a := TAU * i / n + rng.randf() * 0.4
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP).normalized() * 0.35
		var len := rng.randf_range(1.6, 2.4)
		var mid := dir * len * 0.5 + Vector3(0, len * 0.55, 0)
		var tip := dir * len + Vector3(0, len * 0.25, 0)
		var lc := Color(0.2, 0.5, 0.18).lightened(rng.randf() * 0.2)
		Meshes._tri(st, Vector3.ZERO, mid + side, mid - side, lc)
		Meshes._tri(st, Vector3.ZERO, mid - side, mid + side, lc.darkened(0.25))
		Meshes._tri(st, mid + side, tip, mid - side, lc)
		Meshes._tri(st, mid - side, tip, mid + side, lc.darkened(0.25))
	return _done(key, st)

## Fallen tree reaching from a bank over the water, at duck height. Root end at x=0, reaching +x for `reach` m.
## Its underside sits at y = 1.15.
static func trunk(reach: float, pal := "grey") -> ArrayMesh:
	var key := "trunk%.1f%s" % [reach, pal]
	if _cache.has(key):
		return _cache[key]
	var st := Meshes._begin()
	var bark := BARK if pal != "red" else Color(0.55, 0.42, 0.3)
	Meshes._frustum(st, Vector3(-1.0, 1.45, 0), 0.45, Vector3(reach, 1.5, 0), 0.32, 8, bark)
	Meshes._frustum(st, Vector3(-2.2, 0.2, 0), 0.6, Vector3(-1.0, 1.45, 0), 0.45, 8, bark.darkened(0.1))
	# roots on the bank
	for i in 4:
		var a := TAU * i / 4.0
		Meshes._frustum(st, Vector3(-2.2, 0.2, 0), 0.25, Vector3(-2.2 - 0.9, -0.3 + 0.4 * sin(a), 0.9 * cos(a)), 0.1, 5, bark.darkened(0.2))
	# leafy end
	var leaf := Color(0.3, 0.6, 0.24) if pal != "red" else Color(0.55, 0.6, 0.3)
	Meshes._sphere(st, Vector3(reach + 0.3, 1.75, 0), 0.9, leaf, 4, 7)
	Meshes._sphere(st, Vector3(reach - 0.8, 2.0, 0.4), 0.7, leaf.darkened(0.1), 4, 7)
	# a hanging vine to read the height
	Meshes._frustum(st, Vector3(reach * 0.5, 1.2, 0), 0.05, Vector3(reach * 0.5, 0.9, 0), 0.04, 4, leaf)
	return _done(key, st)

## Footbridge across the whole river. Deck underside at y = 1.15, spans x = -w/2..w/2, posts on the banks.
static func bridge(w: float) -> ArrayMesh:
	var key := "bridge%.1f" % w
	if _cache.has(key):
		return _cache[key]
	var st := Meshes._begin()
	var hw := w * 0.5
	var planks := int(w / 0.6)
	for i in planks:
		var x0 := -hw + i * w / planks
		var x1 := x0 + w / planks - 0.06
		var col := WOOD if i % 2 == 0 else WOOD_DARK
		Meshes._box(st, Vector3(x0, 1.15, -1.0), Vector3(x1, 1.38, 1.0), col)
	# beams + rails
	for z in [-1.05, 1.05]:
		Meshes._box(st, Vector3(-hw, 1.05, z - 0.1), Vector3(hw, 1.2, z + 0.1), WOOD_DARK.darkened(0.2))
		Meshes._box(st, Vector3(-hw, 2.1, z - 0.06), Vector3(hw, 2.2, z + 0.06), WOOD_DARK)
		var posts := int(w / 2.4)
		for i in posts + 1:
			var x := -hw + i * w / posts
			Meshes._box(st, Vector3(x - 0.07, 1.38, z - 0.07), Vector3(x + 0.07, 2.15, z + 0.07), WOOD_DARK)
	# bank piers
	for s in [-1, 1]:
		Meshes._box(st, Vector3(s * hw - 0.6, -0.6, -1.3), Vector3(s * hw + 0.6, 1.15, 1.3), Color(0.55, 0.53, 0.5))
	# red/white warning flags hanging under the middle so it reads at speed
	for i in 7:
		var x := -hw * 0.6 + i * hw * 1.2 / 6.0
		var c := Color(0.95, 0.25, 0.2) if i % 2 == 0 else Color(1, 1, 1)
		Meshes._tri(st, Vector3(x - 0.25, 1.12, 1.0), Vector3(x + 0.25, 1.12, 1.0), Vector3(x, 0.72, 1.0), c)
		Meshes._tri(st, Vector3(x + 0.25, 1.12, 1.0), Vector3(x - 0.25, 1.12, 1.0), Vector3(x, 0.72, 1.0), c)
	return _done(key, st)

## Boulders flanking a waterfall's lip (one side; mirror with scale.x = -1). Spans x 0..4 outward.
static func lip_rocks(pal := "grey") -> ArrayMesh:
	var key := "lip%s" % pal
	if _cache.has(key):
		return _cache[key]
	var st := Meshes._begin()
	var pc: Array = PALETTES[pal]
	var rng := RandomNumberGenerator.new()
	rng.seed = 990
	for i in 5:
		var c := Vector3(rng.randf_range(0.3, 4.0), rng.randf_range(-1.5, 0.8), rng.randf_range(-2.5, 1.5))
		Meshes._sphere(st, c, rng.randf_range(1.2, 2.2), pc[i % 2], 4, 7)
	return _done(key, st)

## Distant rolling hills: three silhouette bands round the horizon, coloured by the fog in the shader (flat material).
static func hills() -> ArrayMesh:
	if _cache.has("hills"):
		return _cache["hills"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var segs := 96
	for band in 3:
		var r := 330.0 + band * 70.0
		var shade := 1.0 - band * 0.18
		var hs := []
		for i in segs:
			hs.append(rng.randf_range(10.0, 34.0) + 18.0 * sin(i * 0.4 + band) + 10.0 * sin(i * 0.13 + band * 2.0))
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var p0 := Vector3(sin(a0) * r, -40.0, cos(a0) * r)
			var p1 := Vector3(sin(a1) * r, -40.0, cos(a1) * r)
			var q0 := Vector3(p0.x, hs[i], p0.z)
			var q1 := Vector3(p1.x, hs[(i + 1) % segs], p1.z)
			var c := Color(shade, shade, shade)
			for v in [p0, q0, q1, p0, q1, p1]:
				st.set_color(c)
				st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/hills.gdshader")
	m.surface_set_material(0, sm)
	_cache["hills"] = m
	return m
