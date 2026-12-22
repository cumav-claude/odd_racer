extends Node
## Autoload "Sfx": sound effects and music.

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _song := ""
var _cache := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "Sound"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Sound"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	apply_volume()

func apply_volume() -> void:
	for pair: Array in [["Music", Game.volume_music * 0.6], ["Sound", Game.volume_sound]]:
		var b := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(b, linear_to_db(maxf(pair[1], 0.0001)))

func stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		_cache[sound] = load("res://game/audio/%s.wav" % sound)
	return _cache[sound]

func play(sound: String, volume := 1.0, pitch := 1.0) -> void:
	if volume < 0.03:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream(sound)
	p.volume_db = linear_to_db(volume)
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()

## Louder when it happens close to the camera.
func at(sound: String, where: Vector3, volume := 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var d := cam.global_position.distance_to(where)
		play(sound, volume * clampf(1.15 - d / 75.0, 0.0, 1.0))

## A looping player that belongs to the caller.
func loop(sound: String) -> AudioStreamPlayer:
	var s: AudioStreamWAV = stream(sound).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Sound"
	p.volume_db = -60.0
	p.autoplay = true
	return p

func music(song: String, pitch := 1.0) -> void:
	_music.pitch_scale = pitch
	if song == _song:
		return
	_song = song
	_music.stop()
	if song != "":
		var s: AudioStreamOggVorbis = load("res://game/audio/%s.ogg" % song)
		s.loop = true
		_music.stream = s
		_music.play()
