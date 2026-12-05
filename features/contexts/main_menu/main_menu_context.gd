class_name MainMenuContext
extends Node
## Layer 2 orchestration context for the Main Menu screen.

signal start_requested(grade_level: int)

const TRANSITION_POP_DELAY: float = 0.11

@export var menu_view: MainMenuView

var _audio_service: AudioService
var _save_service: SaveService
var _game_state: GameState
var _selected_grade: int = GameState.DEFAULT_GRADE
var _is_externally_bound: bool = false
var _signals_connected: bool = false
var _is_starting: bool = false


func _ready() -> void:
	call_deferred("_fallback_standalone_setup")


func build_services() -> void:
	pass


func bind_services(
	audio_service: AudioService,
	save_service: SaveService,
	game_state: GameState
) -> void:
	_is_externally_bound = true
	_audio_service = audio_service
	_save_service = save_service
	_game_state = game_state


func setup() -> void:
	_is_starting = false
	_selected_grade = _game_state.get_selected_grade() if _game_state != null else GameState.DEFAULT_GRADE
	var best_score: int = _game_state.get_high_score() if _game_state != null else 0
	var muted: bool = _audio_service.is_muted() if _audio_service != null else false
	if menu_view != null:
		menu_view.setup(best_score, _selected_grade, muted)
		if not _signals_connected:
			_signals_connected = true
			menu_view.grade_selected.connect(_on_grade_selected)
			menu_view.start_pressed.connect(_on_start_pressed)
			menu_view.mute_toggled.connect(_on_mute_toggled)


func _on_grade_selected(grade_level: int) -> void:
	_selected_grade = grade_level
	if _game_state != null:
		_game_state.selected_grade = grade_level
	_play_tap_sfx()


func _on_start_pressed() -> void:
	if _is_starting:
		return
	_is_starting = true
	_play_tap_sfx()
	if is_inside_tree():
		await get_tree().create_timer(TRANSITION_POP_DELAY).timeout
	if is_inside_tree():
		start_requested.emit(_selected_grade)


func _on_mute_toggled(is_muted: bool) -> void:
	if _audio_service != null:
		_audio_service.set_muted(is_muted)
	if _save_service != null:
		_save_service.save_muted(is_muted)
	if not is_muted:
		_play_tap_sfx()


func _play_tap_sfx() -> void:
	if _audio_service != null:
		_audio_service.play_sfx(AudioService.SfxId.BUTTON_TAP)


func _fallback_standalone_setup() -> void:
	if _is_externally_bound:
		return
	var fallback_state: GameState = GameState.new()
	build_services()
	bind_services(null, null, fallback_state)
	setup()
