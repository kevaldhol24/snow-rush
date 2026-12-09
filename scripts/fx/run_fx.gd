class_name RunFx
extends Node3D
## Run particles: speed lines past the camera, a coin sparkle, and spray when landing below a waterfall.

var speed_lines: CPUParticles3D
var coin_sparkle: CPUParticles3D
var mist: CPUParticles3D

func _ready() -> void:
	speed_lines = CPUParticles3D.new()
	speed_lines.amount = 40
	speed_lines.lifetime = 0.35
	speed_lines.emitting = false
	speed_lines.local_coords = false
	speed_lines.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	speed_lines.emission_box_extents = Vector3(7, 3.5, 2)
	speed_lines.direction = Vector3(0, 0, 1)
	speed_lines.spread = 0.0
	speed_lines.gravity = Vector3.ZERO
	speed_lines.initial_velocity_min = 60.0
	speed_lines.initial_velocity_max = 80.0
	var line := BoxMesh.new()
	line.size = Vector3(0.035, 2.6, 0.035)
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	lm.albedo_color = Color(1, 1, 1, 0.28)
	line.material = lm
	speed_lines.mesh = line
	speed_lines.particle_flag_align_y = true # stretch along the way they fly
	speed_lines.position = Vector3(0, 2.5, -14)
	add_child(speed_lines)

	coin_sparkle = CPUParticles3D.new()
	coin_sparkle.amount = 10
	coin_sparkle.lifetime = 0.4
	coin_sparkle.one_shot = true
	coin_sparkle.emitting = false
	coin_sparkle.explosiveness = 1.0
	coin_sparkle.local_coords = false
	coin_sparkle.direction = Vector3(0, 1, 0)
	coin_sparkle.spread = 180.0
	coin_sparkle.initial_velocity_min = 2.5
	coin_sparkle.initial_velocity_max = 4.5
	coin_sparkle.gravity = Vector3(0, -4, 0)
	coin_sparkle.scale_amount_min = 0.4
	coin_sparkle.scale_amount_max = 0.9
	coin_sparkle.mesh = _dot_quad(Color(1.0, 0.85, 0.3, 0.9), Vector2(0.35, 0.35))
	add_child(coin_sparkle)

	mist = CPUParticles3D.new()
	mist.amount = 70
	mist.lifetime = 1.1
	mist.one_shot = true
	mist.emitting = false
	mist.explosiveness = 0.9
	mist.local_coords = false
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(5.5, 0.3, 1.5)
	mist.direction = Vector3(0, 1, 0.3)
	mist.spread = 35.0
	mist.initial_velocity_min = 4.0
	mist.initial_velocity_max = 9.0
	mist.gravity = Vector3(0, -9, 0)
	mist.damping_min = 1.0
	mist.damping_max = 2.0
	mist.scale_amount_min = 1.0
	mist.scale_amount_max = 2.6
	mist.mesh = _dot_quad(Color(0.95, 1.0, 1.0, 0.55), Vector2(0.7, 0.7))
	(mist.mesh.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	add_child(mist)

func coin_burst(at: Vector3) -> void:
	coin_sparkle.global_position = at
	coin_sparkle.restart()

func mist_burst(at: Vector3) -> void:
	mist.global_position = at
	mist.restart()

## A soft round billboard (additive) for sparkles and spray.
static func _dot_quad(col: Color, size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Meshes.dot_texture()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	q.material = m
	return q
