class_name WordCard
extends Area2D
## Sliceable parabolic word card with apex hang-time, upright lock (±5°), and local hit mapping.

signal sliced(entry: WordEntry, card_pos: Vector2, local_hit: Vector2, swipe_dir: Vector2)
signal missed_offscreen(entry: WordEntry)

const OFFSCREEN_Y_LIMIT: float = 1420.0
const ENTERED_SCREEN_Y_THRESHOLD: float = 1220.0
const SAFE_MIN_X: float = 216.0
const SAFE_MAX_X: float = 504.0
const HIT_CLAMP_RATIO: float = 0.55

@export var card_visual: CardVisual
@export var collision_shape: CollisionShape2D
@export var visibility_notifier: VisibleOnScreenNotifier2D
@export var fall_gravity: float = 560.0
@export var apex_velocity_threshold: float = 240.0
@export var apex_gravity_scale: float = 0.15
@export var max_tilt_degrees: float = 5.0

var _entry: WordEntry
var _velocity: Vector2 = Vector2.ZERO
var _is_sliced: bool = false
var _is_paused: bool = false
var _has_entered_screen: bool = false
var _is_configured: bool = false


func _ready() -> void:
	if visibility_notifier != null:
		visibility_notifier.screen_entered.connect(_on_screen_entered)
		visibility_notifier.screen_exited.connect(_on_screen_exited)
	call_deferred("_fallback_standalone_preview")


func _physics_process(delta: float) -> void:
	if _is_sliced or _is_paused:
		return
	var speed_y: float = absf(_velocity.y)
	var effective_gravity: float = fall_gravity
	if speed_y < apex_velocity_threshold and apex_velocity_threshold > 0.0:
		var ratio: float = speed_y / apex_velocity_threshold
		effective_gravity = lerpf(fall_gravity * apex_gravity_scale, fall_gravity, ratio)

	_velocity.y += effective_gravity * delta
	position += _velocity * delta
	if position.x < SAFE_MIN_X:
		position.x = SAFE_MIN_X
		_velocity.x = absf(_velocity.x) * 0.35
	elif position.x > SAFE_MAX_X:
		position.x = SAFE_MAX_X
		_velocity.x = -absf(_velocity.x) * 0.35

	var tilt_deg: float = clampf(_velocity.x * 0.012, -max_tilt_degrees, max_tilt_degrees)
	rotation = deg_to_rad(tilt_deg)

	if not _has_entered_screen and global_position.y < ENTERED_SCREEN_Y_THRESHOLD:
		_has_entered_screen = true
	if _has_entered_screen and _velocity.y > 0.0 and global_position.y > OFFSCREEN_Y_LIMIT:
		_emit_missed_and_free()


func setup(entry: WordEntry, initial_velocity: Vector2, initial_tilt_deg: float = 0.0) -> void:
	_entry = entry
	_velocity = initial_velocity
	_is_sliced = false
	_is_paused = false
	_has_entered_screen = false
	_is_configured = true
	rotation = deg_to_rad(clampf(initial_tilt_deg, -max_tilt_degrees, max_tilt_degrees))
	if card_visual != null and _entry != null:
		card_visual.set_word(_entry.raw_word)


func slice(hit_pos: Vector2, swipe_dir: Vector2) -> void:
	if _is_sliced or _entry == null:
		return
	_is_sliced = true
	monitorable = false
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	var dir: Vector2 = swipe_dir.normalized() if swipe_dir.length_squared() > SliceMath.EPSILON else SliceMath.DEFAULT_SWIPE_DIR
	var local_dir: Vector2 = dir.rotated(-global_rotation).normalized()
	var raw_local: Vector2 = to_local(hit_pos)
	var line_anchor: Vector2 = raw_local - local_dir * raw_local.dot(local_dir)
	var limit: Vector2 = get_card_size() * 0.5 * HIT_CLAMP_RATIO
	var clamped_hit: Vector2 = Vector2(clampf(line_anchor.x, -limit.x, limit.x), clampf(line_anchor.y, -limit.y, limit.y))
	sliced.emit(_entry, global_position, clamped_hit, local_dir)
	queue_free()


func set_paused(paused: bool) -> void:
	_is_paused = paused


func get_entry() -> WordEntry:
	return _entry


func get_velocity() -> Vector2:
	return _velocity


func get_card_size() -> Vector2:
	if card_visual != null:
		return card_visual.get_card_size()
	return CardVisual.FALLBACK_CARD_SIZE


func is_sliced() -> bool:
	return _is_sliced


func _on_screen_entered() -> void:
	if global_position.y < ENTERED_SCREEN_Y_THRESHOLD:
		_has_entered_screen = true


func _on_screen_exited() -> void:
	if _is_sliced or not _has_entered_screen:
		return
	if _velocity.y > 0.0 and global_position.y > ENTERED_SCREEN_Y_THRESHOLD:
		_emit_missed_and_free()


func _emit_missed_and_free() -> void:
	if _is_sliced:
		return
	_is_sliced = true
	if _entry != null:
		missed_offscreen.emit(_entry)
	queue_free()


func _fallback_standalone_preview() -> void:
	if _is_configured:
		return
	var preview: WordEntry = WordEntry.new("KWANTITAS", "KUANTITAS", false, 4, "preview")
	position = Vector2(360.0, 1200.0)
	setup(preview, Vector2(0.0, -780.0), 0.0)
