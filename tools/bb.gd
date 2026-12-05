extends SceneTree
func _init():
	var root: Node = (load("res://assets/animals/pig.glb") as PackedScene).instantiate()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var mat: Material = m.surface_get_material(s)
			print(mi.name, " surf", s, " verts=", a[Mesh.ARRAY_VERTEX].size(), " idx=", (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else 0), " col=", a[Mesh.ARRAY_COLOR] != null, " uv=", a[Mesh.ARRAY_TEX_UV] != null, " mat=", mat.get_class() if mat else "-", " aabb=", m.get_aabb().size)
	quit()
