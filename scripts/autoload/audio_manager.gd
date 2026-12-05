extends Node

## Quản lý nhạc nền (BGM) cho Paper City: Kiri's Adventure
## Tự động lặp mượt (seamless loop) và chuyển nhạc êm (crossfade) giữa đi cảnh thường và đấu Boss.

const BGM_STAGE_PATH: String = "res://assets/audio/bgm_stage_loop.ogg"
const BGM_BOSS_PATH: String = "res://assets/audio/bgm_boss_loop.ogg"

const TARGET_VOLUME_DB: float = -6.0
const SILENT_DB: float = -45.0
const CROSSFADE_SEC: float = 0.45

var _stage_player: AudioStreamPlayer
var _boss_player: AudioStreamPlayer
var _current_track: String = "" # "stage" hoặc "boss"
var _fade_tween: Tween = null
var is_muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_stage_player = _create_bgm_player("BgmStagePlayer", BGM_STAGE_PATH)
	_boss_player = _create_bgm_player("BgmBossPlayer", BGM_BOSS_PATH)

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


func play_stage_bgm() -> void:
	_switch_track("stage")


func play_boss_bgm() -> void:
	_switch_track("boss")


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
