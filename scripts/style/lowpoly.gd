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
		_mat.set_shader_parameter("hero_shade", 1.0)
	return _mat

static var _tex_mats := {}

## A textured model (made in Meshy) lit like the hero: the jungle shader, texture mode, wrapped light.
static func textured(tex: Texture2D) -> ShaderMaterial:
	if not _tex_mats.has(tex):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/jungle.gdshader")
		m.set_shader_parameter("mode", 5)
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("saturation", 1.15)
		m.set_shader_parameter("tint", Color(1.08, 1.08, 1.08))
		m.set_shader_parameter("hero_shade", 1.0)
		_tex_mats[tex] = m
	return _tex_mats[tex]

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

## The donut raft, low-poly: a chunky ring of dough, a thick layer of icing on top (it stands proud of the dough,
## with a lip, and drips down the outside), toasted dough under the icing, a wooden deck in the hole, chunky
## sprinkles. One mesh.
static func donut(icing: Color, dough: Color) -> ArrayMesh:
	var tris := []
	var rings := 18
	var segs := 8
	var R := 1.2 # ring radius
	var r := 0.46 # tube radius
	var t := 0.05 # icing thickness
	var y0 := 0.42
	var pts := [] # [i][j] point on the dough
	var nrm := [] # [i][j] the tube's outward normal there
	for i in rings:
		var row := []
		var nrow := []
		for j in segs:
			var a := TAU * i / rings
			var b := TAU * j / segs
			var radial := Vector3(cos(a), 0, sin(a))
			var n := radial * cos(b) + Vector3.UP * sin(b)
			row.append(radial * R + Vector3(0, y0, 0) + n * r)
			nrow.append(n)
		pts.append(row)
		nrm.append(nrow)
	# which quads are iced: the top half (drips are added after)
	var iced := []
	for i in rings:
		var col := []
		for j in segs:
			var bc := TAU * (j + 0.5) / segs
			col.append(sin(bc) > 0.0)
		iced.append(col)
	var toasted := dough * Color(0.78, 0.68, 0.6)
	var lip := icing * Color(0.82, 0.82, 0.82)
	for i in rings:
		var i1 := (i + 1) % rings
		for j in segs:
			var j1 := (j + 1) % segs
			var on: bool = iced[i][j]
			var k := t if on else 0.0
			var p00: Vector3 = pts[i][j] + nrm[i][j] * k
			var p10: Vector3 = pts[i1][j] + nrm[i1][j] * k
			var p11: Vector3 = pts[i1][j1] + nrm[i1][j1] * k
			var p01: Vector3 = pts[i][j1] + nrm[i][j1] * k
			var c: Color = icing
			if not on:
				# dough: toasted just under the icing, paler below
				c = toasted if iced[i][j1] or iced[i][(j + segs - 1) % segs] else dough
			var mid := (p00 + p10 + p11 + p01) / 4.0
			var axis := Vector3(mid.x, 0, mid.z).normalized() * R + Vector3(0, y0, 0)
			tris.append([p00, p11, p10, [c, c, c], mid - axis])
			tris.append([p00, p01, p11, [c, c, c], mid - axis])
			if not on:
				continue
			# the icing's lip where it meets bare dough (the edge of its thickness)
			for e in [[i, j, i1, j, i, j + segs - 1], [i, j1, i1, j1, i, j1], [i, j, i, j1, (i + rings - 1) % rings, j], [i1, j, i1, j1, i1, j]]:
				var ni: int = e[4]
				var nj: int = e[5] % segs
				if iced[ni][nj]:
					continue
				var a0: Vector3 = pts[e[0]][e[1] % segs]
				var a1: Vector3 = pts[e[2]][e[3] % segs]
				var b0: Vector3 = a0 + nrm[e[0]][e[1] % segs] * t
				var b1: Vector3 = a1 + nrm[e[2]][e[3] % segs] * t
				var out: Vector3 = (a0 + a1) / 2.0 - mid
				tris.append([a0, a1, b1, [lip, lip, lip], out])
				tris.append([a0, b1, b0, [lip, lip, lip], out])
	# drips: tapered tongues of icing down the outside here and there
	var jd := segs - 1 # the quad just under the outer equator
	for i in rings:
		if (i * 7) % 5 != 0:
			continue
		var i1 := (i + 1) % rings
		var u0: Vector3 = pts[i][0]
		var u1: Vector3 = pts[i1][0]
		var l0: Vector3 = pts[i][jd].lerp(pts[i1][jd], 0.3).lerp(u0.lerp(u1, 0.3), 0.2)
		var l1: Vector3 = pts[i1][jd].lerp(pts[i][jd], 0.3).lerp(u1.lerp(u0, 0.3), 0.2)
		var n: Vector3 = (nrm[i][jd] + nrm[i1][jd] + nrm[i][0] + nrm[i1][0]).normalized()
		var o := n * t
		var mid := (u0 + u1 + l0 + l1) / 4.0
		tris.append([u0 + o, l1 + o, l0 + o, [icing, icing, icing], n])
		tris.append([u0 + o, u1 + o, l1 + o, [icing, icing, icing], n])
		for e in [[l0, l1], [u0, l0], [u1, l1]]:
			var out: Vector3 = (e[0] + e[1]) / 2.0 - mid
			tris.append([e[0], e[1], e[1] + o, [lip, lip, lip], out])
			tris.append([e[0], e[1] + o, e[0] + o, [lip, lip, lip], out])
	# deck: a low wooden disc in the hole
	var wood := Color(0.6, 0.38, 0.18)
	var ds := 10
	var dr := R - r + 0.06
	for i in ds:
		var a0 := TAU * i / ds
		var a1 := TAU * (i + 1) / ds
		var c := Vector3(0, 0.3, 0)
		var p0 := Vector3(cos(a0) * dr, 0.3, sin(a0) * dr)
		var p1 := Vector3(cos(a1) * dr, 0.3, sin(a1) * dr)
		var shade := wood * (0.9 if i % 2 == 0 else 1.0)
		shade.a = 1.0
		tris.append([c, p1, p0, [shade, shade, shade], Vector3.UP])
	# sprinkles: chunky bars on the icing
	var cols := [Color(1, 1, 1), Color(1, 0.8, 0.1), Color(0.15, 0.65, 1.0), Color(0.35, 0.85, 0.2), Color(1, 0.3, 0.3), Color(0.65, 0.4, 1.0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 40:
		var a := rng.randf() * TAU
		var b := rng.randf_range(0.5, PI - 0.5)
		var radial := Vector3(cos(a), 0, sin(a))
		var n := radial * cos(b) + Vector3.UP * sin(b)
		var center := radial * R + Vector3(0, y0, 0) + n * (r + t + 0.005)
		var tang := Vector3(-sin(a), 0, cos(a))
		var along := n.cross(tang).normalized()
		var spin := rng.randf() * PI
		var dir := (tang * cos(spin) + along * sin(spin)) * 0.11
		var side := n.cross(dir).normalized() * 0.035
		var up := n * 0.05
		var col: Color = cols[rng.randi() % cols.size()]
		var q := [center - dir - side, center + dir - side, center + dir + side, center - dir + side]
		# top and the four sides
		for f in [[q[0] + up, q[1] + up, q[2] + up], [q[0] + up, q[2] + up, q[3] + up],
				[q[0], q[1], q[1] + up], [q[0], q[1] + up, q[0] + up], [q[2], q[3], q[3] + up], [q[2], q[3] + up, q[2] + up],
				[q[1], q[2], q[2] + up], [q[1], q[2] + up, q[1] + up], [q[3], q[0], q[0] + up], [q[3], q[0] + up, q[3] + up]]:
			var fm: Vector3 = (f[0] + f[1] + f[2]) / 3.0
			tris.append([f[0], f[2], f[1], [col, col, col], fm - center])
	return flat(tris)

## The bamboo raft, low-poly: seven poles side by side along the river, with darker nodes, pale cut ends and two
## rope lashings across. Poles in the middle are a touch longer (a pointed front and back). One mesh.
static func bamboo_raft(cane: Color, rope: Color) -> ArrayMesh:
	var tris := []
	var n := 7
	var pr := 0.17 # pole radius
	var gap := 0.33 # pole spacing
	var yc := 0.2 # pole centre height
	var sides := 6
	var node_col := cane * Color(0.72, 0.78, 0.62)
	var cut_col := Color(0.93, 0.86, 0.58)
	var hole_col := Color(0.42, 0.33, 0.16)
	for k in n:
		var x := (k - (n - 1) / 2.0) * gap
		var half: float = 1.25 - absf(k - (n - 1) / 2.0) * 0.07
		var shade := cane * (1.0 if k % 2 == 0 else 0.9)
		shade.a = 1.0
		var twist := 0.5 * (k % 2)
		# rings of the pole along z, with a node (slightly fatter, darker) at each
		var zs := [-half, -half + 0.08, -0.45, -0.37, 0.37, 0.45, half - 0.08, half]
		var rings := []
		for zi in zs.size():
			var z: float = zs[zi]
			var rr := pr * (1.06 if zi in [2, 3, 4, 5] else 1.0)
			var ring := []
			for j in sides:
				var a := TAU * (j + twist) / sides
				ring.append(Vector3(x + cos(a) * rr, yc + sin(a) * rr, z))
			rings.append(ring)
		for zi in zs.size() - 1:
			# the end bands and the two node bands are darker
			var col: Color = node_col if zi in [0, 2, 4, 6] else shade
			for j in sides:
				var j1 := (j + 1) % sides
				var p00: Vector3 = rings[zi][j]
				var p01: Vector3 = rings[zi][j1]
				var p10: Vector3 = rings[zi + 1][j]
				var p11: Vector3 = rings[zi + 1][j1]
				var mid := (p00 + p01 + p10 + p11) / 4.0
				var out := mid - Vector3(x, yc, mid.z)
				tris.append([p00, p10, p11, [col, col, col], out])
				tris.append([p00, p11, p01, [col, col, col], out])
		# cut ends: a pale rim and a dark hollow
		for e in [0, zs.size() - 1]:
			var z: float = zs[e]
			var dir := Vector3(0, 0, sign(z))
			var c := Vector3(x, yc, z)
			for j in sides:
				var j1 := (j + 1) % sides
				var a: Vector3 = rings[e][j]
				var b: Vector3 = rings[e][j1]
				var ia := c.lerp(a, 0.55) - dir * 0.03
				var ib := c.lerp(b, 0.55) - dir * 0.03
				tris.append([a, b, ib, [cut_col, cut_col, cut_col], dir])
				tris.append([a, ib, ia, [cut_col, cut_col, cut_col], dir])
				tris.append([ia, ib, c - dir * 0.03, [hole_col, hole_col, hole_col], dir])
	# rope lashings across the poles: flat bands wrapped over the top and sides
	var w := (n - 1) * gap / 2.0 + pr + 0.02
	for z0 in [-0.75, 0.75]:
		for dz in [-0.05, 0.07]:
			var z: float = z0 + dz
			var bw := 0.045
			var top := yc + pr + 0.025
			var pts := [Vector3(-w, yc - 0.02, z), Vector3(-w, top, z), Vector3(w, top, z), Vector3(w, yc - 0.02, z)]
			for i in 3:
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[i + 1]
				var outv := Vector3(0, 1, 0) if i == 1 else Vector3(sign(a.x), 0, 0)
				var q := [a - Vector3(0, 0, bw), b - Vector3(0, 0, bw), b + Vector3(0, 0, bw), a + Vector3(0, 0, bw)]
				var rc := rope * (1.0 if dz < 0 else 0.85)
				rc.a = 1.0
				tris.append([q[0], q[2], q[1], [rc, rc, rc], outv])
				tris.append([q[0], q[3], q[2], [rc, rc, rc], outv])
	return flat(tris)

## The croc in the same style (its code-made mesh, faceted, lit like the jungle).
static var _croc: ArrayMesh
static func croc() -> ArrayMesh:
	if _croc == null:
		_croc = simplify(RiverMeshes.croc(), 1.0)
	return _croc
