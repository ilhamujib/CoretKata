class_name CardVisual
extends Node2D
## Presentational component rendering the index-card paper sprite and fitted word text.

const FALLBACK_CARD_SIZE: Vector2 = Vector2(400.0, 140.0)
const PREVIEW_WORD: String = "AKTIVITAS"

@export var card_sprite: Sprite2D
@export var word_label: Label
@export var base_font_size: int = 44
@export var min_font_size: int = 24
@export var max_text_width: float = 336.0

var _current_word: String = ""


func _ready() -> void:
	if word_label != null and _current_word.is_empty():
		var initial_text: String = word_label.text
		if initial_text.is_empty():
			initial_text = PREVIEW_WORD
		set_word(initial_text)


func set_word(word_text: String) -> void:
	_current_word = word_text
	if word_label == null:
		return
	word_label.text = word_text
	_fit_font_size(word_text)


func get_word() -> String:
	return _current_word


func get_card_size() -> Vector2:
	if card_sprite != null and card_sprite.texture != null:
		return card_sprite.texture.get_size() * card_sprite.scale
	return FALLBACK_CARD_SIZE


func _fit_font_size(word_text: String) -> void:
	if word_label == null:
		return
	var font: Font = word_label.get_theme_font("font")
	if font == null:
		word_label.add_theme_font_size_override("font_size", base_font_size)
		return
	var chosen_size: int = base_font_size
	while chosen_size > min_font_size:
		var text_size: Vector2 = font.get_string_size(
			word_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1.0,
			chosen_size
		)
		if text_size.x <= max_text_width:
			break
		chosen_size -= 2
	word_label.add_theme_font_size_override("font_size", chosen_size)
