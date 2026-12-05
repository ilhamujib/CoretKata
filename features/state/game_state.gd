class_name GameState
extends RefCounted
## Pure session and progression state model without UI references or complex logic.

enum FlowState {
	READY,
	PLAYING,
	PAUSED,
	GAME_OVER,
}

const DEFAULT_LIVES: int = 3
const DEFAULT_GRADE: int = 0

var score: int = 0
var high_score: int = 0
var lives: int = DEFAULT_LIVES
var selected_grade: int = DEFAULT_GRADE
var mistake_log: Array[WordEntry] = []
var flow_state: FlowState = FlowState.READY


func get_score() -> int:
	return score


func get_high_score() -> int:
	return high_score


func get_lives() -> int:
	return lives


func get_selected_grade() -> int:
	return selected_grade


func get_mistake_log() -> Array[WordEntry]:
	var copy: Array[WordEntry] = []
	copy.assign(mistake_log)
	return copy


func get_flow_state() -> FlowState:
	return flow_state


func is_playing() -> bool:
	return flow_state == FlowState.PLAYING


func is_game_over() -> bool:
	return flow_state == FlowState.GAME_OVER
