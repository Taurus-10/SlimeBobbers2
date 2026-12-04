extends Node

const RATE := 22050
const SINE := 0
const SQUARE := 1
const SAW := 2
const NOISE := 3

const AUDIO_DIR := "res://audio/"

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_all()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func play(sfx: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream: AudioStream = _sounds.get(sfx)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.05, pitch * randf_range(0.96, 1.04))
	p.play()


func _tone(dur: float, f0: float, f1: float, wave: int, amp: float, attack: float, decay_pow: float) -> PackedFloat32Array:
	var n := maxi(1, int(dur * RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var frac := float(i) / float(n)
		var f := lerpf(f0, f1, frac)
		phase += TAU * f / float(RATE)
		var s := 0.0
		match wave:
			SINE:
				s = sin(phase)
			SQUARE:
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			SAW:
				s = fmod(phase / TAU, 1.0) * 2.0 - 1.0
			NOISE:
				s = randf() * 2.0 - 1.0
		var env := 1.0
		if attack > 0.0 and frac < attack:
			env = frac / attack
		else:
			var d := (frac - attack) / maxf(0.0001, 1.0 - attack)
			env = pow(maxf(0.0, 1.0 - d), decay_pow)
		out[i] = s * amp * env
	return out


func _note(dur: float, freq: float, amp: float) -> PackedFloat32Array:
	var o := _tone(dur, freq, freq, SINE, amp, 0.01, 1.4)
	o = _mix(o, _tone(dur, freq * 2.0, freq * 2.0, SINE, amp * 0.3, 0.01, 1.6))
	o = _mix(o, _tone(dur, freq * 3.0, freq * 3.0, SINE, amp * 0.12, 0.01, 1.9))
	return o


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var v := 0.0
		if i < a.size():
			v += a[i]
		if i < b.size():
			v += b[i]
		out[i] = v
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part in parts:
		out.append_array(part)
	return out


func _silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(1, int(dur * RATE)))
	return out


func _lowpass(s: PackedFloat32Array, alpha: float) -> PackedFloat32Array:
	var prev := 0.0
	for i in s.size():
		prev += alpha * (s[i] - prev)
		s[i] = prev
	return s


func _normalize(s: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var mx := 0.0
	for v in s:
		mx = maxf(mx, absf(v))
	if mx < 0.0001:
		return s
	var g := peak / mx
	for i in s.size():
		s[i] *= g
	return s


func _declick(s: PackedFloat32Array) -> PackedFloat32Array:
	var fade := mini(int(0.004 * RATE), s.size() / 2)
	var n := s.size()
	for i in fade:
		var g := float(i) / float(fade)
		s[i] *= g
		s[n - 1 - i] *= g
	return s


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.loop_mode = AudioStreamWAV.LOOP_DISABLED
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32767.0))
	w.data = bytes
	return w


func _external(key: String) -> AudioStream:
	for ext in [".ogg", ".wav", ".mp3"]:
		var path: String = AUDIO_DIR + key + ext
		if ResourceLoader.exists(path):
			var s = ResourceLoader.load(path)
			if s is AudioStream:
				return s
	return null


func _store(key: String, samples: PackedFloat32Array, peak: float) -> void:
	var ext := _external(key)
	_sounds[key] = ext if ext != null else _wav(_declick(_normalize(samples, peak)))


func _register_file(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var s = load(path)
		if s is AudioStream:
			_sounds[key] = s


func _scream(dur: float, f0: float, f1: float, vib_hz: float, vib_depth: float, growl_hz: float, drive: float, amp: float) -> PackedFloat32Array:
	var n := maxi(1, int(dur * RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var frac := float(i) / float(n)
		var t := float(i) / float(RATE)
		var f := lerpf(f0, f1, frac) * (1.0 + vib_depth * sin(TAU * vib_hz * t))
		phase += TAU * f / float(RATE)
		var s := sin(phase) + 0.7 * sin(phase * 2.01) + 0.5 * sin(phase * 3.07) + 0.35 * sin(phase * 4.9) + 0.25 * sin(phase * 6.3)
		s = clampf(s * drive, -1.0, 1.0)
		var growl := 0.65 + 0.35 * sin(TAU * growl_hz * t)
		s = s * growl + (randf() * 2.0 - 1.0) * 0.18
		var env := 1.0
		if frac < 0.04:
			env = frac / 0.04
		else:
			env = pow(maxf(0.0, 1.0 - (frac - 0.04) / 0.96), 1.3)
		out[i] = s * amp * env
	return out


func _build_all() -> void:
	var shoot := _tone(0.14, 760, 220, SQUARE, 0.5, 0.004, 2.2)
	shoot = _mix(shoot, _tone(0.03, 0, 0, NOISE, 0.3, 0.0, 3.0))
	_store("shoot", shoot, 0.8)

	var chain := _note(0.11, 620, 0.4)
	chain = _mix(chain, _tone(0.11, 620, 1240, SINE, 0.2, 0.01, 1.8))
	_store("chain", chain, 0.78)

	var kill := _lowpass(_tone(0.14, 0, 0, NOISE, 0.5, 0.0, 3.0), 0.5)
	kill = _mix(kill, _tone(0.12, 220, 80, SINE, 0.5, 0.004, 2.5))
	_store("kill", kill, 0.8)

	var mistime := _tone(0.26, 300, 150, SQUARE, 0.3, 0.005, 1.4)
	mistime = _mix(mistime, _tone(0.26, 312, 156, SQUARE, 0.3, 0.005, 1.4))
	_store("mistime", mistime, 0.75)

	var parry := _tone(0.4, 1680, 1680, SINE, 0.4, 0.002, 2.4)
	parry = _mix(parry, _tone(0.4, 2510, 2510, SINE, 0.25, 0.002, 2.6))
	parry = _mix(parry, _tone(0.4, 3310, 3310, SINE, 0.15, 0.002, 2.8))
	_store("parry", parry, 0.8)

	var hurt := _tone(0.22, 240, 70, SQUARE, 0.42, 0.003, 2.0)
	hurt = _mix(hurt, _lowpass(_tone(0.07, 0, 0, NOISE, 0.4, 0.0, 2.5), 0.4))
	_store("hurt", hurt, 0.82)

	var powerup := _concat([
		_note(0.09, 523, 0.4),
		_note(0.09, 659, 0.4),
		_note(0.09, 784, 0.4),
		_note(0.16, 1047, 0.45),
	])
	_store("powerup", powerup, 0.8)

	var shotgun := _lowpass(_tone(0.26, 0, 0, NOISE, 0.6, 0.0, 2.6), 0.35)
	shotgun = _mix(shotgun, _tone(0.22, 150, 55, SINE, 0.55, 0.002, 2.4))
	_store("shotgun", shotgun, 0.95)

	var click1 := _mix(_tone(0.02, 0, 0, NOISE, 0.5, 0.0, 2.0), _tone(0.02, 1400, 900, SQUARE, 0.2, 0.0, 2.0))
	var click2 := _mix(_tone(0.025, 0, 0, NOISE, 0.55, 0.0, 2.0), _tone(0.025, 1000, 700, SQUARE, 0.25, 0.0, 2.0))
	_store("reload", _concat([click1, _silence(0.09), click2]), 0.6)

	var chord := _mix(_mix(_note(0.4, 523, 0.3), _note(0.4, 659, 0.3)), _mix(_note(0.4, 784, 0.3), _note(0.4, 1047, 0.3)))
	var win := _concat([_note(0.1, 523, 0.4), _note(0.1, 659, 0.4), _note(0.1, 784, 0.4), chord])
	_store("win", win, 0.8)

	var lose := _concat([_note(0.18, 440, 0.4), _note(0.18, 370, 0.4), _note(0.18, 294, 0.4), _note(0.34, 220, 0.42)])
	_store("lose", lose, 0.8)

	_store("slimehit", _tone(0.16, 200, 85, SINE, 0.45, 0.02, 2.2), 0.7)

	var alarm := _concat([
		_tone(0.16, 760, 760, SQUARE, 0.4, 0.005, 0.5),
		_tone(0.16, 560, 560, SQUARE, 0.4, 0.005, 0.5),
		_tone(0.16, 760, 760, SQUARE, 0.4, 0.005, 0.5),
		_tone(0.16, 560, 560, SQUARE, 0.4, 0.005, 0.5),
	])
	_store("alarm", alarm, 0.82)

	var bat := _lowpass(_tone(0.12, 0, 0, NOISE, 0.4, 0.0, 2.2), 0.25)
	bat = _mix(bat, _tone(0.2, 1200, 1200, SINE, 0.32, 0.001, 2.6))
	bat = _mix(bat, _tone(0.2, 1810, 1810, SINE, 0.2, 0.001, 2.9))
	_store("bat", bat, 0.8)

	_store("satan_roar", _scream(0.95, 150, 90, 7.0, 0.06, 30.0, 2.6, 0.5), 0.95)
	_store("satan_hurt", _scream(0.34, 420, 300, 11.0, 0.09, 42.0, 3.0, 0.5), 0.9)
	_store("satan_die", _scream(1.2, 520, 70, 6.0, 0.08, 26.0, 2.8, 0.5), 0.95)

	_register_file("fireball_shoot", "res://audio2/fireball-shooting.mp3")
	_register_file("fireball_impact", "res://audio2/fireball-impact.mp3")
	_register_file("slomo_dodge", "res://audio2/slo-mo-sound-effect-v2.mp3")
	_register_file("satan_laugh", "res://audio2/satan-laugh.mp3")
	_register_file("satan_soul", "res://audio2/satan-your-soul-is-mine.mp3")
	_register_file("shop_buy", "res://audio2/shop-sound-kaching.mp3")
	_register_file("game_over", "res://audio2/game-over.mp3")
