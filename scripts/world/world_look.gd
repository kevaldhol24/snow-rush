class_name WorldLook
extends Node3D
## Light, sky, fog and the far hills. The classic look (no Synty pack) and the jungle look (pack present),
## and the blend between biomes around each waterfall.

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var jsky: ShaderMaterial # the jungle look's painted sky (null in the classic look)
var hills: MeshInstance3D
var volcano: MeshInstance3D # Volcano Valley's backdrop: follows the camera like the sky, so it's always on the skyline
var volcano_mat: StandardMaterial3D
var hills_mat: ShaderMaterial

func _ready() -> void:
	RenderingServer.global_shader_parameter_set("fog_color", Color(0.74, 0.86, 0.95))
	RenderingServer.global_shader_parameter_set("fog_start", 70.0)
	RenderingServer.global_shader_parameter_set("fog_end", 150.0)
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.52, 0.92)
	sky_mat.sky_horizon_color = Color(0.74, 0.86, 0.95)
	sky_mat.ground_bottom_color = Color(0.35, 0.5, 0.4)
	sky_mat.ground_horizon_color = Color(0.74, 0.86, 0.95)
	sky_mat.sun_angle_max = 20.0
	sky_mat.sky_curve = 0.12
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.72, 0.9)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.05
	sun.shadow_blur = 2.0
	add_child(sun)
	_apply_art_style()
	if Jungle.available():
		_setup_jungle()
	hills = MeshInstance3D.new()
	hills.mesh = RiverMeshes.hills()
	hills_mat = hills.mesh.surface_get_material(0)
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hills.extra_cull_margin = 1000.0
	add_child(hills)
	if jsky:
		hills.visible = false # the jungle closes in; distance is haze, not hills
		volcano = MeshInstance3D.new()
		volcano.mesh = Jungle.mesh("Env_Volcano_01", 0)
		volcano_mat = StandardMaterial3D.new()
		volcano_mat.disable_fog = true
		volcano_mat.roughness = 1.0
		volcano.material_override = volcano_mat
		volcano.scale = Vector3.ONE * 4.6
		volcano.rotation.y = 0.6
		volcano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		volcano.extra_cull_margin = 200.0
		volcano.visible = false
		add_child(volcano)

func is_jungle() -> bool:
	return jsky != null

## Shadows. Classic look: on High. Jungle (D-031): always, but a small map just round the raft (12 m,
## orthogonal), so the animal shades its raft and nearby trees and rocks shade the raft and the banks; the
## forest's shade further out is faked in the bank shader, and on the water by decals (D-030). (The old
## full-scene shadow map ran 40-55 fps.)
func apply_quality(hi: bool) -> void:
	sun.shadow_enabled = hi # Low: off, it cost ~25 fps on Keval's phone (55 → 30, 10 Dec)
	if jsky:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 12.0
		sun.shadow_opacity = 0.85

## The hills ring stays centred on the camera.
func follow(cam_pos: Vector3) -> void:
	hills.position = Vector3(cam_pos.x, cam_pos.y - 6.0, cam_pos.z)
	if volcano:
		volcano.position = Vector3(cam_pos.x - 20.0, cam_pos.y - 14.0, cam_pos.z - 160.0)

## The classic style tests (--style=toy|cel|cartoon).
func _apply_art_style() -> void:
	match ArtStyle.style:
		1: # toy: brighter fill, very soft shadows
			env.ambient_light_energy = 0.8
			sun.shadow_blur = 4.0
			env.tonemap_exposure = 1.05
		2: # cel: flatter fill so the bands read
			env.ambient_light_energy = 0.45
			sun.light_energy = 1.6
		4: # cartoon: warm key light, lavender fill so shadows are coloured, not grey
			env.ambient_light_color = Color(0.62, 0.58, 0.9)
			env.ambient_light_energy = 0.7
			sun.light_energy = 1.3
			sun.shadow_blur = 3.0
			env.tonemap_exposure = 0.95
			env.glow_enabled = false # phone budget: no full-screen glow pass

## The jungle look (Synty pack present): golden backlight with warm olive shade, deep haze, a painted sky.
func _setup_jungle() -> void:
	RenderingServer.global_shader_parameter_set("jungle_look", 1)
	RenderingServer.global_shader_parameter_set("fog_start", 28.0)
	RenderingServer.global_shader_parameter_set("fog_end", 130.0)
	jsky = ShaderMaterial.new()
	jsky.shader = preload("res://shaders/jungle_sky.gdshader")
	env.sky.sky_material = jsky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.64, 0.82)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 2.6
	env.glow_enabled = false # bloom smeared the coins into white blobs and costs a full-screen pass
	env.adjustment_enabled = true # warm, rich grade
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	sun.light_energy = 1.8
	sun.light_color = Color(1.0, 0.86, 0.64)
	sun.directional_shadow_max_distance = 32.0
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.06

## Sky, fog, sun and hills for this point of the river: blends into the next biome around each waterfall.
func update_biome(river: River, dist: float) -> void:
	var nf := river.next_falls(dist)
	var pf := -1e9
	for f in river.falls:
		if f <= dist:
			pf = f
	var a := river.biome_at(dist)
	var t := 1.0
	var b := a
	if nf - dist < 60.0:
		b = river.biome_at(nf + 5.0)
		t = 1.0 - smoothstep(nf - 60.0, nf + 10.0, dist)
	elif dist - pf < 10.0:
		a = river.biome_at(pf - 5.0)
		b = river.biome_at(dist)
		t = 1.0 - smoothstep(pf - 60.0, pf + 10.0, dist)
	apply_biome_mix(a, b, t)

## `t` = 1 is all biome `a`, 0 all biome `b`.
func apply_biome_mix(a: int, b: int, t: float) -> void:
	var A: Dictionary = River.BIOMES[a]
	var B: Dictionary = River.BIOMES[b]
	var fog: Color = B.fog.lerp(A.fog, t)
	RenderingServer.global_shader_parameter_set("fog_color", fog)
	sky_mat.sky_horizon_color = fog
	sky_mat.ground_horizon_color = fog
	sky_mat.sky_top_color = B.sky.lerp(A.sky, t)
	if jsky:
		var top: Color = B.sky.lerp(A.sky, t)
		jsky.set_shader_parameter("top_col", top)
		jsky.set_shader_parameter("mid_col", top.lerp(fog, 0.42))
		jsky.set_shader_parameter("horizon_col", fog)
		jsky.set_shader_parameter("sun_col", B.sun.lerp(A.sun, t))
	sun.light_color = B.sun.lerp(A.sun, t)
	sun.light_energy = lerp(float(B.sun_e), float(A.sun_e), t)
	sun.rotation_degrees = B.sun_rot.lerp(A.sun_rot, t)
	env.ambient_light_color = B.amb.lerp(A.amb, t)
	if jsky:
		# a zone can tone the grade down (the dusk valley turned everything orange at 1.15)
		env.adjustment_saturation = lerpf(float(B.get("sat", 1.15)), float(A.get("sat", 1.15)), t)
	RenderingServer.global_shader_parameter_set("sun_dir", Basis.from_euler(sun.rotation).z.normalized())
	if ArtStyle.style == 4 and not jsky:
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.62, 0.58, 0.9), 0.6)
	var hc: Color = B.hills.lerp(A.hills, t)
	if jsky:
		hc = fog.lerp(hc, 0.35) # far hills only as a haze silhouette
	hills_mat.set_shader_parameter("hill_col", hc)
	if volcano:
		# fades in and out with the valley (the zone named VOLCANO VALLEY), hazed towards the fog colour
		var k := (t if A.name == "VOLCANO VALLEY" else 0.0) + (1.0 - t if B.name == "VOLCANO VALLEY" else 0.0)
		volcano.visible = k > 0.01
		volcano_mat.albedo_color = fog.lerp(Color(0.3, 0.17, 0.17), 0.65 * k)
