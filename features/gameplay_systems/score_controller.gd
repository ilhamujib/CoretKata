class_name ScoreController
extends RefCounted
## Manages session score, per-swipe multi-slice combo, and high score persistence.

signal score_changed(new_score: int, combo: int)
signal high_score_changed(new_high_score: int)

const BASE_SLICE_POINTS: int = 10
const COMBO_BONUS_STEP: int = 5

var _game_state: GameState
var _save_service: SaveService
var _swipe_combo: int = 0


func bind_services(game_state: GameState, save_service: SaveService) -> void:
	_game_state = game_state
	_save_service = save_service


func setup() -> void:
	_swipe_combo = 0
	if _game_state != null:
		_game_state.score = 0
		if _save_service != null:
			var saved: int = _save_service.load_high_score()
			if saved > _game_state.high_score:
				_game_state.high_score = saved
		score_changed.emit(_game_state.score, _swipe_combo)
	else:
		score_changed.emit(0, 0)


func register_correct_slice() -> int:
	if _game_state == null:
		return 0
	_swipe_combo += 1
	var points: int = BASE_SLICE_POINTS + (_swipe_combo - 1) * COMBO_BONUS_STEP
	_game_state.score += points
	if _game_state.score > _game_state.high_score:
		_game_state.high_score = _game_state.score
		if _save_service != null:
			_save_service.save_high_score(_game_state.high_score)
		high_score_changed.emit(_game_state.high_score)
	score_changed.emit(_game_state.score, _swipe_combo)
	return points


func reset_combo() -> void:
	_swipe_combo = 0
	var current_score: int = _game_state.score if _game_state != null else 0
	score_changed.emit(current_score, 0)


func end_swipe() -> void:
	if _swipe_combo > 0:
		reset_combo()


func get_combo() -> int:
	return _swipe_combo
