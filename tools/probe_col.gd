extends SceneTree
func _init():
	for n in OS.get_cmdline_user_args():
		var root := (load("res://assets/jungle/fbx/%s.fbx" % n) as PackedScene).instantiate()
		var mi: MeshInstance3D = _find(root, n.split(":")[0])
		print("== ", n, " ", mi.name)
		var arr := mi.mesh.surface_get_arrays(0)
		var groups := {}
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			var c := cols[i] if cols.size() else Color.WHITE
			var k := "g%.1f b%.1f" % [c.g, c.b]
			if not groups.has(k): groups[k] = {"n":0, "ymin":1e9, "ymax":-1e9, "umin":Vector2(9,9), "umax":Vector2(-9,-9), "rmin":9.0, "rmax":-9.0}
			var g = groups[k]
			g.n += 1; g.ymin = min(g.ymin, vs[i].y); g.ymax = max(g.ymax, vs[i].y)
			g.umin = Vector2(min(g.umin.x, uvs[i].x), min(g.umin.y, uvs[i].y)); g.umax = Vector2(max(g.umax.x, uvs[i].x), max(g.umax.y, uvs[i].y))
			g.rmin = min(g.rmin, c.r); g.rmax = max(g.rmax, c.r)
		for k in groups:
			var g = groups[k]
			print("  %s n=%d y %.1f..%.1f uv %s..%s r %.2f..%.2f" % [k, g.n, g.ymin, g.ymax, g.umin, g.umax, g.rmin, g.rmax])
		root.free()
	quit()
func _find(n: Node, want: String) -> MeshInstance3D:
	if n is MeshInstance3D and (n.name.ends_with("LOD1") or n.name == want): return n
	for c in n.get_children():
		var r := _find(c, want)
		if r: return r
	return null
