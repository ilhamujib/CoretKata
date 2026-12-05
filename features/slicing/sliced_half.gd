class_name SlicedHalf
extends Node2D
## One clipped half of a torn WordCard composing CardVisual inside a zigzag Polygon2D mask.

const OFFSCREEN_Y_LIMIT: float = 1520.0
const SEAM_END_INSET: float = 7.0

@export var clip_polygon: Polygon2D
@export var card_visual: CardVisual
@export var tear_edge_line: Line2D
@export var gravity: float = 1350.0
@export var fade_delay: float = 0.25
@export var fade_duration: float = 0.55

var _velocity: Vector2 = Vector2.ZERO
var _angular_velocity: float = 0.0
var _elapsed: float = 0.0
var _is_configured: bool = false


func _ready() -> void:
	call_deferred("_fallback_standalone_preview")


func _process(delta: float) -> void:
	_elapsed += delta
	_velocity.y += gravity * delta
	position += _velocity * delta
	rotation += _angular_velocity * delta

	if _elapsed > fade_delay and fade_duration > 0.0:
		var fade_t: float = clampf((_elapsed - fade_delay) / fade_duration, 0.0, 1.0)
		modulate.a = 1.0 - fade_t
		if fade_t >= 1.0:
			queue_free()
			return

	if global_position.y > OFFSCREEN_Y_LIMIT:
		queue_free()


func setup_half(
	word_text: String,
	polygon: PackedVector2Array,
	seam_points: PackedVector2Array,
	launch_velocity: Vector2,
	spin_speed: float
) -> void:
	_is_configured = true
	if card_visual != null:
		card_visual.set_word(word_text)
	if clip_polygon != null:
		clip_polygon.polygon = polygon
	if tear_edge_line != null:
		tear_edge_line.points = _inset_seam_endpoints(seam_points, SEAM_END_INSET)
	_velocity = launch_velocity
	_angular_velocity = spin_speed
	_elapsed = 0.0
	modulate.a = 1.0


func _inset_seam_endpoints(seam: PackedVector2Array, inset: float) -> PackedVector2Array:
	if seam.size() < 2:
		return seam
	var trimmed: PackedVector2Array = seam.duplicate()
	var last_idx: int = trimmed.size() - 1
	var start_dir: Vector2 = (trimmed[1] - trimmed[0]).normalized()
	var end_dir: Vector2 = (trimmed[last_idx - 1] - trimmed[last_idx]).normalized()
	trimmed[0] = trimmed[0] + start_dir * minf(inset, trimmed[0].distance_to(trimmed[1]) * 0.45)
	trimmed[last_idx] = trimmed[last_idx] + end_dir * minf(inset, trimmed[last_idx].distance_to(trimmed[last_idx - 1]) * 0.45)
	return trimmed


func _fallback_standalone_preview() -> void:
	if _is_configured:
		return
	var card_size: Vector2 = card_visual.get_card_size() if card_visual != null else Vector2(400.0, 140.0)
	var preview_split: SliceMath.SplitResult = SliceMath.split_card(card_size, Vector2(0.25, 1.0), Vector2(40.0, -15.0))
	position = Vector2(360.0, 520.0)
	setup_half("APOTIK", preview_split.left_polygon, preview_split.seam_points, Vector2(-120.0, -180.0), -1.8)
