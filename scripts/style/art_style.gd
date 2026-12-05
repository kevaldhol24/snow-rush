class_name ArtStyle
extends RefCounted
## Art style test (dev flag --style=toy|cel|voxel). Every procedural mesh passes through process() when it's
## built (Meshes._finish), and every lit shader reads the global `art_style`:
##   0 flat  : the original flat-shaded low poly
##   1 toy   : smooth soft shading, wrapped light, pastel, thin soft outlines (vinyl-toy / clay look)
##   2 cel   : smooth normals, 2-3 hard light bands, saturated colours, thick ink outlines
##   3 voxel : every model rebuilt from cubes (Crossy Road style), blocky banks and water
##   4 cartoon: Cut the Rope / Where's My Water: warm soft light, coloured (lavender) shadows, glossy candy
##              highlights, warm rim light, painterly top-to-bottom gradients, coloured outlines, glow, vignette

const NAMES := {"flat": 0, "toy": 1, "cel": 2, "voxel": 3, "cartoon": 4}
static var style := 4 # cartoon is the game's look (5 Dec 2026); --style= switches for comparisons
static var _outline: Dictionary = {}

static func set_from_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--style="):
			style = NAMES.get(a.substr(8), 4)
	RenderingServer.global_shader_parameter_set("art_style", style)

static func process(m: ArrayMesh, voxel_div := 16.0) -> ArrayMesh:
	match style:
		1, 2, 4:
			return smooth(m)
		3:
			return voxelize(m, voxel_div)
	return m

## Outline pass for a material (toy and cel only). Shared per width.
static func outline() -> ShaderMaterial:
	if not style in [1, 2, 4] or "--no_outline" in OS.get_cmdline_user_args():
		return null
	if _outline.has(style):
		return _outline[style]
	var o := ShaderMaterial.new()
	o.shader = preload("res://shaders/outline.gdshader")
	o.set_shader_parameter("width", {1: 0.028, 2: 0.055, 4: 0.048}[style])
	o.set_shader_parameter("tint", {1: 0.45, 2: 0.12, 4: 0.32}[style])
	_outline[style] = o
	return o

static func with_outline(m: Material) -> Material:
	var o := outline()
	if o and m:
		m.next_pass = o
	return m

## Same triangles and colours, normals averaged by position (soft shading, unbroken outline hulls).
static func smooth(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols = arr[Mesh.ARRAY_COLOR]
	var idx = arr[Mesh.ARRAY_INDEX]
	var tri := PackedVector3Array()
	var tcol := PackedColorArray()
	if idx != null and idx.size() > 0:
		for i in idx:
			tri.append(verts[i])
			tcol.append(cols[i] if cols != null and cols.size() > 0 else Color.WHITE)
	else:
		tri = verts
		for i in verts.size():
			tcol.append(cols[i] if cols != null and cols.size() > 0 else Color.WHITE)
	_fix_inside_out(tri, tcol)
	var acc := {}
	for t in range(0, tri.size(), 3):
		# Godot's front faces wind clockwise, so this cross product points outwards
		var n := (tri[t + 2] - tri[t]).cross(tri[t + 1] - tri[t])
		for k in 3:
			var key := Vector3i((tri[t + k] * 200.0).round())
			acc[key] = acc.get(key, Vector3.ZERO) + n
	var norms := PackedVector3Array()
	norms.resize(tri.size())
	for i in tri.size():
		var n: Vector3 = acc[Vector3i((tri[i] * 200.0).round())]
		norms[i] = n.normalized() if n.length() > 0.0 else Vector3.UP
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = tri
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = tcol
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return r

## Some of the older builders (cones, cylinders, spheres) wind their triangles inside out; the flat style never
## showed it, but outlines and smooth normals do. If most triangles face in towards the mesh's spine (its
## longest axis through the middle), turn every triangle round.
static func _fix_inside_out(tri: PackedVector3Array, tcol: PackedColorArray) -> void:
	if tri.size() < 3:
		return
	var aabb := AABB(tri[0], Vector3.ZERO)
	for p in tri:
		aabb = aabb.expand(p)
	var c := aabb.get_center()
	var axis := Vector3.ZERO
	axis[aabb.get_longest_axis_index()] = 1.0
	var outward := 0.0
	var inward := 0.0
	for t in range(0, tri.size(), 3):
		var n := (tri[t + 2] - tri[t]).cross(tri[t + 1] - tri[t])
		var g := (tri[t] + tri[t + 1] + tri[t + 2]) / 3.0
		var q := c + axis * axis.dot(g - c)
		var dir := g - q
		if dir.length() < 1e-3:
			continue
		var w := n.length()
		if n.dot(dir) > 0.0:
			outward += w
		else:
			inward += w
	if inward > outward:
		for t in range(0, tri.size(), 3):
			var b := tri[t + 1]
			tri[t + 1] = tri[t + 2]
			tri[t + 2] = b
			var cb := tcol[t + 1]
			tcol[t + 1] = tcol[t + 2]
			tcol[t + 2] = cb

## Rebuild a mesh from cubes: sample its surface into a grid (voxel = size / div), keep each cell's colour,
## emit only the cube faces that face an empty cell, with a little baked light per face direction.
static func voxelize(m: ArrayMesh, div := 16.0) -> ArrayMesh:
	var tri := PackedVector3Array()
	var tcol := PackedColorArray()
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols = arr[Mesh.ARRAY_COLOR]
		var idx = arr[Mesh.ARRAY_INDEX]
		var has_c: bool = cols != null and cols.size() > 0
		if idx != null and idx.size() > 0:
			for i in idx:
				tri.append(verts[i])
				tcol.append(cols[i] if has_c else Color.WHITE)
		else:
			for i in verts.size():
				tri.append(verts[i])
				tcol.append(cols[i] if has_c else Color.WHITE)
	var aabb := AABB(tri[0], Vector3.ZERO)
	for p in tri:
		aabb = aabb.expand(p)
	var v: float = clamp(aabb.get_longest_axis_size() / div, 0.05, 0.7)
	var cells := {}
	for t in range(0, tri.size(), 3):
		var a := tri[t]
		var b := tri[t + 1]
		var c := tri[t + 2]
		var n := int(ceil(max(a.distance_to(b), max(b.distance_to(c), c.distance_to(a))) / (v * 0.45))) + 1
		for i in n + 1:
			for j in n + 1 - i:
				var u := float(i) / n
				var w := float(j) / n
				var p := a + (b - a) * u + (c - a) * w
				var key := Vector3i((p / v).floor())
				if not cells.has(key):
					cells[key] = tcol[t].lerp(tcol[t + 1], u).lerp(tcol[t + 2], w * (1.0 - u) if u < 1.0 else 0.0)
	var dirs := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	var shade := [0.86, 0.8, 1.0, 0.62, 0.92, 0.76]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	for key in cells:
		var col: Color = cells[key]
		var base := Vector3(key) * v
		for di in 6:
			var d: Vector3i = dirs[di]
			if cells.has(key + d):
				continue
			var nrm := Vector3(d)
			var fc := Color(col.r * shade[di], col.g * shade[di], col.b * shade[di], 1.0)
			var q := _face(base, v, di)
			for k in [0, 2, 1, 0, 3, 2]:
				verts.append(q[k])
				norms.append(nrm)
				cols.append(fc)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = cols
	var r := ArrayMesh.new()
	if verts.size() > 0:
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return r

## The four corners of a cube face, counter-clockwise seen from outside (Godot front faces are clockwise
## from the camera, so this order is reversed below).
static func _face(o: Vector3, v: float, di: int) -> Array:
	var x0 := o.x
	var y0 := o.y
	var z0 := o.z
	var x1 := o.x + v
	var y1 := o.y + v
	var z1 := o.z + v
	match di:
		0: return [Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1)]
		1: return [Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3(x0, y0, z0)]
		2: return [Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0)]
		3: return [Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1)]
		4: return [Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3(x0, y0, z1)]
		_: return [Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y0, z0)]
