class_name SessionController
extends RefCounted
## Manages FlowState transitions, lives, and deduplicated mistake logging.

signal lives_changed(new_lives: int)
signal flow_state_changed(new_state: GameState.FlowState)
signal game_over(final_state: GameState)

const MAX_LIVES: int = 3

var _game_state: GameState
var _recorded_raw_words: Dictionary = {}


func bind_services(game_state: GameState) -> void:
	_game_state = game_state


func setup() -> void:
	_recorded_raw_words.clear()
	if _game_state == null:
		return
	_game_state.lives = MAX_LIVES
	_game_state.mistake_log.clear()
	_set_flow_state(GameState.FlowState.PLAYING)
	lives_changed.emit(_game_state.lives)


func evaluate_slice(entry: WordEntry) -> bool:
	if _game_state == null or _game_state.flow_state != GameState.FlowState.PLAYING:
		return false
	if entry == null:
		return false
	if not entry.is_standard:
		return true
	register_mistake(entry)
	return false


func evaluate_missed(entry: WordEntry) -> bool:
	if _game_state == null or _game_state.flow_state != GameState.FlowState.PLAYING:
		return true
	if entry == null:
		return true
	if entry.is_standard:
		return true
	register_mistake(entry)
	return false


func register_mistake(entry: WordEntry) -> void:
	if _game_state == null or _game_state.flow_state != GameState.FlowState.PLAYING:
		return
	if entry != null and not _recorded_raw_words.has(entry.raw_word):
		_recorded_raw_words[entry.raw_word] = true
		_game_state.mistake_log.append(entry)
	_game_state.lives = maxi(0, _game_state.lives - 1)
	lives_changed.emit(_game_state.lives)
	if _game_state.lives <= 0:
		_set_flow_state(GameState.FlowState.GAME_OVER)
		game_over.emit(_game_state)


func pause_game() -> void:
	if _game_state != null and _game_state.flow_state == GameState.FlowState.PLAYING:
		_set_flow_state(GameState.FlowState.PAUSED)


func resume_game() -> void:
	if _game_state != null and _game_state.flow_state == GameState.FlowState.PAUSED:
		_set_flow_state(GameState.FlowState.PLAYING)


func toggle_pause() -> void:
	if _game_state == null:
		return
	if _game_state.flow_state == GameState.FlowState.PLAYING:
		pause_game()
	elif _game_state.flow_state == GameState.FlowState.PAUSED:
		resume_game()


func get_flow_state() -> GameState.FlowState:
	if _game_state == null:
		return GameState.FlowState.READY
	return _game_state.flow_state


func _set_flow_state(new_state: GameState.FlowState) -> void:
	if _game_state == null or _game_state.flow_state == new_state:
		return
	_game_state.flow_state = new_state
	flow_state_changed.emit(new_state)
