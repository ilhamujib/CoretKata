class_name CorrectionStamp
extends Node2D
## Animated green checkmark or red cross teacher stamp with KBBI correction caption.

const COLOR_CORRECT: Color = Color(0.106, 0.478, 0.263, 1.0)
const COLOR_WRONG: Color = Color(0.776, 0.157, 0.157, 1.0)
const SAFE_MIN_POS: Vector2 = Vector2(150.0, 210.0)
const SAFE_MAX_POS: Vector2 = Vector2(570.0, 1080.0)

@export var stamp_sprite: Sprite2D
@export var correction_label: Label
@export var correct_texture: Texture2D
@export var wrong_texture: Texture2D

var _is_configured: bool = false


func _ready() -> void:
	call_deferred("_fallback_standalone_preview")


func play_stamp(is_correct: bool, caption_text: String) -> void:
	_is_configured = true
	position = position.clamp(SAFE_MIN_POS, SAFE_MAX_POS)
	if stamp_sprite != null:
		stamp_sprite.texture = correct_texture if is_correct else wrong_texture
	if correction_label != null:
		correction_label.text = caption_text
		var text_color: Color = COLOR_CORRECT if is_correct else COLOR_WRONG
		correction_label.add_theme_color_override("font_color", text_color)

	scale = Vector2(1.55, 1.55)
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.10)
	tween.chain().tween_interval(0.60)
	tween.chain().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 34.0, 0.32).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.32)
	tween.chain().tween_callback(queue_free)


func _fallback_standalone_preview() -> void:
	if _is_configured:
		return
	position = Vector2(360.0, 560.0)
	play_stamp(true, "APOTEK")
