class_name GameAudio
extends Node
## Music and sound effects: a looping music player, a small pool of one-shot players, and the toots
## (nine recordings, pitched by the animal, never the same one twice in a row).

const MAX_PLAYERS := 13

var sfx := {}
var toots: Array = []
var music: AudioStreamPlayer
var _pool: Array = []
var _last_toot := -1

func _ready() -> void:
	for i in 9:
		toots.append(load("res://assets/audio_toot/toot-%d.mp3" % (i + 1)))
	for n in ["pop", "splash", "pickup", "boing", "boost", "smash", "fall", "bump", "stall", "click"]:
		sfx[n] = load("res://assets/audio_toot/%s.mp3" % n)
	sfx["coin"] = load("res://assets/sounds/coin.ogg")
	sfx["whoosh"] = load("res://assets/sounds/whoosh.wav")
	music = AudioStreamPlayer.new()
	music.volume_db = -12.0
	add_child(music)

## Plays a looping track from assets/audio_toot (no restart if it's already playing); stops when music is off.
func play_music(track: String) -> void:
	if not Save.music_on:
		music.stop()
		return
	var path := "res://assets/audio_toot/%s.mp3" % track
	if music.stream and music.stream.resource_path == path and music.playing:
		return
	var s: AudioStreamMP3 = load(path)
	s.loop = true
	music.stream = s
	music.play()

func stop_music() -> void:
	music.stop()

func pause_music(paused: bool) -> void:
	music.stream_paused = paused

func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if not Save.sound_on or not sfx.has(n):
		return
	_play(sfx[n], vol, pitch)

## A random toot in the current animal's voice; `big` is the boost (lower, louder).
func toot(big: bool) -> void:
	if not Save.sound_on:
		return
	var i := randi() % toots.size()
	if i == _last_toot:
		i = (i + 1) % toots.size()
	_last_toot = i
	var pitch: float = Save.animal_def().pitch * randf_range(0.92, 1.08) * (0.9 if big else 1.05)
	_play(toots[i], -4.0 if big else -7.0, pitch)

func _play(stream: AudioStream, vol: float, pitch: float) -> void:
	var p: AudioStreamPlayer = null
	for q in _pool:
		if not q.playing:
			p = q
			break
	if p == null:
		if _pool.size() >= MAX_PLAYERS:
			return
		p = AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	p.stream = stream
	p.volume_db = vol
	p.pitch_scale = pitch
	p.play()
