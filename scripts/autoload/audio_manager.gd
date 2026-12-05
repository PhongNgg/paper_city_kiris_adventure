extends Node

## Hệ thống âm thanh hoàn chỉnh cho Paper City: Kiri's Adventure
## - BGM chuyển êm (crossfade) & biến thiên sắc thái theo 5 Chương + 3 Pha Boss
## - 26 hiệu ứng âm thanh (SFX) tổng hợp thủ công phong cách giấy/origami & chiến đấu (0MB bloat, 0 orphan nodes)

const BGM_STAGE_PATH: String = "res://assets/audio/bgm_stage_loop.ogg"
const BGM_BOSS_PATH: String = "res://assets/audio/bgm_boss_loop.ogg"

const TARGET_VOLUME_DB: float = -7.5
const SILENT_DB: float = -45.0
const CROSSFADE_SEC: float = 0.45
const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 10

# Điều chỉnh cao độ/nhịp nhẹ để nhạc nền hợp không khí 5 chương (Công viên sáng -> Cống ngầm trầm -> Cầu vượt nhanh -> Tháp kịch tính)
const CHAPTER_BGM_PITCH: Array[float] = [1.02, 0.98, 0.91, 1.06, 1.00]

var _stage_player: AudioStreamPlayer
var _boss_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_bank: Dictionary = {}
var _sfx_last_ms: Dictionary = {}
var _current_track: String = "" # "stage" hoặc "boss"
var _fade_tween: Tween = null
var _chapter_idx: int = 0
var _boss_phase: int = 1
var is_muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_stage_player = _create_bgm_player("BgmStagePlayer", BGM_STAGE_PATH)
	_boss_player = _create_bgm_player("BgmBossPlayer", BGM_BOSS_PATH)

	for i in range(SFX_POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.name = "SfxVoice%d" % i
		sp.bus = "Master"
		add_child(sp)
		_sfx_pool.append(sp)

	_build_papercraft_sfx_bank()
	play_stage_bgm()


func _create_bgm_player(node_name: String, path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = "Master"
	p.volume_db = SILENT_DB
	if ResourceLoader.exists(path):
		var stream := load(path)
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		p.stream = stream
	p.finished.connect(func():
		if p.stream != null and not is_muted:
			if (node_name == "BgmStagePlayer" and _current_track == "stage") or (node_name == "BgmBossPlayer" and _current_track == "boss"):
				p.play()
	)
	add_child(p)
	return p


func set_chapter_mood(ch_idx: int) -> void:
	_chapter_idx = clampi(ch_idx, 0, CHAPTER_BGM_PITCH.size() - 1)
	if _stage_player:
		_stage_player.pitch_scale = CHAPTER_BGM_PITCH[_chapter_idx]


func set_boss_phase(phase: int) -> void:
	_boss_phase = clampi(phase, 1, 3)
	if _boss_player:
		var pitches := [1.0, 1.055, 1.11]
		_boss_player.pitch_scale = pitches[_boss_phase - 1]


func play_stage_bgm() -> void:
	set_boss_phase(1)
	_switch_track("stage")


func play_boss_bgm() -> void:
	set_boss_phase(1)
	_switch_track("boss")


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_jitter: float = 0.05) -> void:
	if is_muted or DisplayServer.get_name() == "headless":
		return
	var stream := _sfx_bank.get(sfx_name) as AudioStreamWAV
	if stream == null or _sfx_pool.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	var prev_ms := int(_sfx_last_ms.get(sfx_name, 0))
	if now_ms - prev_ms < 36:
		return
	_sfx_last_ms[sfx_name] = now_ms

	var voice := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()


func set_muted(muted: bool) -> void:
	is_muted = muted
	if _stage_player:
		_stage_player.volume_db = SILENT_DB if is_muted else (TARGET_VOLUME_DB if _current_track == "stage" else SILENT_DB)
	if _boss_player:
		_boss_player.volume_db = SILENT_DB if is_muted else (TARGET_VOLUME_DB if _current_track == "boss" else SILENT_DB)


func _switch_track(target: String) -> void:
	if _current_track == target:
		var active := _boss_player if target == "boss" else _stage_player
		if active and active.stream != null and not active.playing:
			active.volume_db = SILENT_DB if is_muted else TARGET_VOLUME_DB
			active.play()
		return

	_current_track = target
	var incoming := _boss_player if target == "boss" else _stage_player
	var outgoing := _stage_player if target == "boss" else _boss_player

	if incoming and incoming.stream != null:
		if not incoming.playing:
			incoming.volume_db = SILENT_DB
			incoming.play()

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()

	if is_muted:
		if outgoing and outgoing.playing:
			outgoing.stop()
		return

	_fade_tween = create_tween().set_parallel(true)
	if incoming:
		_fade_tween.tween_property(incoming, "volume_db", TARGET_VOLUME_DB, CROSSFADE_SEC)
	if outgoing and outgoing.playing:
		_fade_tween.tween_property(outgoing, "volume_db", SILENT_DB, CROSSFADE_SEC)
		_fade_tween.chain().tween_callback(func():
			if _current_track == target and outgoing.playing:
				outgoing.stop()
		)


# ===================== BỘ TỔNG HỢP SFX PHONG CÁCH GIẤY & PHIÊU LƯU =====================

func _build_papercraft_sfx_bank() -> void:
	# Di chuyển & địa hình giấy
	_sfx_bank["jump"] = _synth_sweep(0.13, 290.0, 620.0, 0.24, 0.14)
	_sfx_bank["double_jump"] = _synth_notes([523.25, 783.99], 0.065, 0.28, 0.12)
	_sfx_bank["dash"] = _synth_paper_whoosh(0.16, 1200.0, 380.0, 0.36)
	_sfx_bank["land"] = _synth_sweep(0.07, 150.0, 68.0, 0.22, 0.16)
	_sfx_bank["spring"] = _synth_boing(0.28, 220.0, 740.0, 0.36)
	_sfx_bank["crumble"] = _synth_paper_whoosh(0.22, 520.0, 140.0, 0.34)
	_sfx_bank["cracked_break"] = _synth_boom_paper(0.28, 175.0, 52.0, 0.42)

	# 5 Vũ khí riêng biệt + tụ lực
	_sfx_bank["sword"] = _synth_paper_whoosh(0.14, 1550.0, 420.0, 0.34)
	_sfx_bank["staff"] = _synth_sweep(0.18, 320.0, 195.0, 0.32, 0.22)
	_sfx_bank["shuriken"] = _synth_paper_whoosh(0.11, 2100.0, 980.0, 0.28)
	_sfx_bank["bow"] = _synth_pluck(0.16, 460.0, 880.0, 0.32)
	_sfx_bank["bomb"] = _synth_boom_paper(0.32, 145.0, 38.0, 0.48)
	_sfx_bank["charge_ready"] = _synth_notes([659.25, 987.77, 1318.5], 0.055, 0.26, 0.04)

	# Chiến đấu & vật phẩm
	_sfx_bank["coin"] = _synth_notes([987.77, 1318.51], 0.065, 0.26, 0.02)
	_sfx_bank["crane"] = _synth_notes([523.25, 659.25, 783.99, 1046.5], 0.075, 0.30, 0.03)
	_sfx_bank["powerup"] = _synth_notes([440.0, 554.37, 659.25, 880.0], 0.065, 0.28, 0.04)
	_sfx_bank["hit"] = _synth_sweep(0.09, 240.0, 95.0, 0.34, 0.26)
	_sfx_bank["stomp"] = _synth_sweep(0.14, 240.0, 540.0, 0.34, 0.10)
	_sfx_bank["shield_block"] = _synth_notes([740.0, 1108.73], 0.07, 0.32, 0.08)
	_sfx_bank["hurt"] = _synth_sweep(0.19, 260.0, 105.0, 0.38, 0.20)
	_sfx_bank["enemy_die"] = _synth_boom_paper(0.16, 360.0, 130.0, 0.30)
	_sfx_bank["ui_click"] = _synth_sweep(0.045, 720.0, 520.0, 0.22, 0.06)
	_sfx_bank["victory"] = _synth_notes([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.095, 0.34, 0.03)

	# Cảnh báo & kỹ năng Boss
	_sfx_bank["boss_telegraph"] = _synth_notes([330.0, 493.88, 659.25], 0.07, 0.32, 0.08)
	_sfx_bank["boss_slam"] = _synth_boom_paper(0.36, 120.0, 34.0, 0.50)
	_sfx_bank["boss_shoot"] = _synth_sweep(0.14, 640.0, 210.0, 0.30, 0.14)
	_sfx_bank["boss_enrage"] = _synth_sweep(0.45, 140.0, 560.0, 0.42, 0.22)
	_sfx_bank["boss_defeat"] = _synth_boom_paper(0.55, 190.0, 36.0, 0.50)


func _pack_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _hash_noise(i: int) -> float:
	var n := (i * 1103515245 + 12345) & 0x7FFFFFFF
	return (float(n % 2000) / 1000.0) - 1.0


func _synth_sweep(dur: float, f0: float, f1: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var count := maxi(1, int(dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := minf(1.0, t * 28.0) * pow(1.0 - t, 1.45)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone := sin(phase) * 0.78 + sin(phase * 2.0) * 0.22
		lp = lerpf(lp, _hash_noise(i), 0.32)
		out[i] = (tone * (1.0 - noise_mix) + lp * noise_mix) * env * amp
	return _pack_wav(out)


func _synth_notes(freqs: Array, step_dur: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var per := maxi(1, int(step_dur * float(SAMPLE_RATE)))
	var total := per * freqs.size()
	var out := PackedFloat32Array()
	out.resize(total)
	var phase := 0.0
	for n_i in range(freqs.size()):
		var freq: float = float(freqs[n_i])
		for j in range(per):
			var idx := n_i * per + j
			var t := float(j) / float(per)
			var env := minf(1.0, t * 32.0) * pow(1.0 - t, 1.15)
			phase += TAU * freq / float(SAMPLE_RATE)
			var tone := sin(phase) * 0.72 + sin(phase * 2.0) * 0.20 + sin(phase * 3.0) * 0.08
			out[idx] = (tone * (1.0 - noise_mix) + _hash_noise(idx) * noise_mix) * env * amp
	return _pack_wav(out)


func _synth_paper_whoosh(dur: float, f_hi: float, f_lo: float, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(count)
	var lp := 0.0
	var prev_lp := 0.0
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := sin(t * PI) * pow(1.0 - t * 0.4, 1.2)
		var cutoff := clampf(lerpf(f_hi, f_lo, t) / float(SAMPLE_RATE) * 2.4, 0.05, 0.85)
		lp = lerpf(lp, _hash_noise(i * 3 + 7), cutoff)
		var bp := lp - prev_lp * 0.65
		prev_lp = lp
		phase += TAU * lerpf(f_hi * 0.35, f_lo * 0.45, t) / float(SAMPLE_RATE)
		out[i] = (bp * 1.45 + sin(phase) * 0.22) * env * amp
	return _pack_wav(out)


func _synth_boing(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := minf(1.0, t * 40.0) * pow(1.0 - t, 1.1)
		var wobble := sin(t * TAU * 7.5) * 65.0 * (1.0 - t)
		var freq := lerpf(f0, f1, pow(t, 0.65)) + wobble
		phase += TAU * freq / float(SAMPLE_RATE)
		out[i] = (sin(phase) * 0.8 + sin(phase * 2.0) * 0.2) * env * amp
	return _pack_wav(out)


func _synth_pluck(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := minf(1.0, t * 50.0) * pow(1.0 - t, 2.0)
		var freq := lerpf(f0, f1, minf(1.0, t * 3.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone := sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.10
		out[i] = tone * env * amp
	return _pack_wav(out)


func _synth_boom_paper(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(dur * float(SAMPLE_RATE)))
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := minf(1.0, t * 45.0) * pow(1.0 - t, 1.6)
		var freq := lerpf(f0, f1, pow(t, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		lp = lerpf(lp, _hash_noise(i * 5 + 11), 0.28)
		out[i] = (sin(phase) * 0.72 + lp * 0.58) * env * amp
	return _pack_wav(out)
