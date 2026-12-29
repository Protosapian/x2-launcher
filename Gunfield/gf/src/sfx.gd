class_name Sfx
static var host: Node
static var bank := {}

static func get_stream(n: String) -> AudioStream:
	if not bank.has(n):
		bank[n] = load("res://a/snd/%s.wav" % n)
	return bank[n]

static func play(n: String, db := 0., pitch := 1.) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = get_stream(n)
	p.volume_db = db
	p.pitch_scale = pitch
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

static func at(n: String, pos: Vector3, db := 0., pitch := 1., dist := 6.) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = get_stream(n)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = dist
	p.max_distance = 400.
	host.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
