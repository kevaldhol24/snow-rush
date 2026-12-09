class_name CrocChase
extends MeshInstance3D
## The crocodile chasing the raft. Each bump raises `danger` one step and the croc closes in; one step more than
## the Helmet allows and it bites. Twelve seconds without a bump, or a toot boost, and it drops back a step.

const DANGER_COOL := 12.0 # seconds without a bump before the croc drops back one step
const FAR_Z := 14.0 # out of sight behind the camera

var danger := 0
var danger_t := 0.0
var z := 30.0
var intro := false # the start-of-run chase: no red screen for that

func _init() -> void:
	mesh = LowPolyStyle.croc() if Jungle.available() else RiverMeshes.croc()
	scale = Vector3.ONE * 0.85

## A new run: the croc starts right behind you, then drops back.
func start() -> void:
	danger = 1
	intro = true
	danger_t = DANGER_COOL - 5.0 # drops back after ~5 s, as before
	z = 4.0
	visible = true

## After a revive (or the dev never-die switch): calm, far behind.
func calm() -> void:
	danger = 0
	z = FAR_Z

## A toot boost: one step further back.
func drop_back() -> void:
	danger = max(0, danger - 1)

## A bump: one step closer. Returns true if that's one too many (the croc bites).
func close_in() -> bool:
	danger += 1
	danger_t = 0.0
	intro = false
	return danger > Save.hits_allowed()

## 0 = gone, 0.45 = following, 1 = one more bump and it bites. Drives the red screen edges.
func alarm() -> float:
	if danger == 0 or intro:
		return 0.0
	return 1.0 if danger >= Save.hits_allowed() else 0.45

## Follows the raft. Returns true when the croc is gone from view (clear the warning).
func step(delta: float, raft: Raft, run_time: float) -> bool:
	var cleared := false
	danger_t += delta
	if danger > 0 and danger_t > DANGER_COOL:
		danger -= 1
		danger_t = 0.0
		if danger == 0:
			cleared = true
	# the camera sees the water from z ~2.7 forward, so the croc's jaws only show when it's close
	var want := FAR_Z if danger == 0 else (2.9 if danger >= Save.hits_allowed() else 4.0)
	z = move_toward(z, want, 4.0 * delta)
	visible = z < 9.0
	position = Vector3(lerp(position.x, raft.x, 1.0 - exp(-2.5 * delta)), raft.y_vis - 0.12 + sin(run_time * 9.0) * 0.05, z)
	rotation.y = sin(run_time * 4.0) * 0.15
	# one bump from the bite: the croc snaps its head up at you
	rotation.x = -absf(sin(run_time * 7.0)) * 0.22 if danger >= Save.hits_allowed() else 0.0
	return cleared or (danger == 0 and z > 8.0)

## The bite after a croc death: lunges onto the raft. Returns true once the raft is swallowed.
func chomp(delta: float, raft: Raft) -> bool:
	z = move_toward(z, 1.2, 25.0 * delta)
	position = Vector3(raft.x, 0.2, z)
	return z <= 1.5
