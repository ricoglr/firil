extends Node
## Katmanlı müzik (hızlandıkça açılan 3 iz), efekt havuzu, ortam sesleri.
var pool: Array[AudioStreamPlayer] = []
var pi := 0
var cache := {}
var music: AudioStreamPlayer
var song := ""
var flow := 0.0
var amb: AudioStreamPlayer
var amb_w: AudioStreamPlayer
var last := {}
var duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Music", "Sfx"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for i in 14:
		var p := AudioStreamPlayer.new(); p.bus = "Sfx"; add_child(p); pool.append(p)
	music = AudioStreamPlayer.new(); music.bus = "Music"; add_child(music)
	amb = _loop("a_wind"); amb_w = _loop("a_water")
	apply()

func _loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = load("res://assets/audio/%s.ogg" % n); p.stream.loop = true; p.volume_db = -60.0; p.bus = "Sfx"
	add_child(p); return p

func apply() -> void:
	for a in [["Music", "music"], ["Sfx", "sfx"]]:
		var i := AudioServer.get_bus_index(a[0]); var v: float = Save.opt(a[1])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001))); AudioServer.set_bus_mute(i, v < 0.01)

func play(n: String, pitch := 1.0, db := 0.0, gap := 0.03) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -999)) < gap * 1000.0: return
	last[n] = now
	if not cache.has(n): cache[n] = load("res://assets/audio/s_%s.ogg" % n)
	var p := pool[pi]; pi = (pi + 1) % pool.size()
	p.stream = cache[n]; p.pitch_scale = pitch; p.volume_db = db; p.play()

func start(s: String) -> void:
	if s == song: return
	song = s; flow = 0.0
	if s == "": music.stop(); return
	var y := AudioStreamSynchronized.new(); y.stream_count = 3
	var i := 0
	for l in ["a", "b", "c"]:
		var o: AudioStreamOggVorbis = load("res://assets/audio/m_%s_%s.ogg" % [s, l]); o.loop = true
		y.set_sync_stream(i, o); i += 1
	music.stream = y; _mix(); music.play()

func _mix() -> void:
	var y := music.stream as AudioStreamSynchronized
	if y == null: return
	var full := song == "boss" or song == "menu"
	y.set_sync_stream_volume(0, -3.0)
	y.set_sync_stream_volume(1, -4.0 if full else lerpf(-16.0, -3.5, clampf(flow * 2.2, 0.0, 1.0)))
	y.set_sync_stream_volume(2, -9.0 if song == "boss" else lerpf(-60.0, -5.0, pow(clampf((flow - 0.35) / 0.55, 0.0, 1.0), 0.35)))
	duck = maxf(duck - 0.02, 0.0)
	music.volume_db = -duck * 12.0

func update(f: float, wind: float, water: float) -> void:
	flow = lerpf(flow, f, 0.04); _mix()
	_amb(amb, lerpf(-22.0, -3.0, wind)); _amb(amb_w, lerpf(-60.0, -8.0, sqrt(water)))
func _amb(p: AudioStreamPlayer, db: float) -> void:
	if not p.playing: p.play()
	p.volume_db = lerpf(p.volume_db, db, 0.06)
func quiet_ambience() -> void: amb.stop(); amb_w.stop()
