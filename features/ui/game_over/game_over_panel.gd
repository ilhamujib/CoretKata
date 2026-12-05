class_name GameOverPanel
extends Control
## Presentational sticky-note Game Over view with appreciation stamp and KBBI correction log.

signal replay_pressed()
signal main_menu_pressed()

const SCORE_GREAT: int = 150
const SCORE_GOOD: int = 60
const COLOR_GREAT: Color = Color(0.106, 0.478, 0.263, 1.0)
const COLOR_GOOD: Color = Color(0.780, 0.420, 0.0, 1.0)
const COLOR_TRY_AGAIN: Color = Color(0.118, 0.353, 0.659, 1.0)

@export var panel_card: Control
@export var appreciation_label: Label
@export var final_score_label: Label
@export var high_score_label: Label
@export var mistake_list_container: VBoxContainer
@export var empty_mistake_label: Label
@export var replay_button: Button
@export var main_menu_button: Button
@export var handwriting_font: Font

var _is_setup: bool = false
var _signals_connected: bool = false


func _ready() -> void:
	_connect_button_signals()
	if not _is_setup:
		var preview: GameState = GameState.new()
		preview.score = 120
		preview.high_score = 160
		preview.mistake_log.append(WordEntry.new("APOTIK", "APOTEK", false, 3, "p1"))
		preview.mistake_log.append(WordEntry.new("NASEHAT", "NASIHAT", false, 3, "p2"))
		show_results(preview)


func setup() -> void:
	_is_setup = true
	_connect_button_signals()
	hide_panel()


func show_results(final_state: GameState) -> void:
	_is_setup = true
	visible = true
	if final_state == null:
		return
	var final_score: int = final_state.get_score()
	var best_score: int = final_state.get_high_score()
	if final_score_label != null:
		final_score_label.text = "SKOR: %d" % final_score
	if high_score_label != null:
		high_score_label.text = "TERBAIK: %d" % best_score
	_update_appreciation_stamp(final_score)
	_populate_mistakes(final_state.get_mistake_log())

	if panel_card != null:
		panel_card.pivot_offset = panel_card.size * 0.5
		panel_card.scale = Vector2(0.86, 0.86)
		panel_card.modulate.a = 0.0
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(panel_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel_card, "modulate:a", 1.0, 0.18)


func hide_panel() -> void:
	visible = false
	_clear_mistake_items()


func _update_appreciation_stamp(score: int) -> void:
	if appreciation_label == null:
		return
	if score >= SCORE_GREAT:
		appreciation_label.text = "HEBAT!"
		appreciation_label.add_theme_color_override("font_color", COLOR_GREAT)
	elif score >= SCORE_GOOD:
		appreciation_label.text = "BAGUS!"
		appreciation_label.add_theme_color_override("font_color", COLOR_GOOD)
	else:
		appreciation_label.text = "AYO COBA LAGI!"
		appreciation_label.add_theme_color_override("font_color", COLOR_TRY_AGAIN)


func _populate_mistakes(mistakes: Array[WordEntry]) -> void:
	_clear_mistake_items()
	var has_mistakes: bool = not mistakes.is_empty()
	if empty_mistake_label != null:
		empty_mistake_label.visible = not has_mistakes
	if mistake_list_container == null or not has_mistakes:
		return

	for entry: WordEntry in mistakes:
		var line: RichTextLabel = RichTextLabel.new()
		line.bbcode_enabled = true
		line.fit_content = true
		line.scroll_active = false
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if handwriting_font != null:
			line.add_theme_font_override("normal_font", handwriting_font)
			line.add_theme_font_override("bold_font", handwriting_font)
		line.add_theme_font_size_override("normal_font_size", 28)
		line.add_theme_font_size_override("bold_font_size", 28)
		if entry.is_standard:
			line.text = "[center][color=#c62828]%s[/color]  →  [color=#1b7a43][b]Sudah Baku![/b][/color][/center]" % entry.raw_word
		else:
			line.text = "[center][color=#c62828][s]%s[/s][/color]  →  [color=#1b7a43][b]%s[/b][/color][/center]" % [
				entry.raw_word,
				entry.standard_word,
			]
		mistake_list_container.add_child(line)


func _clear_mistake_items() -> void:
	if mistake_list_container == null:
		return
	for child: Node in mistake_list_container.get_children():
		child.queue_free()


func _connect_button_signals() -> void:
	if _signals_connected:
		return
	_signals_connected = true
	ButtonJuice.attach(replay_button, true, 1.5, true)
	ButtonJuice.attach(main_menu_button, false, -1.6, true)
	if replay_button != null:
		replay_button.pressed.connect(func() -> void: replay_pressed.emit())
	if main_menu_button != null:
		main_menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())
