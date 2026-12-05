class_name LowPolyStyle
extends RefCounted
## The raft and the animals in the jungle pack's style: low-poly and faceted (one flat colour per face, no
## outlines), lit like the jungle (the jungle shader, vertex-colour mode).

static var _mat: ShaderMaterial

## The material: the jungle shader taking each face's vertex colour.
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/jungle.gdshader")
		_mat.set_shader_parameter("mode", 4)
		_mat.set_shader_parameter("saturation", 1.0)
		_mat.set_shader_parameter("tint", Color(1.12, 1.12, 1.12))
	return _mat

## A simpler version of `mesh` (about `ratio` of its triangles, via meshoptimizer), flat-shaded, colours kept.
static func simplify(mesh: Mesh, ratio: float) -> ArrayMesh:
	var out_tris := [] # [a, b, c, ca, cb, cc]
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] else PackedVector3Array()
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] else PackedColorArray()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(verts.size()))
		var best := idx
		if ratio < 0.99 and idx.size() > 300:
			var im := ImporterMesh.new()
			var a2 := []
			a2.resize(Mesh.ARRAY_MAX)
			a2[Mesh.ARRAY_VERTEX] = verts
			a2[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
			if cols.size():
				a2[Mesh.ARRAY_COLOR] = cols
			a2[Mesh.ARRAY_INDEX] = idx
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a2)
			im.generate_lods(25.0, 60.0, [])
			# the optimiser may add vertices: use its arrays from here on
			var a3 := im.get_surface_arrays(0)
			verts = a3[Mesh.ARRAY_VERTEX]
			if a3[Mesh.ARRAY_COLOR]:
				cols = a3[Mesh.ARRAY_COLOR]
			if a3[Mesh.ARRAY_NORMAL]:
				norms = a3[Mesh.ARRAY_NORMAL]
			best = a3[Mesh.ARRAY_INDEX]
			var want := idx.size() * ratio
			for l in im.get_surface_lod_count(0):
				var li: PackedInt32Array = im.get_surface_lod_indices(0, l)
				if abs(li.size() - want) < abs(best.size() - want):
					best = li
		for t in range(0, best.size() - 2, 3):
			var c := [Color.WHITE, Color.WHITE, Color.WHITE]
			if cols.size():
				c = [cols[best[t]], cols[best[t + 1]], cols[best[t + 2]]]
			var ref := Vector3.ZERO
			if norms.size():
				ref = norms[best[t]] + norms[best[t + 1]] + norms[best[t + 2]]
			out_tris.append([verts[best[t]], verts[best[t + 1]], verts[best[t + 2]], c, ref])
	return flat(out_tris)

## Triangles [a, b, c, [ca, cb, cc]] → a flat-shaded mesh, each face one colour (the average of its corners).
static func flat(tris: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		if t.size() > 4 and n.dot(t[4]) < 0.0:
			# face the way the model says is out
			n = -n
			var tmp := b
			b = c
			c = tmp
		var cs: Array = t[3]
		var col: Color = (cs[0] + cs[1] + cs[2]) / 3.0
		col.a = 1.0
		for v in [a, b, c]:
			st.set_normal(n)
			st.set_color(col)
			st.add_vertex(v)
	var m := st.commit()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, material())
	return m

## The donut raft, low-poly: a chunky ring, icing on top with a few drips, dough under, a wooden deck in the hole,
## chunky sprinkles. One mesh.
static func donut(icing: Color, dough: Color) -> ArrayMesh:
	var tris := []
	var rings := 14
	var segs := 7
	var R := 1.16
	var r := 0.36
	var pts := []
	for i in rings:
		var row := []
		for j in segs:
			var a := TAU * i / rings
			var b := TAU * j / segs
			var rr := R + cos(b) * r
			row.append(Vector3(cos(a) * rr, 0.4 + sin(b) * r, sin(a) * rr))
		pts.append(row)
	for i in rings:
		for j in segs:
			var p00: Vector3 = pts[i][j]
			var p10: Vector3 = pts[(i + 1) % rings][j]
			var p11: Vector3 = pts[(i + 1) % rings][(j + 1) % segs]
			var p01: Vector3 = pts[i][(j + 1) % segs]
			# icing where the face is high enough; the edge wobbles round the ring (drips)
			var drip := 0.36 + 0.07 * sin(TAU * i / rings * 5.0 + 0.6)
			for tri in [[p00, p11, p10], [p00, p01, p11]]:
				var cy: float = (tri[0].y + tri[1].y + tri[2].y) / 3.0
				var col: Color = icing if cy > drip else dough
				var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
				var axis := Vector3(mid.x, 0, mid.z).normalized() * R + Vector3(0, 0.4, 0)
				tris.append([tri[0], tri[1], tri[2], [col, col, col], mid - axis])
	# deck: a low wooden disc in the hole
	var wood := Color(0.62, 0.42, 0.22)
	var ds := 9
	for i in ds:
		var a0 := TAU * i / ds
		var a1 := TAU * (i + 1) / ds
		var c := Vector3(0, 0.28, 0)
		var p0 := Vector3(cos(a0) * 0.95, 0.28, sin(a0) * 0.95)
		var p1 := Vector3(cos(a1) * 0.95, 0.28, sin(a1) * 0.95)
		var shade := wood * (0.92 if i % 2 == 0 else 1.0)
		tris.append([c, p1, p0, [shade, shade, shade], Vector3.UP])
	# sprinkles: little bars on the icing
	var cols := [Color(1, 1, 1), Color(1, 0.82, 0.25), Color(0.31, 0.76, 0.97), Color(0.49, 0.85, 0.34), Color(1, 0.42, 0.42)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 34:
		var a := rng.randf() * TAU
		var rr := R + rng.randf_range(-0.18, 0.18)
		var h := 0.4 + sqrt(max(0.0, r * r - pow(rr - R, 2))) + 0.005
		var center := Vector3(cos(a) * rr, h, sin(a) * rr)
		var dir := Vector3(cos(a + rng.randf_range(0, PI)), 0, sin(a + rng.randf_range(0, PI))).normalized() * 0.09
		var side := Vector3(0, 1, 0).cross(dir).normalized() * 0.03
		var up := Vector3(0, 0.045, 0)
		var col: Color = cols[rng.randi() % cols.size()]
		var q := [center - dir - side, center + dir - side, center + dir + side, center - dir + side]
		# top and two sides
		for f in [[q[0] + up, q[1] + up, q[2] + up], [q[0] + up, q[2] + up, q[3] + up],
				[q[0], q[1], q[1] + up], [q[0], q[1] + up, q[0] + up], [q[2], q[3], q[3] + up], [q[2], q[3] + up, q[2] + up]]:
			var fm: Vector3 = (f[0] + f[1] + f[2]) / 3.0
			tris.append([f[0], f[2], f[1], [col, col, col], fm - center])
	return flat(tris)

## The croc in the same style (its code-made mesh, faceted, lit like the jungle).
static var _croc: ArrayMesh
static func croc() -> ArrayMesh:
	if _croc == null:
		_croc = simplify(RiverMeshes.croc(), 1.0)
	return _croc
