class_name Nature
extends RefCounted
## Quaternius Ultimate Stylized Nature (CC0) models: loads an FBX once, merges its meshes into one
## ArrayMesh (one surface per material, in the model's own space) with our nature shader on each surface.
## Catalogue generated from the pack's Godot prefabs and materials (see docs/ASSETS.md).

const MATS := {"MapleTree_Bark": {"tex": "MapleTree_Bark.png", "color": [1, 1, 1, 1], "cutout": false}, "PineTree_Bark": {"tex": "PineTree_Bark.png", "color": [1, 1, 1, 1], "cutout": false}, "PineTree_Leaves": {"tex": "PineTree_Leaves.png", "color": [0.415342, 0.555995, 0.295445, 1.0], "cutout": true}, "MapleTree_Leaves": {"tex": "MapleTree_Leaves.png", "color": [1, 1, 1, 1], "cutout": true}, "PalmTree_Trunk": {"tex": "PalmTree_Trunk.png", "color": [1, 1, 1, 1], "cutout": false}, "Rocks": {"tex": "Rocks.png", "color": [1, 1, 1, 1], "cutout": false}, "BirchTree_Bark": {"tex": "BirchTree_Bark.png", "color": [1, 1, 1, 1], "cutout": false}, "PalmTree_Leaves": {"tex": "PalmTree_Leaves.png", "color": [1, 1, 1, 1], "cutout": true}, "Bush_Leaves": {"tex": "Bush_Leaves.png", "color": [1, 1, 1, 1], "cutout": true}, "Flowers": {"tex": "Flowers.png", "color": [1, 1, 1, 1], "cutout": true}, "BirchTree_Leaves": {"tex": "BirchTree_Leaves.png", "color": [1, 1, 1, 1], "cutout": true}, "Grass": {"tex": "Grass.png", "color": [1, 1, 1, 1], "cutout": false}, "NormalTree_Bark": {"tex": "NormalTree_Bark.png", "color": [1, 1, 1, 1], "cutout": false}, "NormalTree_Leaves": {"tex": "NormalTree_Leaves.png", "color": [1, 1, 1, 1], "cutout": true}}
const PREFABS := {"Flower_3_Clump": {"0": "Flowers"}, "MapleTree_1": {"0": "MapleTree_Bark", "1": "MapleTree_Leaves"}, "Bush_Large_Flowers": {"0": "Bush_Leaves", "1": "Flowers"}, "Flower_5_Clump": {"0": "Flowers"}, "Bush_Large": {"0": "Bush_Leaves"}, "DeadTree_3": {"0": "MapleTree_Bark"}, "NormalTree_4": {"0": "NormalTree_Bark", "1": "NormalTree_Leaves"}, "Rock_4": {"0": "Rocks"}, "Petals_3": {"0": "Flowers"}, "Rock_3": {"0": "Rocks"}, "NormalTree_5": {"0": "NormalTree_Bark", "1": "NormalTree_Leaves"}, "BirchTree_5": {"0": "BirchTree_Bark", "1": "BirchTree_Leaves"}, "MapleTree_4": {"0": "MapleTree_Bark", "1": "MapleTree_Leaves"}, "PalmTree_5": {"0": "PalmTree_Trunk", "1": "PalmTree_Leaves"}, "Petals_1": {"0": "Flowers"}, "Grass_Large": {"0": "Grass"}, "Flower_1": {"0": "Flowers"}, "Grass_Small": {"0": "Grass"}, "Rock_1": {"0": "Rocks"}, "PalmTree_2": {"0": "PalmTree_Trunk", "1": "PalmTree_Leaves"}, "BirchTree_2": {"0": "BirchTree_Bark", "1": "BirchTree_Leaves"}, "Flower_4_Clump": {"0": "Flowers"}, "DeadTree_6": {"0": "MapleTree_Bark"}, "DeadTree_1": {"0": "MapleTree_Bark"}, "DeadTree_5": {"0": "MapleTree_Bark"}, "Plant_Flowers": {"0": "Flowers"}, "Flower_1_Clump": {"0": "Flowers"}, "Rock_5": {"0": "Rocks"}, "PalmTree_3": {"0": "PalmTree_Trunk", "1": "PalmTree_Leaves"}, "DeadTree_8": {"0": "MapleTree_Bark"}, "Bush": {"0": "Bush_Leaves"}, "MapleTree_3": {"0": "MapleTree_Bark", "1": "MapleTree_Leaves"}, "NormalTree_2": {"0": "NormalTree_Bark", "1": "NormalTree_Leaves"}, "DeadTree_4": {"0": "MapleTree_Bark"}, "BirchTree_3": {"0": "BirchTree_Bark", "1": "BirchTree_Leaves"}, "Flower_2": {"0": "Flowers"}, "DeadTree_10": {"0": "MapleTree_Bark"}, "Plant_2": {"0": "Flowers"}, "Bush_Small_Flowers": {"0": "Bush_Leaves", "1": "Flowers"}, "Petals_2": {"0": "Flowers"}, "Bush_Small": {"0": "Bush_Leaves"}, "PineTree_2": {"0": "PineTree_Bark", "1": "PineTree_Leaves"}, "PineTree_1": {"0": "PineTree_Bark", "1": "PineTree_Leaves"}, "Flower_2_Clump": {"0": "Flowers"}, "PineTree_5": {"0": "PineTree_Bark", "1": "PineTree_Leaves"}, "Bush_Flowers": {"0": "Bush_Leaves", "1": "Flowers"}, "Plant_1": {"0": "Flowers"}, "NormalTree_1": {"0": "NormalTree_Bark", "1": "NormalTree_Leaves"}, "MapleTree_5": {"0": "MapleTree_Bark", "1": "MapleTree_Leaves"}, "PineTree_4": {"0": "PineTree_Bark", "1": "PineTree_Leaves"}, "DeadTree_2": {"0": "MapleTree_Bark"}, "NormalTree_3": {"0": "NormalTree_Bark", "1": "NormalTree_Leaves"}, "MapleTree_2": {"0": "MapleTree_Bark", "1": "MapleTree_Leaves"}, "BirchTree_1": {"0": "BirchTree_Bark", "1": "BirchTree_Leaves"}, "DeadTree_7": {"0": "MapleTree_Bark"}, "Grass_Large_Extruded": {"0": "Grass"}, "Petals_4": {"0": "Flowers"}, "PineTree_3": {"0": "PineTree_Bark", "1": "PineTree_Leaves"}, "BirchTree_4": {"0": "BirchTree_Bark", "1": "BirchTree_Leaves"}, "PalmTree_1": {"0": "PalmTree_Trunk", "1": "PalmTree_Leaves"}, "DeadTree_9": {"0": "MapleTree_Bark"}, "PalmTree_4": {"0": "PalmTree_Trunk", "1": "PalmTree_Leaves"}, "Rock_2": {"0": "Rocks"}}

static var _cache := {}
static var _mats := {}

## A material for one of the pack's materials; `rock_tex` swaps the rocks' texture (Rocks_Red_Desert.png...).
static func material(name: String, rock_tex := "") -> ShaderMaterial:
	var key := name + rock_tex
	if _mats.has(key):
		return _mats[key]
	var md: Dictionary = MATS.get(name, {"tex": "", "color": [1, 1, 1, 1], "cutout": false})
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/nature.gdshader")
	var tex: String = rock_tex if rock_tex != "" and name == "Rocks" else md.tex
	if tex != "":
		m.set_shader_parameter("tex", load("res://assets/nature/textures/%s" % tex))
	var c: Array = md.color
	m.set_shader_parameter("tint", Color(c[0], c[1], c[2], c[3]))
	m.set_shader_parameter("cutout", md.cutout)
	m.set_shader_parameter("sway", 0.35 if md.cutout and name != "Flowers" else 0.0)
	_mats[key] = m
	return m

## The model `name` (e.g. "PineTree_3") as one mesh, sitting on y = 0, centred on x/z, `height` metres tall
## if given; `max_w` caps its footprint (whichever limit is hit first).
static func mesh(name: String, rock_tex := "", height := 0.0, max_w := 0.0) -> ArrayMesh:
	var key := "%s|%s|%.2f|%.2f" % [name, rock_tex, height, max_w]
	if _cache.has(key):
		return _cache[key]
	var scene: PackedScene = load("res://assets/nature/models/%s.fbx" % name)
	var root: Node3D = scene.instantiate()
	var surf: Dictionary = PREFABS.get(name, {})
	# gather every surface (mesh space -> model space)
	var parts := []
	var aabb := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		# the FBX nodes carry a 90° turn that the pack's own prefabs reset: the mesh data is already upright
		var xf := Transform3D.IDENTITY
		var m: Mesh = (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			parts.append([m, s, xf])
			var b := xf * m.get_aabb()
			aabb = b if first else aabb.merge(b)
			first = false
	root.free()
	var sc := 1.0
	if height > 0.0 and aabb.size.y > 0.0:
		sc = height / aabb.size.y
	var w: float = max(aabb.size.x, aabb.size.z)
	if max_w > 0.0 and w * sc > max_w:
		sc = max_w / w
	var c := aabb.get_center()
	var fix := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), Vector3(-c.x * sc, -aabb.position.y * sc, -c.z * sc))
	var out := ArrayMesh.new()
	for p in parts:
		var st := SurfaceTool.new()
		st.append_from(p[0], p[1], fix * p[2])
		st.commit(out)
		var mat_name: String = surf.get(str(p[1]), "Rocks")
		out.surface_set_material(out.get_surface_count() - 1, material(mat_name, rock_tex))
	_cache[key] = out
	return out
