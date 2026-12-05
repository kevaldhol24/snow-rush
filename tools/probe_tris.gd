extends SceneTree
func _init():
	var d := DirAccess.open("res://assets/jungle/fbx")
	var out := []
	for f in d.get_files():
		if not f.ends_with(".fbx"): continue
		var ps: PackedScene = load("res://assets/jungle/fbx/" + f)
		if ps == null: continue
		var root := ps.instantiate()
		var parts := []
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = mi.mesh
			var t := 0
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
			var sz := m.get_aabb().size
			parts.append("%s:%d" % [String(mi.name).replace(f.get_basename(), "").trim_prefix("_"), t])
			if parts.size() == 1: parts[0] += " [%.1fx%.1fx%.1f]" % [sz.x, sz.y, sz.z]
		print(f.get_basename(), " ", " ".join(parts))
		root.free()
	quit()
