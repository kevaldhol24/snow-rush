extends SceneTree
func _init():
	var names: PackedStringArray = OS.get_cmdline_user_args()
	for n in names:
		var ps: PackedScene = load("res://assets/jungle/fbx/%s.fbx" % n)
		if ps == null:
			print(n, " FAILED"); continue
		var root := ps.instantiate()
		print("== ", n)
		_walk(root, 0)
		root.free()
	quit()
func _walk(node: Node, depth: int):
	var s := "  ".repeat(depth) + node.name + " (" + node.get_class() + ")"
	if node is Node3D:
		s += " pos=%s scl=%s" % [node.position.snapped(Vector3.ONE*0.01), node.scale.snapped(Vector3.ONE*0.01)]
	if node is MeshInstance3D and node.mesh:
		var m: Mesh = node.mesh
		var aabb := m.get_aabb()
		s += " aabb=%s" % [aabb.size.snapped(Vector3.ONE*0.01)]
		for i in m.get_surface_count():
			var arr := m.surface_get_arrays(i)
			var tris: int = (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] else arr[Mesh.ARRAY_VERTEX].size()) / 3
			var mat: Material = m.surface_get_material(i)
			var col = arr[Mesh.ARRAY_COLOR]
			var cinfo := "nocol"
			if col:
				var mn := Color(1,1,1,1); var mx := Color(0,0,0,0)
				for c in col:
					mn = Color(min(mn.r,c.r),min(mn.g,c.g),min(mn.b,c.b),min(mn.a,c.a)); mx = Color(max(mx.r,c.r),max(mx.g,c.g),max(mx.b,c.b),max(mx.a,c.a))
				cinfo = "col %s..%s" % [mn, mx]
			var uv2 = arr[Mesh.ARRAY_TEX_UV2]
			s += "\n" + "  ".repeat(depth+2) + "surf%d tris=%d mat=%s %s uv2=%s" % [i, tris, mat.resource_name if mat else "-", cinfo, uv2 != null]
	print(s)
	for c in node.get_children():
		_walk(c, depth+1)
