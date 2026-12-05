class_name HUD
extends Control
## Presentational gameplay HUD showing score, combo, grade badge, hearts, mute, and pause overlay.

signal mute_pressed()
signal pause_pressed()
signal resume_pressed()
signal main_menu_pressed()

@export var score_label: Label
@export var combo_label: Label
@export var grade_label: Label
@export var heart_icons: Array[TextureRect] = []
@export var heart_full_texture: Texture2D
@export var heart_empty_texture: Texture2D
@export var mute_button: Button
@export var pause_button: Button
@export var pause_overlay: Control
@export var resume_button: Button
@export var menu_button: Button

var _is_setup: bool = false
var _signals_connected: bool = false


func _ready() -> void:
	_connect_button_signals()
	if not _is_setup:
		setup(0, 3, false)


func setup(grade_level: int, initial_lives: int, is_muted: bool) -> void:
	_is_setup = true
	_connect_button_signals()
	update_score(0, 0)
	update_lives(initial_lives)
	update_muted(is_muted)
	set_pause_overlay_visible(false)
	if grade_label != null:
		grade_label.text = _format_grade_label(grade_level)


func update_score(new_score: int, combo: int) -> void:
	if score_label != null:
		score_label.text = "SKOR: %d" % new_score
	if combo_label == null:
		return
	if combo >= 2:
		combo_label.text = "KOMBO x%d!" % combo
		combo_label.visible = true
		combo_label.pivot_offset = combo_label.size * 0.5
		combo_label.scale = Vector2(1.22, 1.22)
		var tween: Tween = create_tween()
		tween.tween_property(combo_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		combo_label.visible = false


func update_lives(new_lives: int) -> void:
	for i: int in range(heart_icons.size()):
		var icon: TextureRect = heart_icons[i]
		if icon != null:
			icon.texture = heart_full_texture if i < new_lives else heart_empty_texture


func update_muted(is_muted: bool) -> void:
	if mute_button != null:
		mute_button.text = "BISU" if is_muted else "SUARA"


func set_pause_overlay_visible(visible_state: bool) -> void:
	if pause_overlay == null:
		return
	pause_overlay.visible = visible_state
	if visible_state:
		pause_overlay.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(pause_overlay, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _connect_button_signals() -> void:
	if _signals_connected:
		return
	_signals_connected = true
	ButtonJuice.attach(mute_button, false, -1.6, true)
	ButtonJuice.attach(pause_button, false, 1.6, false)
	ButtonJuice.attach(resume_button, true, 1.5, true)
	ButtonJuice.attach(menu_button, false, -1.6, true)
	if mute_button != null:
		mute_button.pressed.connect(func() -> void: mute_pressed.emit())
	if pause_button != null:
		pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	if resume_button != null:
		resume_button.pressed.connect(func() -> void: resume_pressed.emit())
	if menu_button != null:
		menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())


func _format_grade_label(grade_level: int) -> String:
	if grade_level <= 0:
		return "Semua Kelas (3-5)"
	return "Kelas %d SD" % grade_level
