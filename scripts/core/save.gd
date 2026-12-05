extends Node
## Toot Run save + shop catalogue (prototype). Autoload "Save".

const PATH := "user://toot_save.cfg"

## Animals from Fart Rafting (assets/animals/*.glb, exported from TootRapids src/world/Animals.ts).
const ANIMALS := [
	{"id": "pig", "name": "Pig", "price": 0, "pitch": 1.0},
	{"id": "frog", "name": "Frog", "price": 500, "pitch": 1.25},
	{"id": "penguin", "name": "Penguin", "price": 800, "pitch": 1.15},
	{"id": "sheep", "name": "Sheep", "price": 1200, "pitch": 1.05},
	{"id": "bunny", "name": "Bunny", "price": 1800, "pitch": 1.35},
	{"id": "cat", "name": "Cat", "price": 2500, "pitch": 1.2},
	{"id": "fox", "name": "Fox", "price": 3500, "pitch": 1.1},
	{"id": "bear", "name": "Bear", "price": 5000, "pitch": 0.8},
	{"id": "hippo", "name": "Hippo", "price": 7000, "pitch": 0.7},
	{"id": "panda", "name": "Panda", "price": 9000, "pitch": 0.85},
]

const RAFTS := [
	{"id": "strawberry", "name": "Strawberry", "price": 0, "icing": Color(1.0, 0.55, 0.72), "dough": Color(0.93, 0.68, 0.38)},
	{"id": "mint", "name": "Mint", "price": 400, "icing": Color(0.55, 0.95, 0.78), "dough": Color(0.93, 0.68, 0.38)},
	{"id": "lemon", "name": "Lemon", "price": 900, "icing": Color(1.0, 0.92, 0.35), "dough": Color(0.93, 0.68, 0.38)},
	{"id": "choc", "name": "Chocolate", "price": 1600, "icing": Color(0.42, 0.24, 0.14), "dough": Color(0.96, 0.76, 0.48)},
	{"id": "blueberry", "name": "Blueberry", "price": 2600, "icing": Color(0.45, 0.55, 1.0), "dough": Color(0.93, 0.68, 0.38)},
]

## Stat upgrades: kept to four on purpose (everything else is cosmetic).
const UPGRADES := [
	{"id": "tank", "name": "Toot Tank", "desc": "Bigger toot meter", "max": 5},
	{"id": "power", "name": "Toot Power", "desc": "Higher toot jumps", "max": 5},
	{"id": "magnet", "name": "Bean Magnet", "desc": "Longer coin magnet", "max": 5},
	{"id": "helmet", "name": "Helmet", "desc": "Shrug off one more bump", "max": 2},
]

var coins := 0
var best := 0
var best_dist := 0
var animal := "pig"
var raft := "strawberry"
var owned_animals := ["pig"]
var owned_rafts := ["strawberry"]
var levels := {"tank": 0, "power": 0, "magnet": 0, "helmet": 0}
var total_runs := 0
var sound_on := true
var music_on := true
var settings := {"fps": false, "quality": 1, "density": 1, "dev_revive": false, "dev_no_obstacles": true}

func _ready() -> void:
	load_data()

func load_data() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	coins = cf.get_value("p", "coins", 0)
	best = cf.get_value("p", "best", 0)
	best_dist = cf.get_value("p", "best_dist", 0)
	animal = cf.get_value("p", "animal", "pig")
	raft = cf.get_value("p", "raft", "strawberry")
	owned_animals = cf.get_value("p", "owned_animals", ["pig"])
	owned_rafts = cf.get_value("p", "owned_rafts", ["strawberry"])
	var lv: Dictionary = cf.get_value("p", "levels", {})
	for k in levels.keys():
		levels[k] = int(lv.get(k, 0))
	total_runs = cf.get_value("p", "runs", 0)
	sound_on = cf.get_value("p", "sound", true)
	music_on = cf.get_value("p", "music", true)
	var st: Dictionary = cf.get_value("p", "settings", {})
	for k in settings.keys():
		if st.has(k):
			settings[k] = st[k]
	settings.density = clampi(int(settings.get("density", 1)), 1, 3) # the phone test went up to 8

func save_data() -> void:
	var cf := ConfigFile.new()
	cf.set_value("p", "version", 1)
	cf.set_value("p", "coins", coins)
	cf.set_value("p", "best", best)
	cf.set_value("p", "best_dist", best_dist)
	cf.set_value("p", "animal", animal)
	cf.set_value("p", "raft", raft)
	cf.set_value("p", "owned_animals", owned_animals)
	cf.set_value("p", "owned_rafts", owned_rafts)
	cf.set_value("p", "levels", levels)
	cf.set_value("p", "runs", total_runs)
	cf.set_value("p", "sound", sound_on)
	cf.set_value("p", "music", music_on)
	cf.set_value("p", "settings", settings)
	cf.save(PATH)

# ------------------------------------------------------------------ stats
func tank_max() -> float:
	return 100.0 + 20.0 * levels.tank

func jump_mult() -> float:
	return 1.0 + 0.06 * levels.power

func magnet_time() -> float:
	return 6.0 + 2.0 * levels.magnet

func hits_allowed() -> int:
	return 1 + levels.helmet # bumps you can take before the croc gets you

func animal_def(id: String = "") -> Dictionary:
	var want := animal if id == "" else id
	for a in ANIMALS:
		if a.id == want:
			return a
	return ANIMALS[0]

func raft_def(id: String = "") -> Dictionary:
	var want := raft if id == "" else id
	for r in RAFTS:
		if r.id == want:
			return r
	return RAFTS[0]

func upgrade_def(id: String) -> Dictionary:
	for u in UPGRADES:
		if u.id == id:
			return u
	return {}

func upgrade_cost(id: String) -> int:
	var l: int = levels[id]
	var base := 1500 if id == "helmet" else 300
	return int(round(base * pow(l + 1, 1.6) / 10.0) * 10)

func try_upgrade(id: String) -> bool:
	var u := upgrade_def(id)
	if levels[id] >= u.max:
		return false
	var c := upgrade_cost(id)
	if coins < c:
		return false
	coins -= c
	levels[id] += 1
	save_data()
	return true

func try_animal(id: String) -> bool:
	if id in owned_animals:
		animal = id
		save_data()
		return true
	var d := animal_def(id)
	if coins < d.price:
		return false
	coins -= d.price
	owned_animals.append(id)
	animal = id
	save_data()
	return true

func try_raft(id: String) -> bool:
	if id in owned_rafts:
		raft = id
		save_data()
		return true
	var d := raft_def(id)
	if coins < d.price:
		return false
	coins -= d.price
	owned_rafts.append(id)
	raft = id
	save_data()
	return true
