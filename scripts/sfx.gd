class_name Sfx
extends RefCounted

## Carga y reproduccion centralizada de audio sintetizado.

static var _streams := {}
static var _loaded := false


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var names := [
		"pistol", "smg", "shotgun", "rocket", "explosion", "reload", "empty",
		"hit", "pickup", "hurt", "engine", "tire", "rain", "siren", "thunder",
		"crash", "ui", "heli", "music",
	]
	for n in names:
		var path := "res://audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)


static func get_stream(name: String) -> AudioStream:
	_ensure()
	return _streams.get(name)


static func loop(name: String) -> AudioStream:
	var s := get_stream(name)
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	return s


static func play_3d(parent: Node, name: String, pos: Vector3, volume_db := 0.0, pitch := 1.0, max_distance := 90.0) -> AudioStreamPlayer3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var s := get_stream(name)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.max_distance = max_distance
	p.unit_size = 10.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.panning_strength = 1.0
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
	return p


static func play_2d(parent: Node, name: String, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	if parent == null:
		return null
	var s := get_stream(name)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


static func make_loop_2d(parent: Node, name: String, volume_db := -12.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = loop(name)
	p.volume_db = volume_db
	p.autoplay = false
	parent.add_child(p)
	p.play()
	return p


static func make_loop_3d(parent: Node, name: String, volume_db := -10.0, max_distance := 50.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = loop(name)
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.unit_size = 8.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	parent.add_child(p)
	p.play()
	return p
