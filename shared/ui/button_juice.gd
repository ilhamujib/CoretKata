class_name ButtonJuice
extends RefCounted
## Compositional UI Button micro-interaction helper: hover lift/tilt, squash-and-stretch press,
## elastic rebound, optional CTA breathing pulse, and paper-confetti click pops.

const META_KEY: StringName = &"_button_juice"
const PRESS_SQUASH: Vector2 = Vector2(1.09, 0.85)
const RELEASE_POP: Vector2 = Vector2(0.95, 1.12)
const TINT_HOVER: Color = Color(1.09, 1.07, 1.02, 1.0)
const TINT_PRESS: Color = Color(0.92, 0.88, 0.82, 1.0)
const TINT_FLASH: Color = Color(1.22, 1.18, 1.06, 1.0)

var _button: Button
var _is_primary: bool = false
var _hover_tilt: float = 0.0
var _sparkles: bool = true
var _hovered: bool = false
var _pressed: bool = false
var _anim_tween: Tween
var _idle_tween: Tween

static func attach(btn: Button, is_primary: bool = false, tilt_deg: float = 1.8, sparkles: bool = true) -> ButtonJuice:
	if btn == null:
		return null
	if btn.has_meta(META_KEY):
		var existing: Variant = btn.get_meta(META_KEY)
		if existing is ButtonJuice:
			return existing
	var juice: ButtonJuice = ButtonJuice.new()
	juice._bind(btn, is_primary, tilt_deg, sparkles)
	btn.set_meta(META_KEY, juice)
	return juice

func trigger_pop(with_sparkles: bool = false) -> void:
	if not _is_ready():
		return
	_stop_idle()
	_sync_pivot()
	_kill_anim()
	var rest_scale: Vector2 = _hover_scale() if _hovered else Vector2.ONE
	var rest_rot: float = _hover_tilt if _hovered else 0.0
	var rest_tint: Color = TINT_HOVER if _hovered else Color.WHITE
	_anim_tween = _make_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.tween_property(_button, "scale", RELEASE_POP, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_button, "rotation", _hover_tilt * 1.15, 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_button, "self_modulate", TINT_FLASH, 0.055)
	_anim_tween.chain().set_parallel(true)
	_anim_tween.tween_property(_button, "scale", rest_scale, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_button, "rotation", rest_rot, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_button, "self_modulate", rest_tint, 0.16)
	_anim_tween.chain().tween_callback(_maybe_resume_idle)
	if with_sparkles and _sparkles:
		UiSparkleBurst.spawn_on(_button, 10 if _is_primary else 7)

func _bind(btn: Button, is_primary: bool, tilt_deg: float, sparkles: bool) -> void:
	_button = btn
	_is_primary = is_primary
	_hover_tilt = deg_to_rad(tilt_deg)
	_sparkles = sparkles
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_button.resized.connect(_sync_pivot)
	_button.mouse_entered.connect(_on_hover_enter)
	_button.mouse_exited.connect(_on_hover_exit)
	_button.focus_entered.connect(_on_hover_enter)
	_button.focus_exited.connect(_on_hover_exit)
	_button.button_down.connect(_on_button_down)
	_button.button_up.connect(_on_button_up)
	_button.pressed.connect(_on_pressed)
	_button.visibility_changed.connect(_on_visibility_changed)
	_sync_pivot.call_deferred()
	_maybe_resume_idle.call_deferred()

func _on_hover_enter() -> void:
	if not _is_ready() or _button.disabled:
		return
	_hovered = true
	if not _pressed:
		_stop_idle()
		_sync_pivot()
		_tween_to(_hover_scale(), _hover_tilt, TINT_HOVER, 0.14, Tween.TRANS_BACK)

func _on_hover_exit() -> void:
	_hovered = false
	if not _is_ready() or _pressed:
		return
	_sync_pivot()
	_tween_to(Vector2.ONE, 0.0, Color.WHITE, 0.16, Tween.TRANS_CUBIC)
	_anim_tween.chain().tween_callback(_maybe_resume_idle)

func _on_button_down() -> void:
	if not _is_ready() or _button.disabled:
		return
	_pressed = true
	_stop_idle()
	_sync_pivot()
	_tween_to(PRESS_SQUASH, -_hover_tilt * 0.85, TINT_PRESS, 0.055, Tween.TRANS_QUAD)

func _on_button_up() -> void:
	_pressed = false
	if _is_ready():
		trigger_pop(false)

func _on_pressed() -> void:
	if _sparkles and _is_ready():
		UiSparkleBurst.spawn_on(_button, 10 if _is_primary else 7)

func _on_visibility_changed() -> void:
	if not _is_ready():
		return
	if _button.is_visible_in_tree():
		_sync_pivot()
		_maybe_resume_idle()
		return
	_stop_idle()
	_kill_anim()
	_hovered = false
	_pressed = false
	_button.scale = Vector2.ONE
	_button.rotation = 0.0
	_button.self_modulate = Color.WHITE

func _maybe_resume_idle() -> void:
	if not _is_primary or _hovered or _pressed or not _is_ready():
		return
	if not _button.is_visible_in_tree() or _button.disabled:
		return
	_stop_idle()
	_sync_pivot()
	var rock: float = deg_to_rad(0.85)
	_idle_tween = _make_tween()
	_idle_tween.set_loops()
	_idle_tween.set_parallel(true)
	_idle_tween.tween_property(_button, "scale", Vector2(1.032, 1.022), 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(_button, "rotation", rock, 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.chain().set_parallel(true)
	_idle_tween.tween_property(_button, "scale", Vector2(0.992, 1.006), 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(_button, "rotation", -rock, 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _tween_to(target_scale: Vector2, target_rot: float, target_tint: Color, duration: float, trans: Tween.TransitionType) -> void:
	_kill_anim()
	_anim_tween = _make_tween().set_parallel(true)
	_anim_tween.tween_property(_button, "scale", target_scale, duration).set_trans(trans).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_button, "rotation", target_rot, duration).set_trans(trans).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(_button, "self_modulate", target_tint, duration)

func _sync_pivot() -> void:
	if is_instance_valid(_button):
		_button.pivot_offset = _button.size * 0.5

func _make_tween() -> Tween:
	var tween: Tween = _button.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return tween

func _kill_anim() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null

func _stop_idle() -> void:
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	_idle_tween = null

func _is_ready() -> bool:
	return is_instance_valid(_button) and _button.is_inside_tree()

func _hover_scale() -> Vector2:
	return Vector2(1.075, 1.075) if _is_primary else Vector2(1.06, 1.06)
