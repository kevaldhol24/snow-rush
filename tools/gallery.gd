extends SceneTree
## Dev: a line-up of Jungle models, saved as a picture. xvfb-run godot --path . -s tools/gallery.gd -- out.png lod name...

var out := ""
var frames := 0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var lod := int(args[1])
	var names := args.slice(2)
	RenderingServer.global_shader_parameter_set("flow", 0.0)
	RenderingServer.global_shader_parameter_set("curve_down", 0.0)
	RenderingServer.global_shader_parameter_set("curve_side", 0.0)
	RenderingServer.global_shader_parameter_set("falls_d", Vector4(1e9, 1e9, 1e9, 1e9))
	RenderingServer.global_shader_parameter_set("falls_h", 7.0)
	RenderingServer.global_shader_parameter_set("level_base", 0.0)
	RenderingServer.global_shader_parameter_set("fog_start", 400.0)
	RenderingServer.global_shader_parameter_set("fog_end", 500.0)
	RenderingServer.global_shader_parameter_set("art_style", 4)
	var w := Node3D.new()
	root.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.8, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.95)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 100)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.42, 0.2)
	ground.material_override = gm
	w.add_child(ground)
	var x := 0.0
	var total := 0
	var widths := []
	var meshes := []
	for n in names:
		var m := Jungle.mesh(n, lod)
		meshes.append(m)
		widths.append(max(m.get_aabb().size.x, 1.5))
	for i in meshes.size():
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i]
		x += widths[i] * 0.5
		mi.position = Vector3(x, 0, 0)
		x += widths[i] * 0.5 + 0.8
		w.add_child(mi)
		total += Jungle.tris(meshes[i])
		print(names[i], " tris=", Jungle.tris(meshes[i]), " size=", meshes[i].get_aabb().size.snapped(Vector3.ONE * 0.1))
	print("TOTAL tris=", total)
	var cam := Camera3D.new()
	var mid := x * 0.5
	var h := 0.0
	for m in meshes:
		h = max(h, m.get_aabb().size.y)
	var dist: float = max(x * 0.55, h * 1.5)
	cam.position = Vector3(mid, h * 0.55 + dist * 0.18, dist)
	w.add_child(cam)
	cam.look_at(Vector3(mid, h * 0.4, 0))
	cam.fov = 45
	process_frame.connect(_frame)

func _frame() -> void:
	frames += 1
	if frames == 8:
		root.get_texture().get_image().save_png(out)
		quit()
