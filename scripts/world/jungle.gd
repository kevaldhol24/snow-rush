class_name Jungle
extends RefCounted
## Synty POLYGON Tropical Jungle (licensed: assets/jungle/ is never committed; CI fetches it from a private repo).
## `mesh(name, lod)` turns one of the pack's FBX models into one ArrayMesh at a chosen level of detail, with our
## jungle shader on each surface (the texture picked from Synty's material list, `mats.json`).
## Models keep Synty's own size (metres) and pivot (the base, centred).

const DIR := "res://assets/jungle/"
static var _mats := {}
static var _cache := {}
static var _materials := {}

static func available() -> bool:
	return FileAccess.file_exists(DIR + "mats.json")

## Per-texture look: tint, brightness, wind. Cards (the far billboards) are darker in the pack; lift them.
const LOOK := {
	"Leaf_Palm_01": {"tint": Color(0.88, 1.0, 0.78), "sway": 0.12},
	"Leaf_Fern_01": {"tint": Color(1.25, 1.3, 1.1), "sway": 0.1},
	"Leaf_Banana_01": {"sway": 0.12},
	"Leaf_Detailed_01": {"sway": 0.08},
	"Leaf_Square_01": {"sway": 0.08},
	"Leaf_Fan_01": {"sway": 0.08},
	"Grass_01": {"tint": Color(1.5, 1.5, 1.25), "sway": 0.16},
	"Grass_Mid_01": {"tint": Color(1.4, 1.4, 1.2), "sway": 0.14},
	"Grass_Short_01": {"tint": Color(1.4, 1.4, 1.2), "sway": 0.1},
	"GroundCover_01": {"tint": Color(1.3, 1.3, 1.1)},
	"Flowers_01": {"sway": 0.06},
	"leafPatch_02": {"tint": Color(0.72, 0.92, 0.5), "sway": 0.06},
	"leafPatch_03": {"tint": Color(0.75, 0.92, 0.55), "sway": 0.06},
	"pohutukawaLeaf": {"sway": 0.05},
	# far cards: tinted to the full models' average leaf colour (measured), little light through them
	"treeForest_01": {"tint": Color(0.88, 1.12, 0.6), "card": true},
	"treeForest_02": {"tint": Color(0.88, 1.12, 0.6), "card": true},
	"treeForest_03": {"tint": Color(0.88, 1.12, 0.6), "card": true},
	"treePalm_01": {"tint": Color(1.0, 1.15, 0.9), "card": true},
	"treePalm_02": {"tint": Color(1.0, 1.15, 0.9), "card": true},
	"treeBanana_01": {"tint": Color(1.0, 1.1, 0.9), "card": true},
	"bush_palm_01": {"tint": Color(1.0, 1.1, 0.9), "card": true},
}

static func _load_mats() -> void:
	if not _mats.is_empty():
		return
	var f := FileAccess.open(DIR + "mats.json", FileAccess.READ)
	_mats = JSON.parse_string(f.get_as_text())

static func _tex(n: String) -> Texture2D:
	var p := DIR + "tex/" + n + ".png"
	if ResourceLoader.exists(p):
		return load(p)
	return load(DIR + "tex/PolygonNatureBiomes_Tropical_Texture_01.png")

## The material for one of Synty's slots.
static func material(slot: Dictionary) -> ShaderMaterial:
	var leaf: String = slot.get("Leaf_Texture", "")
	var trunk: String = slot.get("Trunk_Texture", "")
	var albedo: String = slot.get("Albedo", "")
	var rock: String = slot.get("Triplanar_Texture_Side", "")
	var mode := 0
	var main := "PolygonNatureBiomes_Tropical_Texture_01"
	if rock != "":
		mode = 3
		main = rock
	elif leaf != "" and trunk != "" and leaf != trunk:
		mode = 1
		main = leaf
	elif leaf != "" and leaf != "PolygonNatureBiomes_Tropical_Texture_01":
		mode = 2 # leaf only, or a card (leaf = trunk = the card)
		main = leaf
	elif albedo != "":
		main = albedo
	var key := "%d|%s|%s" % [mode, main, trunk]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/jungle.gdshader")
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("tex", _tex(main))
	if mode == 1:
		m.set_shader_parameter("trunk_tex", _tex(trunk))
	if mode == 3:
		m.set_shader_parameter("moss_amount", 0.6)
		m.set_shader_parameter("tint", Color(1.3, 1.08, 0.84)) # warm sandstone, as in the pack's shots
	var look: Dictionary = LOOK.get(main, {})
	if mode != 3:
		m.set_shader_parameter("tint", look.get("tint", Color(1, 1, 1)))
	m.set_shader_parameter("sway", look.get("sway", 0.0))
	if look.get("card", false):
		m.set_shader_parameter("translucency", 0.12)
	_materials[key] = m
	return m

static func _lod_of(n: String) -> int:
	var i := n.rfind("_LOD")
	return int(n.substr(i + 4)) if i >= 0 else -1

static func _part_of(n: String) -> String:
	var i := n.rfind("_LOD")
	return n.substr(0, i) if i >= 0 else n

## `name` without "SM_" or ".fbx" (e.g. "Env_Tree_Palm_01"). `lod`: the level wanted; parts that stop before
## it are dropped when another part reaches it (a tree's far card has no separate branches). `scale` multiplies.
static func mesh(name: String, lod := 1, scale := 1.0) -> ArrayMesh:
	var key := "%s|%d|%.3f" % [name, lod, scale]
	if _cache.has(key):
		return _cache[key]
	_load_mats()
	var path := DIR + "fbx/SM_" + name + ".fbx"
	if not ResourceLoader.exists(path):
		path = DIR + "fbx/" + name + ".fbx"
	var root: Node = (load(path) as PackedScene).instantiate()
	var parts := {} # part -> {lod -> MeshInstance3D}
	var reach := false
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		var p := _part_of(n)
		var l := _lod_of(n)
		if not parts.has(p):
			parts[p] = {}
		parts[p][l] = mi
		if l == lod:
			reach = true
	var out := ArrayMesh.new()
	var fix := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), Vector3.ZERO)
	for p in parts:
		var lods: Dictionary = parts[p]
		var pick := -2
		for l in lods:
			if l <= lod and l > pick:
				pick = l
		if pick == -2:
			continue
		if reach and pick != lod and pick != -1:
			continue
		var mi: MeshInstance3D = lods[pick]
		var slots: Array = _mats.get(String(mi.name), [])
		if slots.is_empty() and String(mi.name).contains("Leaves"):
			# the material list skips the banana trees' leaves
			slots = [{"Leaf_Texture": "Leaf_Banana_01" if name.contains("Banana") else "leafPatch_02"}]
		for s in mi.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, s, fix)
			st.commit(out)
			var slot: Dictionary = slots[s] if s < slots.size() else (slots[0] if slots.size() else {})
			out.surface_set_material(out.get_surface_count() - 1, material(slot))
	root.free()
	_cache[key] = out
	return out

## Triangles in a mesh (for the budget read-out in the gallery).
static func tris(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t
