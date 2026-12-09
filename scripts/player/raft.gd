class_name Raft
extends Node3D
## The player: an animal on a donut raft (both from Fart Rafting). Lanes, toot jumps, air toots, flips.
## Moves only in x/y; the river scrolls past (world distance lives in Game.dist).

signal tooted(air: bool) # a toot boost
signal jumped
signal landed(grade: String, flips: int, air_time: float)
signal no_gas

const LANES := 3
const LANE_W := 2.8
const LANE_SPEED := 16.0 # m/s sideways
const GRAVITY := 30.0
const JUMP_V := 10.5 # toot jump (~1.8 m, ~0.7 s)
const AIR_TOOT_V := 9.0
const RAMP_V := 14.5 # ramps launch higher (~1 s of air)
const SLAM_V := -24.0
const FLIP_RATE := TAU / 0.55 # rad/s while holding
const ASSIST_RATE := TAU / 0.9 # after letting go, roll on to the nearest upright
const BOOST_COST := 30.0 # a toot boost (jumps and flips are free)
const BOOST_TIME := 1.4 # s of boost
const GAS_REGEN := 6.0 # per second on the water
const MAX_AIR_TOOTS := 2
const ROCKET_H := 8.5 # toot rocket: flying this high clears everything, tunnels included
const SCALE := 0.75
const ANIMAL_SCALE := 1.38 # the rider, in the body's space (was 1.2: too small seen from behind)
const DUCK_TIME := 0.85 # a dive under the water
const HEAD_UP := 1.35 # top of the animal above the water
const HEAD_DUCK := -0.2 # under the water: clears anything overhead

var lane := 1
var x := 0.0
var y := 0.0
var vy := 0.0
var grounded := true
var air_time := 0.0
var air_toots := 0
var flip := 0.0 # rad, accumulated this jump
var flipping := false
var gas := 100.0
var gas_max := 100.0
var crashed := false
var stumble_t := 0.0
var wobble := 0.0
var y_vis := 0.0 # added to y when drawn (waterfalls: the river's level vs the render reference)
var duck_t := 0.0
var slammed := false
var land_t := 0.0 # squash after a landing
var toot_t := 0.0 # strain after a toot
var turn := 0.0 # head turn towards the last lane change
var extra_jumps := 0 # jumps left in the air (the soda power-up gives one per airtime)

var tilt: Node3D # lean + flip pivot
var body: Node3D # raft + animal
var animal: Node3D
var torus: MeshInstance3D
var icing_mat: ShaderMaterial
var toot_fx: CPUParticles3D
var rocket_fx: CPUParticles3D # the toot rocket's green trail
var rocket_t := 0.0 # toot rocket time left (beans)
var rocket_fall := false # the rocket ran out: falling back to the water, untouchable
var rocket_landed_t := 0.0 # a moment of grace after landing from a rocket
var splash_fx: CPUParticles3D
var bubble_fx: CPUParticles3D
var wake_fx: CPUParticles3D
var wake: MeshInstance3D # V-shaped foam trail on the water (shaders/wake.gdshader)
var wake_mat: ShaderMaterial
var _wake_k := 1.0
var shadow: MeshInstance3D
var seat_shadow: MeshInstance3D # a soft dark patch under the rider (no real shadows on Low)
var voxel_donut: MeshInstance3D
var low_donut: MeshInstance3D
static var _low_animals := {}
var _t := 0.0
var _lane_prev_x := 0.0
var _animal_y := 0.06 # the seat: on a donut's deck, or on top of the bamboo
var _sway := 0.0 # the animal's own lean, a spring that lags the raft's
var _sway_v := 0.0

func _ready() -> void:
	tilt = Node3D.new()
	tilt.position.y = 0.55
	add_child(tilt)
	body = Node3D.new()
	body.position.y = -0.55
	body.scale = Vector3.ONE * SCALE
	tilt.add_child(body)
	_build_raft()
	_build_fx()
	set_animal(Save.animal)
	set_raft(Save.raft)

# ------------------------------------------------------------------ looks
func _build_raft() -> void:
	torus = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.5
	tm.rings = 32
	tm.ring_segments = 14
	torus.mesh = tm
	torus.position.y = 0.4
	icing_mat = ShaderMaterial.new()
	icing_mat.shader = preload("res://shaders/donut.gdshader")
	ArtStyle.with_outline(icing_mat)
	torus.material_override = icing_mat
	body.add_child(torus)
	var deck := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.06
	cm.bottom_radius = 1.06
	cm.height = 0.12
	cm.radial_segments = 28
	deck.mesh = cm
	deck.position.y = 0.22
	deck.material_override = Meshes.plain_mat(Color(0.79, 0.54, 0.24))
	body.add_child(deck)
	# sprinkles on the icing
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cap := CapsuleMesh.new()
	cap.radius = 0.035
	cap.height = 0.16
	cap.radial_segments = 6
	cap.rings = 1
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.roughness = 0.5
	cap.material = sm
	mm.mesh = cap
	var cols := [Color(1, 1, 1), Color(1, 0.82, 0.25), Color(0.31, 0.76, 0.97), Color(0.49, 0.85, 0.34), Color(1, 0.42, 0.42), Color(0.7, 0.53, 1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	mm.instance_count = 70
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := 1.16 + rng.randf_range(-0.22, 0.22)
		var h := 0.4 + sqrt(max(0.0, 0.34 * 0.34 - pow(r - 1.16, 2))) - 0.01
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.3, 0.3))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, h, sin(a) * r)))
		mm.set_instance_color(i, cols[rng.randi() % cols.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	body.add_child(mmi)
	if Jungle.available():
		# the jungle pack's style: one low-poly faceted mesh (set in set_raft)
		torus.visible = false
		deck.visible = false
		mmi.visible = false
		low_donut = MeshInstance3D.new()
		body.add_child(low_donut)
	elif ArtStyle.style == 3:
		# voxel: the donut, deck and sprinkles rebuilt from blocks in one mesh
		torus.visible = false
		deck.visible = false
		mmi.visible = false
		voxel_donut = MeshInstance3D.new()
		body.add_child(voxel_donut)
	# soft shadow on the water
	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	q.orientation = PlaneMesh.FACE_Y
	shadow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _shadow_tex()
	m.albedo_color = Color(0.02, 0.1, 0.2, 0.55)
	shadow.material_override = m
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	seat_shadow = MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(1.7, 1.7)
	sq.orientation = PlaneMesh.FACE_Y
	seat_shadow.mesh = sq
	var sm2 := m.duplicate() as StandardMaterial3D
	sm2.albedo_color = Color(0.05, 0.08, 0.02, 0.5)
	seat_shadow.material_override = sm2
	seat_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(seat_shadow)

func _shadow_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func set_animal(id: String) -> void:
	if animal:
		animal.queue_free()
	if not ResourceLoader.exists("res://assets/animals/%s.glb" % id):
		id = "pig" # a rider whose model isn't in this build yet
	var scene: PackedScene = load("res://assets/animals/%s.glb" % id)
	animal = scene.instantiate()
	var tex := _albedo_texture(animal)
	if ArtStyle.style == 3 and tex == null:
		# rebuild the model from blocks
		var mis := animal.find_children("*", "MeshInstance3D", true, false)
		if not mis.is_empty():
			var mi: MeshInstance3D = mis[0]
			var merged := _merged(animal)
			for other in mis:
				other.queue_free()
			var vm := MeshInstance3D.new()
			vm.mesh = ArtStyle.voxelize(merged, 20.0)
			animal.add_child(vm)
	animal.position.y = _animal_y
	animal.scale = Vector3.ONE * ANIMAL_SCALE
	animal.rotation.y = PI # the models face +z; we ride towards -z
	body.add_child(animal)
	if tex:
		# a textured model (made in Meshy): keep its mesh and texture, light it like the hero
		for mi in animal.find_children("*", "MeshInstance3D", true, false):
			if Jungle.available():
				(mi as MeshInstance3D).material_override = LowPolyStyle.textured(tex)
		return
	if Jungle.available():
		# low-poly, faceted, lit like the jungle; no outline
		for mi in animal.find_children("*", "MeshInstance3D", true, false):
			var key := "%s/%s" % [id, mi.name]
			if not _low_animals.has(key):
				# Fart Rafting models get simplified; ones made low-poly (Meshy, baked) are faceted as they are
				var m: Mesh = (mi as MeshInstance3D).mesh
				var low := m.get_faces().size() / 3 <= 4000
				_low_animals[key] = LowPolyStyle.simplify(m, 1.0 if low else 0.3)
			(mi as MeshInstance3D).mesh = _low_animals[key]
			(mi as MeshInstance3D).material_override = null
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/world.gdshader")
	mat.set_shader_parameter("curved", false)
	mat.set_shader_parameter("roughness", 0.7)
	mat.set_shader_parameter("rim_strength", 0.25)
	ArtStyle.with_outline(mat)
	for mi in animal.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat

## The model's base-colour texture, if it has one (vertex-coloured models don't).
func _albedo_texture(root: Node) -> Texture2D:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for sidx in m.get_surface_count():
			var mat := m.surface_get_material(sidx) as BaseMaterial3D
			if mat and mat.albedo_texture:
				return mat.albedo_texture
	return null

## All of a model's meshes in one, in the model's space (for the voxel style).
func _merged(root: Node3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		var xf: Transform3D = root.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform if root.is_inside_tree() else (mi as MeshInstance3D).transform
		for sidx in m.get_surface_count():
			st.append_from(m, sidx, xf)
	return st.commit()

func set_raft(id: String) -> void:
	var d := Save.raft_def(id)
	icing_mat.set_shader_parameter("icing", d.icing)
	icing_mat.set_shader_parameter("dough", d.dough)
	var bamboo: bool = d.get("kind", "donut") == "bamboo"
	_animal_y = 0.33 if bamboo else 0.06
	if animal:
		animal.position.y = _animal_y
	seat_shadow.position.y = _animal_y + 0.03
	seat_shadow.visible = bamboo # the donut's hole has its own deck
	if low_donut:
		low_donut.mesh = LowPolyStyle.bamboo_raft(d.icing, d.dough) if bamboo else LowPolyStyle.donut(d.icing, d.dough)
	if voxel_donut:
		voxel_donut.mesh = _voxel_donut(d.icing, d.dough)
		voxel_donut.material_override = Meshes.mat("vc")

## Donut + deck + sprinkles as one coloured mesh, then turned into blocks.
func _voxel_donut(icing: Color, dough: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.5
	var arr := tm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var cols := [Color(1, 1, 1), Color(1, 0.82, 0.25), Color(0.31, 0.76, 0.97), Color(0.49, 0.85, 0.34)]
	for i in idx:
		var v := verts[i]
		var a := atan2(v.z, v.x)
		var drip := 0.02 + 0.06 * sin(a * 9.0)
		var c := icing if v.y > drip else dough
		if v.y > 0.25 and int(floor(a * 12.0)) % 5 == 0:
			c = cols[int(floor(a * 7.0 + 10.0)) % cols.size()]
		st.set_color(c)
		st.add_vertex(v + Vector3(0, 0.4, 0))
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.12
	var ca := cm.get_mesh_arrays()
	var cv: PackedVector3Array = ca[Mesh.ARRAY_VERTEX]
	for i in (ca[Mesh.ARRAY_INDEX] as PackedInt32Array):
		st.set_color(Color(0.79, 0.54, 0.24))
		st.add_vertex(cv[i] + Vector3(0, 0.22, 0))
	return ArtStyle.voxelize(st.commit(), 24.0)

func _puff_mesh(col: Color, size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_texture = Meshes.dot_texture()
	pm.albedo_color = col
	pm.vertex_color_use_as_albedo = true
	q.material = pm
	return q

func _build_fx() -> void:
	toot_fx = CPUParticles3D.new()
	toot_fx.emitting = false
	toot_fx.one_shot = true
	toot_fx.explosiveness = 0.85
	toot_fx.amount = 22
	toot_fx.lifetime = 0.9
	toot_fx.local_coords = false
	toot_fx.position = Vector3(0, 0.45, 0.75)
	toot_fx.direction = Vector3(0, -0.4, 1)
	toot_fx.spread = 50
	toot_fx.initial_velocity_min = 2.0
	toot_fx.initial_velocity_max = 5.0
	toot_fx.gravity = Vector3(0, 0.6, 0)
	toot_fx.damping_min = 2.0
	toot_fx.damping_max = 3.0
	toot_fx.scale_amount_min = 0.7
	toot_fx.scale_amount_max = 1.5
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.0))
	toot_fx.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 1.0, 0.35, 0.95))
	g.set_color(1, Color(0.55, 0.8, 0.3, 0.0))
	toot_fx.color_ramp = g
	toot_fx.mesh = _puff_mesh(Color(1, 1, 1), 0.9)
	tilt.add_child(toot_fx)
	rocket_fx = toot_fx.duplicate() as CPUParticles3D
	rocket_fx.one_shot = false
	rocket_fx.explosiveness = 0.0
	rocket_fx.amount = 30
	rocket_fx.lifetime = 0.55
	rocket_fx.direction = Vector3(0, -1, 0.25) # a jet down under the raft, not a cloud in the camera's face
	rocket_fx.spread = 18
	rocket_fx.initial_velocity_min = 7.0
	rocket_fx.initial_velocity_max = 11.0
	rocket_fx.scale_amount_min = 0.5
	rocket_fx.scale_amount_max = 1.0
	rocket_fx.position = Vector3(0, 0.0, 0.3)
	rocket_fx.emitting = false
	tilt.add_child(rocket_fx)

	splash_fx = CPUParticles3D.new()
	splash_fx.emitting = false
	splash_fx.one_shot = true
	splash_fx.explosiveness = 0.95
	splash_fx.amount = 64
	splash_fx.lifetime = 0.8
	splash_fx.local_coords = false
	splash_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	splash_fx.emission_ring_axis = Vector3.UP
	splash_fx.emission_ring_radius = 1.3
	splash_fx.emission_ring_inner_radius = 0.8
	splash_fx.emission_ring_height = 0.1
	splash_fx.direction = Vector3(0, 1, 0)
	splash_fx.spread = 35
	splash_fx.initial_velocity_min = 4.0
	splash_fx.initial_velocity_max = 8.5
	splash_fx.gravity = Vector3(0, -18, 0)
	splash_fx.scale_amount_min = 0.5
	splash_fx.scale_amount_max = 1.1
	splash_fx.mesh = _puff_mesh(Color(0.92, 0.98, 1.0, 0.9), 0.35)
	add_child(splash_fx)
	# bubbles rising while we're under (a dive)
	bubble_fx = CPUParticles3D.new()
	bubble_fx.emitting = false
	bubble_fx.amount = 24
	bubble_fx.lifetime = 0.45
	bubble_fx.local_coords = false
	bubble_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubble_fx.emission_sphere_radius = 0.8
	bubble_fx.direction = Vector3(0, 1, 0)
	bubble_fx.spread = 25
	bubble_fx.initial_velocity_min = 1.0
	bubble_fx.initial_velocity_max = 2.5
	bubble_fx.gravity = Vector3(0, 2, 0)
	bubble_fx.scale_amount_min = 0.25
	bubble_fx.scale_amount_max = 0.6
	bubble_fx.mesh = _puff_mesh(Color(0.9, 1.0, 1.0, 0.85), 0.3)
	bubble_fx.position.y = 0.15
	add_child(bubble_fx)

	wake_fx = CPUParticles3D.new()
	wake_fx.amount = 26
	wake_fx.lifetime = 0.6
	wake_fx.local_coords = false
	wake_fx.position = Vector3(0, 0.08, 0.6)
	wake_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wake_fx.emission_box_extents = Vector3(0.7, 0.02, 0.1)
	wake_fx.direction = Vector3(0, 0.6, 1)
	wake_fx.spread = 30
	wake_fx.initial_velocity_min = 2.0
	wake_fx.initial_velocity_max = 3.5
	wake_fx.gravity = Vector3(0, -9, 0)
	wake_fx.scale_amount_min = 0.5
	wake_fx.scale_amount_max = 1.0
	wake_fx.mesh = _puff_mesh(Color(0.95, 1.0, 1.0, 0.8), 0.3)
	add_child(wake_fx)
	wake_fx.emitting = false # spray only on lane changes now; the foam V is the wake (Keval: no constant bubbles)

	wake_mat = ShaderMaterial.new()
	wake_mat.shader = preload("res://shaders/wake.gdshader")
	wake = MeshInstance3D.new()
	wake.mesh = _wake_mesh()
	wake.material_override = wake_mat
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.top_level = true
	add_child(wake)

## Two foam arms spreading back from the stern (+z), ~8 m long. UV: u inner→outer edge, v stern→end.
func _wake_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 8.0
	var seg := 10
	for side in [-1.0, 1.0]:
		for i in seg:
			var quad := []
			for k in [i, i + 1]:
				var v := float(k) / seg
				var z := 0.7 + v * L
				var inner := 0.3 + v * L * 0.32
				var outer := 0.75 + v * L * 0.42
				quad.append([Vector3(side * inner, 0, z), Vector2(0, v)])
				quad.append([Vector3(side * outer, 0, z), Vector2(1, v)])
			for t in [[0, 1, 2], [1, 3, 2]]:
				for j in t:
					st.set_uv(quad[j][1])
					st.add_vertex(quad[j][0])
	return st.commit()

# ------------------------------------------------------------------ control
func reset() -> void:
	rocket_t = 0.0
	rocket_fall = false
	rocket_landed_t = 0.0
	lane = 1
	x = 0.0
	y = 0.0
	vy = 0.0
	grounded = true
	air_time = 0.0
	air_toots = 0
	flip = 0.0
	flipping = false
	gas_max = Save.tank_max()
	gas = gas_max
	boost_t = 0.0
	crashed = false
	stumble_t = 0.0
	duck_t = 0.0
	slammed = false
	land_t = 0.0
	toot_t = 0.0
	turn = 0.0
	_sway = 0.0
	_sway_v = 0.0
	y_vis = 0.0
	tilt.rotation = Vector3.ZERO
	tilt.position.y = 0.55
	visible = true
	_sync()

func move(dir: int) -> bool:
	var nl := clampi(lane + dir, 0, LANES - 1)
	if nl == lane:
		return false
	turn = float(dir)
	lane = nl
	return true

func head() -> float:
	return HEAD_DUCK if duck_t > 0.0 else HEAD_UP

## Swipe down: dive under the water (under bridges and fallen trees), slam down in the air.
var _was_diving := false
func duck() -> void:
	if crashed or rocket_t > 0.0 or rocket_fall:
		return
	if grounded:
		if duck_t <= 0.0:
			splash_fx.restart()
		duck_t = DUCK_TIME
		_was_diving = true
	else:
		slammed = true
		vy = min(vy, SLAM_V)

func lane_x(l: int) -> float:
	return (l - 1) * LANE_W

## Tap: a hop off the water. Free (no gas). In the air, only with an extra jump left (soda).
func jump() -> void:
	if crashed or rocket_t > 0.0 or rocket_fall:
		return
	if not grounded:
		if extra_jumps <= 0:
			return
		extra_jumps -= 1
		vy = JUMP_V * 0.95 * Save.jump_mult()
		slammed = false
		jumped.emit()
		return
	vy = JUMP_V * Save.jump_mult()
	grounded = false
	air_time = 0.0
	air_toots = 0
	flip = 0.0
	duck_t = 0.0
	jumped.emit()

## Swipe up: a toot boost, a quick burst of speed. Costs gas.
var boost_t := 0.0
func boost() -> void:
	if crashed:
		return
	if gas < BOOST_COST:
		no_gas.emit()
		return
	gas -= BOOST_COST
	boost_t = BOOST_TIME
	toot_t = 0.35
	tooted.emit(not grounded)
	toot_fx.restart()

## Whirlpool: spin round a few times.
var spin_t := 0.0
var spin_a := 0.0
func spin(t: float) -> void:
	spin_t = max(spin_t, t)

## Old name, kept for the dev bot.
func toot() -> void:
	jump()

## Beans: a toot rocket. Up high for `time` seconds, then a fall back to the water.
func rocket(time: float) -> void:
	rocket_t = time
	rocket_fall = false
	grounded = false
	vy = 0.0
	air_time = 0.0
	flip = 0.0
	duck_t = 0.0
	toot_t = 0.35

func launch(v: float = RAMP_V) -> void:
	if rocket_t > 0.0 or rocket_fall:
		return
	if not grounded:
		vy = max(vy, v * 0.7)
		return
	vy = v
	grounded = false
	duck_t = 0.0
	air_time = 0.0
	air_toots = 0
	flip = 0.0

## The water fell away under us (a waterfall's lip): same place on screen, now `drop` m above the new water.
func over_lip(drop: float, kick: float) -> void:
	y += drop
	if grounded:
		grounded = false
		air_time = 0.0
		air_toots = 0
		flip = 0.0
		duck_t = 0.0
	vy = max(vy, kick)

func slam() -> void:
	duck()

## Returns time until touchdown with the current vertical speed (ballistic).
func time_to_land() -> float:
	if grounded:
		return 0.0
	var disc := vy * vy + 2.0 * GRAVITY * y
	return (vy + sqrt(max(disc, 0.0))) / GRAVITY

func step(delta: float, hold: bool) -> void:
	_t += delta
	if crashed:
		_sync()
		return
	stumble_t = max(0.0, stumble_t - delta)
	boost_t = max(0.0, boost_t - delta)
	if spin_t > 0.0:
		spin_t -= delta
		spin_a += delta * 11.0
	else:
		spin_a = lerp_angle(spin_a, 0.0, 1.0 - exp(-8.0 * delta))
	duck_t = max(0.0, duck_t - delta)
	land_t = max(0.0, land_t - delta)
	toot_t = max(0.0, toot_t - delta)
	turn = move_toward(turn, 0.0, delta * 2.5)
	# lanes
	var tx := lane_x(lane)
	_lane_prev_x = x
	x = move_toward(x, tx, LANE_SPEED * delta)
	rocket_landed_t = max(0.0, rocket_landed_t - delta)
	# vertical
	if rocket_t > 0.0:
		rocket_t -= delta
		y = lerp(y, ROCKET_H, 1.0 - exp(-3.0 * delta))
		vy = 0.0
		air_time = 0.0
		flipping = false
		flip = move_toward(flip, round(flip / TAU) * TAU, ASSIST_RATE * delta)
		if rocket_t <= 0.0:
			rocket_t = 0.0
			rocket_fall = true # gravity takes over; untouchable until we're down
	elif not grounded:
		air_time += delta
		vy -= GRAVITY * delta
		y += vy * delta
		# flips: rotate while held (and there's gas), else roll on to the nearest upright
		flipping = hold
		if flipping:
			flip += FLIP_RATE * delta
			pass
		else:
			var target: float = round(flip / TAU) * TAU
			flip = move_toward(flip, target, ASSIST_RATE * delta)
		if y <= 0.0 and vy < 0.0:
			_land()
	else:
		flipping = false
		gas = min(gas_max, gas + GAS_REGEN * delta)
	_sync()

func _land() -> void:
	if rocket_fall:
		rocket_fall = false
		rocket_landed_t = 0.8
		air_time = 0.0
	y = 0.0
	vy = 0.0
	grounded = true
	var flips := int(round(flip / TAU))
	var err: float = abs(flip - flips * TAU)
	var grade := "clean"
	if err > 0.9:
		grade = "crash"
	elif flips > 0 and err < 0.4:
		grade = "perfect"
	elif flips > 0:
		grade = "sloppy"
	if grade != "crash":
		flip = 0.0
	land_t = 0.28
	if slammed:
		slammed = false
		duck_t = DUCK_TIME * 0.7
	splash_fx.restart()
	landed.emit(grade, flips, air_time)

func crash() -> void:
	crashed = true

func stumble() -> void:
	stumble_t = 0.9
	flip = 0.0

func _sync() -> void:
	position = Vector3(x, y + y_vis, 0)
	var dt: float = max(get_process_delta_time(), 0.001)
	var bob := 0.0 if not grounded else sin(_t * 3.1) * 0.05
	# a dive: down under the water fast, back up over the last 0.15 s with a splash
	var duck_k: float = smoothstep(0.0, 0.15, duck_t) * smoothstep(DUCK_TIME, DUCK_TIME - 0.1, duck_t)
	tilt.position.y = 0.55 + bob - duck_k * 1.7
	tilt.rotation.x += duck_k * 0.35
	if _was_diving and duck_t <= 0.0:
		_was_diving = false
		splash_fx.restart()
	bubble_fx.emitting = duck_k > 0.5
	var side_v: float = (x - _lane_prev_x) / dt
	var lean: float = clamp(-side_v * 0.025, -0.4, 0.4)
	if stumble_t > 0.0:
		lean += sin(stumble_t * 30.0) * 0.25 * stumble_t
	tilt.rotation.z = lerp(tilt.rotation.z, lean, 0.25)
	tilt.rotation.x = flip # backflip: nose up and over
	if grounded and not crashed:
		tilt.rotation.x = sin(_t * 2.3) * 0.04 - land_t * 0.5
	elif not grounded and not flipping and abs(fmod(flip, TAU)) < 0.01:
		# nose follows the arc a little
		tilt.rotation.x = clamp(-vy * 0.012, -0.2, 0.25)
	tilt.rotation.y = lerp(tilt.rotation.y, -turn * 0.35, 0.2) + spin_a
	if rocket_t > 0.0: # wobbling on a jet of toot
		tilt.rotation.z += sin(_t * 9.0) * 0.06
		tilt.rotation.x += 0.12 + sin(_t * 6.0) * 0.04
	shadow.global_position = Vector3(x, y_vis + 0.03, 0)
	var s: float = clamp(1.0 - y * 0.12, 0.25, 1.0)
	shadow.scale = Vector3(s, 1, s)
	rocket_fx.emitting = rocket_t > 0.0
	wake_fx.emitting = grounded and not crashed and absf(side_v) > 3.0 # a spray as we cut across
	wake.global_position = Vector3(x, y_vis + 0.04, 0)
	var on: float = 1.0 if grounded and not crashed and duck_t <= 0.0 else 0.0
	_wake_k = move_toward(_wake_k, on, dt * 4.0)
	wake_mat.set_shader_parameter("strength", _wake_k)
	if animal:
		# squash and stretch: stretch going up, squash on landing, flat when ducking, tucked in a flip,
		# a shaky strain while tooting
		var sq := 1.0
		if not grounded:
			sq = 1.0 + clamp(vy * 0.012, -0.08, 0.14)
		if land_t > 0.0:
			sq = 1.0 - sin(land_t / 0.28 * PI) * 0.28
		if duck_k > 0.0:
			sq = lerp(sq, 0.85, duck_k)
		if flipping:
			sq *= 0.9
		var w := 1.0 / sqrt(sq)
		animal.scale = animal.scale.lerp(Vector3(w, sq, w) * ANIMAL_SCALE, 0.35)
		var shake := 0.0
		if toot_t > 0.0:
			shake = sin(_t * 70.0) * 0.06 * toot_t / 0.35
		# riding: the animal is thrown against a lane change and swings back past upright (a spring), looks
		# into the turn, and bobs a beat behind the raft
		var dts := minf(dt, 0.05)
		_sway_v += ((lean * -0.9) - _sway) * 90.0 * dts - _sway_v * 9.0 * dts
		_sway += _sway_v * dts
		var hop := sin(_t * 3.1 - 0.9) * 0.05 if grounded and duck_k == 0.0 else 0.0
		animal.position.y = _animal_y + hop
		animal.rotation = Vector3(-toot_t * 0.6 + shake, PI + shake * 0.5 + turn * 0.4, _sway)
