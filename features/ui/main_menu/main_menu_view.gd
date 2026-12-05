class_name MainMenuView
extends Control
## Presentational Main Menu view with grade filter selector (default Semua 3-5), high score, and mute toggle.

signal grade_selected(grade_level: int)
signal start_pressed()
signal mute_toggled(is_muted: bool)

const MODULATE_SELECTED: Color = Color(1.0, 0.96, 0.72, 1.0)
const MODULATE_NORMAL: Color = Color(0.88, 0.85, 0.80, 0.85)

@export var high_score_label: Label
@export var grade_all_button: Button
@export var grade_3_button: Button
@export var grade_4_button: Button
@export var grade_5_button: Button
@export var start_button: Button
@export var mute_button: Button

var _selected_grade: int = 0
var _is_muted: bool = false
var _is_setup: bool = false
var _signals_connected: bool = false


func _ready() -> void:
	_connect_button_signals()
	if not _is_setup:
		setup(0, 0, false)


func setup(high_score: int, selected_grade: int, is_muted: bool) -> void:
	_is_setup = true
	_connect_button_signals()
	update_high_score(high_score)
	update_selected_grade(selected_grade)
	update_muted(is_muted)


func update_high_score(high_score: int) -> void:
	if high_score_label != null:
		high_score_label.text = "TERBAIK: %d" % high_score


func update_selected_grade(grade_level: int) -> void:
	_selected_grade = grade_level
	_style_grade_button(grade_all_button, "Semua (3-5)", grade_level == 0)
	_style_grade_button(grade_3_button, "Kelas 3", grade_level == 3)
	_style_grade_button(grade_4_button, "Kelas 4", grade_level == 4)
	_style_grade_button(grade_5_button, "Kelas 5", grade_level == 5)


func update_muted(is_muted: bool) -> void:
	_is_muted = is_muted
	if mute_button != null:
		mute_button.text = "SUARA: OFF" if _is_muted else "SUARA: ON"


func _style_grade_button(btn: Button, base_text: String, is_active: bool) -> void:
	if btn == null:
		return
	btn.text = "> %s <" % base_text if is_active else base_text
	btn.modulate = MODULATE_SELECTED if is_active else MODULATE_NORMAL


func _connect_button_signals() -> void:
	if _signals_connected:
		return
	_signals_connected = true
	ButtonJuice.attach(grade_all_button, false, -1.6, true)
	ButtonJuice.attach(grade_3_button, false, 1.6, true)
	ButtonJuice.attach(grade_4_button, false, -1.6, true)
	ButtonJuice.attach(grade_5_button, false, 1.6, true)
	ButtonJuice.attach(start_button, true, 1.5, true)
	ButtonJuice.attach(mute_button, false, -1.8, true)
	if grade_all_button != null:
		grade_all_button.pressed.connect(func() -> void: _on_grade_button_pressed(0))
	if grade_3_button != null:
		grade_3_button.pressed.connect(func() -> void: _on_grade_button_pressed(3))
	if grade_4_button != null:
		grade_4_button.pressed.connect(func() -> void: _on_grade_button_pressed(4))
	if grade_5_button != null:
		grade_5_button.pressed.connect(func() -> void: _on_grade_button_pressed(5))
	if start_button != null:
		start_button.pressed.connect(func() -> void: start_pressed.emit())
	if mute_button != null:
		mute_button.pressed.connect(func() -> void:
			_is_muted = not _is_muted
			update_muted(_is_muted)
			mute_toggled.emit(_is_muted)
		)


func _on_grade_button_pressed(grade_level: int) -> void:
	update_selected_grade(grade_level)
	grade_selected.emit(grade_level)
