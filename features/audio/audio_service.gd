class_name AudioService
extends Node
## Cross-context audio player service managing pooled SFX and looping BGM.

enum SfxId {
	PEN_SWIPE,
	PAPER_TEAR,
	STAMP_CORRECT,
	WRONG_BUZZ,
	BUTTON_TAP,
	CARD_TOSS,
	GAME_OVER,
}

@export var sfx_players: Array[AudioStreamPlayer] = []
@export var bgm_player: AudioStreamPlayer
@export var bgm_stream: AudioStream
@export var bgm_volume_db: float = -12.0
@export var sfx_paper_tear_offset: float = 0.2
@export var sfx_button_tap_volume_db: float = -8.0
@export var sfx_card_toss_volume_db: float = 16.0
@export var sfx_pen_swipe: AudioStream
@export var sfx_paper_tear: AudioStream
@export var sfx_stamp_correct: AudioStream
@export var sfx_wrong_buzz: AudioStream
@export var sfx_button_tap: AudioStream
@export var sfx_card_toss: AudioStream
@export var sfx_game_over: AudioStream

var _sfx_map: Dictionary = {}
var _is_muted: bool = false
var _bgm_requested: bool = false
var _next_pool_index: int = 0
var _is_setup: bool = false


func _ready() -> void:
	call_deferred("_fallback_standalone_setup")


func setup(initial_muted: bool = false) -> void:
	_sfx_map = {
		SfxId.PEN_SWIPE: sfx_pen_swipe,
		SfxId.PAPER_TEAR: sfx_paper_tear,
		SfxId.STAMP_CORRECT: sfx_stamp_correct,
		SfxId.WRONG_BUZZ: sfx_wrong_buzz,
		SfxId.BUTTON_TAP: sfx_button_tap,
		SfxId.CARD_TOSS: sfx_card_toss,
		SfxId.GAME_OVER: sfx_game_over,
	}
	if bgm_player != null:
		bgm_player.volume_db = bgm_volume_db
		if bgm_stream != null:
			bgm_player.stream = bgm_stream
	_is_setup = true
	set_muted(initial_muted)


func play_bgm(stream_override: AudioStream = null) -> void:
	_bgm_requested = true
	if bgm_player == null:
		return
	var fallback_stream: AudioStream = bgm_stream if bgm_stream != null else bgm_player.stream
	var target_stream: AudioStream = stream_override if stream_override != null else fallback_stream
	if target_stream == null:
		return
	if bgm_player.stream != target_stream:
		bgm_player.stream = target_stream
	bgm_player.volume_db = bgm_volume_db
	if _is_muted:
		bgm_player.stream_paused = true
		return
	bgm_player.stream_paused = false
	if not bgm_player.playing:
		bgm_player.play()


func stop_bgm() -> void:
	_bgm_requested = false
	if bgm_player != null:
		bgm_player.stream_paused = false
		bgm_player.stop()


func play_sfx(sfx_id: SfxId, pitch_variation: float = 0.0) -> void:
	if _is_muted or sfx_players.is_empty():
		return
	if _bgm_requested and bgm_player != null and bgm_player.stream != null and not bgm_player.playing:
		bgm_player.stream_paused = false
		bgm_player.play()
	var stream_val: Variant = _sfx_map.get(sfx_id, null)
	if not (stream_val is AudioStream):
		return
	var stream: AudioStream = stream_val
	var player: AudioStreamPlayer = _acquire_player()
	if player == null:
		return
	player.stream = stream
	player.volume_db = _get_sfx_volume_db(sfx_id)
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.play(_get_sfx_offset(sfx_id))


func _get_sfx_volume_db(sfx_id: SfxId) -> float:
	match sfx_id:
		SfxId.BUTTON_TAP:
			return sfx_button_tap_volume_db
		SfxId.CARD_TOSS:
			return sfx_card_toss_volume_db
		_:
			return 0.0


func _get_sfx_offset(sfx_id: SfxId) -> float:
	if sfx_id == SfxId.PAPER_TEAR:
		return maxf(sfx_paper_tear_offset, 0.0)
	return 0.0


func set_muted(muted: bool) -> void:
	_is_muted = muted
	if _is_muted:
		for player: AudioStreamPlayer in sfx_players:
			if player != null and player.playing:
				player.stop()
		if bgm_player != null:
			bgm_player.stream_paused = true
	elif _bgm_requested and bgm_player != null and bgm_player.stream != null:
		bgm_player.stream_paused = false
		if not bgm_player.playing:
			bgm_player.play()


func is_muted() -> bool:
	return _is_muted


func toggle_muted() -> bool:
	set_muted(not _is_muted)
	return _is_muted


func _acquire_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in sfx_players:
		if player != null and not player.playing:
			return player
	var count: int = sfx_players.size()
	if count == 0:
		return null
	var chosen: AudioStreamPlayer = sfx_players[_next_pool_index % count]
	_next_pool_index = (_next_pool_index + 1) % count
	return chosen


func _fallback_standalone_setup() -> void:
	if not _is_setup:
		setup(false)
		play_bgm()
