class_name DecorBatch
extends Node3D
## Bank scenery drawn in batches: one MultiMeshInstance3D per (mesh, 25 m chunk of river), so a chunk's trees of a
## kind cost one draw call. Instances live at their absolute river distance (z = -d, y = their level), and the
## whole node moves (z = dist, y = -ref) each frame, so nothing is rewritten per frame. Chunks behind the camera
## are freed; chunks past `view` metres ahead stay hidden until the raft gets near (they're built early, as the
## river streams 175 m ahead).

const CHUNK := 40.0
const NEAR := 30.0 # tier "near" models show closer than this, tier "far" (their cards) further
var cap := 16 # slots per mesh per chunk
var view := 80.0
var _chunks := {} # "key|chunk" -> {mmi, n, c, tier}
var tiers := {} # key -> 1 near only, 2 far only (none = always)
var shadow_keys := {} # keys whose models cast shadows (the big trees)

func _get_chunk(key: String, mesh: Mesh, c: int, y := 0.0) -> Dictionary:
	var id := "%s|%d" % [key, c]
	if _chunks.has(id):
		return _chunks[id]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow_keys.has(key) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the chunk's own box: the camera culls it like any mesh
	# the river drops 7 m at each waterfall: the box sits at this stretch's height, or after a few falls the
	# scenery would be culled as out of sight
	mmi.custom_aabb = AABB(Vector3(-110, y - 40.0, -(c + 1) * CHUNK - 20.0), Vector3(220, 130, CHUNK + 40.0))
	mmi.visible = false
	add_child(mmi)
	var s := {"mmi": mmi, "n": 0, "c": c, "tier": tiers.get(key, 0)}
	_chunks[id] = s
	return s

func add(key: String, mesh: Mesh, d: float, x: float, y: float, rot: float, scale: float) -> void:
	add_basis(key, mesh, d, Vector3(x, y, -d), Basis(Vector3.UP, rot).scaled(Vector3.ONE * scale))

func add_basis(key: String, mesh: Mesh, d: float, pos: Vector3, b: Basis) -> void:
	var s := _get_chunk(key, mesh, int(floor(d / CHUNK)), pos.y)
	if s.n >= cap:
		return
	var mm: MultiMesh = (s.mmi as MultiMeshInstance3D).multimesh
	mm.set_instance_transform(s.n, Transform3D(b, pos))
	s.n += 1
	mm.visible_instance_count = s.n

func clear() -> void:
	for k in _chunks:
		_chunks[k].mmi.queue_free()
	_chunks.clear()

func follow(dist: float, ref: float) -> void:
	position = Vector3(0, -ref, dist)
	var gone := []
	for k in _chunks:
		var s: Dictionary = _chunks[k]
		var c0: float = s.c * CHUNK
		if c0 + CHUNK < dist - 12.0:
			gone.append(k)
		else:
			var mid := c0 + CHUNK * 0.5 - dist
			match int(s.tier):
				1: s.mmi.visible = mid < NEAR
				2: s.mmi.visible = mid >= NEAR and c0 < dist + view
				_: s.mmi.visible = c0 < dist + view
	for k in gone:
		_chunks[k].mmi.queue_free()
		_chunks.erase(k)

## Dev: triangles drawn per model (visible chunks), biggest first.
func stats() -> String:
	var per := {}
	for k in _chunks:
		var s: Dictionary = _chunks[k]
		if not s.mmi.visible:
			continue
		var key: String = k.split("|")[0]
		per[key] = per.get(key, 0) + Jungle.tris(s.mmi.multimesh.mesh) * s.n
	var keys := per.keys()
	keys.sort_custom(func(a, b): return per[a] > per[b])
	var out := []
	for k in keys.slice(0, 12):
		out.append("%s=%dk" % [k, per[k] / 1000])
	return " ".join(out)

func draw_calls() -> int:
	var n := 0
	for k in _chunks:
		if _chunks[k].mmi.visible:
			n += 1
	return n
