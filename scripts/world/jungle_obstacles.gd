class_name JungleObs
extends RefCounted
## Obstacles for the jungle look that the pack doesn't have: a fat log (bark texture), a giant fallen tree lying
## across the river (duck), and the water marks (foam rings, whirlpools, rapids). Built once, cached.

static var _cache := {}

## A cylinder along x with end caps; bark on the side (u round it, v along it), the cut wood on the ends.
static func _cylinder(length: float, radius: float, sides: int, bark: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hl := length * 0.5
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		# a little irregular, like a real trunk
		var r0 := radius * (1.0 + 0.07 * sin(a0 * 3.0))
		var r1 := radius * (1.0 + 0.07 * sin(a1 * 3.0))
		var p00 := Vector3(-hl, sin(a0) * r0, cos(a0) * r0)
		var p01 := Vector3(-hl, sin(a1) * r1, cos(a1) * r1)
		var p10 := Vector3(hl, sin(a0) * r0 * 0.92, cos(a0) * r0 * 0.92)
		var p11 := Vector3(hl, sin(a1) * r1 * 0.92, cos(a1) * r1 * 0.92)
		var u0 := float(i) / sides
		var u1 := float(i + 1) / sides
		var v1 := length / 2.5
		for q in [[p00, Vector2(u0, 0)], [p10, Vector2(u0, v1)], [p11, Vector2(u1, v1)], [p00, Vector2(u0, 0)], [p11, Vector2(u1, v1)], [p01, Vector2(u1, 0)]]:
			st.set_uv(q[1])
			st.add_vertex(q[0])
	st.generate_normals()
	var out := st.commit()
	out.surface_set_material(0, Jungle.material({"Albedo": bark}))
	# end caps: the pack's atlas (pale wood)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in [-1, 1]:
		var x: float = e * hl
		var k: float = 1.0 if e < 0 else 0.92
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var pts := [Vector3(x, 0, 0), Vector3(x, sin(a0) * radius * k, cos(a0) * radius * k), Vector3(x, sin(a1) * radius * k, cos(a1) * radius * k)]
			if e > 0:
				pts = [pts[0], pts[2], pts[1]]
			for p in pts:
				cap.set_uv(Vector2(0.62, 0.55)) # a warm wood tone in the atlas
				cap.add_vertex(p)
	cap.generate_normals()
	cap.commit(out)
	out.surface_set_material(1, Jungle.material({"Albedo": "PolygonNatureBiomes_Tropical_Texture_01"}))
	return out

## Jump: a fat fallen log across one lane, half in the water.
static func log_mesh() -> ArrayMesh:
	if not _cache.has("log"):
		_cache["log"] = _cylinder(2.8, 0.52, 10, "Palm_Bark_01")
	return _cache["log"]

## Duck: a giant fallen tree lying across the whole river, resting on rocks; a stub of root plate at one end.
static func fallen_tree() -> ArrayMesh:
	if _cache.has("fallen"):
		return _cache["fallen"]
	var m := _cylinder(19.0, 0.62, 11, "Palm_Bark_01")
	# two broken branch stubs sticking up
	for b in [[-3.2, 0.5], [4.1, -0.6]]:
		var stub := _cylinder(1.6, 0.18, 6, "Palm_Bark_01")
		var t := Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 + b[1]), Vector3(b[0], 0.95, 0.0))
		for s in stub.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(stub, s, t)
			st.commit(m)
			m.surface_set_material(m.get_surface_count() - 1, stub.surface_get_material(s))
	_cache["fallen"] = m
	return m

## A cluster of 2–3 barrels bobbing together (jump), from the pack's barrels.
static func barrels(v: int) -> ArrayMesh:
	var key := "barrels%d" % (v % 2)
	if _cache.has(key):
		return _cache[key]
	var b := Jungle.mesh("Prop_Barrel_01", 0)
	var lie := Jungle.mesh("Prop_Barrel_Broken_02", 0)
	var out := ArrayMesh.new()
	var parts: Array = [[b, Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.55, 0, 0.1))],
		[lie, Transform3D(Basis(Vector3.UP, 1.2).scaled(Vector3.ONE * 0.75), Vector3(0.5, -0.1, -0.2))]]
	if v % 2 == 1:
		parts.append([b, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5) * Basis(Vector3.UP, 0.8), Vector3(0.3, 0.2, 0.6))])
	for p in parts:
		var src: ArrayMesh = p[0]
		for s in src.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(src, s, p[1])
			st.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
	_cache[key] = out
	return out

## A flat quad on the water with the decal shader (mode 0 foam ring, 1 whirlpool, 2 rapids).
static func decal(mode: int, size: Vector2) -> MeshInstance3D:
	var key := "decal%d_%.1f_%.1f" % [mode, size.x, size.y]
	if not _cache.has(key):
		var q := PlaneMesh.new()
		q.size = size
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/water_decal.gdshader")
		m.set_shader_parameter("mode", mode)
		q.material = m
		_cache[key] = q
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## The pack's turtle (skinned, swimming), as a scene.
static func turtle() -> Node3D:
	var t: Node3D = (load(Jungle.DIR + "fbx/Turtle_Rig_01.fbx") as PackedScene).instantiate()
	var mat := Jungle.material({"Albedo": "PolygonNatureBiomes_Tropical_Texture_01"})
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
	var ap: AnimationPlayer = t.find_child("AnimationPlayer", true, false)
	if ap and ap.get_animation_list().size() > 0:
		var an := ap.get_animation(ap.get_animation_list()[0])
		an.loop_mode = Animation.LOOP_LINEAR
		ap.play(ap.get_animation_list()[0])
	return t
