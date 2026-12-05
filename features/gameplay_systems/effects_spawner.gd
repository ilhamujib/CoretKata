class_name EffectsSpawner
extends Node2D
## Dedicated VFX coordinator spawning SlicedHalf pairs, paper scraps, CorrectionStamps, and screen shake.

const HALF_SEPARATION_SPEED: float = 185.0
const HALF_SWIPE_FOLLOW_SPEED: float = 80.0
const HALF_UPWARD_IMPULSE: float = -95.0
const HALF_SPIN_MIN: float = 2.0
const HALF_SPIN_MAX: float = 3.6

@export var sliced_half_scene: PackedScene
@export var correction_stamp_scene: PackedScene
@export var scrap_particle_texture: Texture2D
@export var shake_target: Node2D

var _shake_origin: Vector2 = Vector2.ZERO
var _shake_intensity: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration: float = 0.0


func _ready() -> void:
	if shake_target != null:
		_shake_origin = shake_target.position


func _process(delta: float) -> void:
	if _shake_time_left <= 0.0 or shake_target == null:
		return
	_shake_time_left = maxf(0.0, _shake_time_left - delta)
	if _shake_time_left <= 0.0:
		shake_target.position = _shake_origin
		return
	var ratio: float = _shake_time_left / maxf(0.01, _shake_duration)
	var mag: float = _shake_intensity * ratio
	shake_target.position = _shake_origin + Vector2(randf_range(-mag, mag), randf_range(-mag, mag))


func bind_services(target_for_shake: Node2D) -> void:
	shake_target = target_for_shake
	if shake_target != null:
		_shake_origin = shake_target.position


func setup() -> void:
	_shake_time_left = 0.0
	if shake_target != null:
		shake_target.position = _shake_origin
	clear_effects()


func play_slice_feedback(
	entry: WordEntry,
	card_global_pos: Vector2,
	local_hit: Vector2,
	swipe_dir: Vector2,
	is_correct: bool
) -> void:
	spawn_slice_effect(entry.raw_word, CardVisual.FALLBACK_CARD_SIZE, card_global_pos, local_hit, swipe_dir)
	var caption: String = entry.standard_word if is_correct else "Sudah Baku!"
	spawn_correction_stamp(card_global_pos, is_correct, caption)
	if not is_correct:
		trigger_screen_shake(11.0, 0.22)


func spawn_slice_effect(
	word_text: String,
	card_size: Vector2,
	card_global_pos: Vector2,
	local_hit: Vector2,
	swipe_dir: Vector2
) -> void:
	var spawn_pos: Vector2 = to_local(card_global_pos)
	var dir: Vector2 = swipe_dir.normalized() if swipe_dir.length_squared() > SliceMath.EPSILON else SliceMath.DEFAULT_SWIPE_DIR
	var split: SliceMath.SplitResult = SliceMath.split_card(card_size, dir, local_hit, 6, 8.0)
	if sliced_half_scene != null and split.is_valid():
		var sep: Vector2 = split.separation_normal * HALF_SEPARATION_SPEED
		var follow: Vector2 = dir * HALF_SWIPE_FOLLOW_SPEED
		var lift: Vector2 = Vector2(0.0, HALF_UPWARD_IMPULSE)
		_spawn_half(word_text, split.left_polygon, split.seam_points, spawn_pos, sep + follow + lift, -randf_range(HALF_SPIN_MIN, HALF_SPIN_MAX))
		_spawn_half(word_text, split.right_polygon, split.seam_points, spawn_pos, -sep + follow * 0.7 + lift, randf_range(HALF_SPIN_MIN, HALF_SPIN_MAX))
	_spawn_paper_scraps(spawn_pos + local_hit)


func spawn_correction_stamp(card_global_pos: Vector2, is_correct: bool, caption_text: String) -> void:
	if correction_stamp_scene == null:
		return
	var inst: Node = correction_stamp_scene.instantiate()
	if not (inst is CorrectionStamp):
		inst.queue_free()
		return
	var stamp: CorrectionStamp = inst
	stamp.position = to_local(card_global_pos)
	add_child(stamp)
	stamp.play_stamp(is_correct, caption_text)


func trigger_screen_shake(intensity: float = 10.0, duration: float = 0.22) -> void:
	if shake_target == null:
		return
	_shake_intensity = intensity
	_shake_duration = maxf(0.05, duration)
	_shake_time_left = _shake_duration


func clear_effects() -> void:
	for child: Node in get_children():
		child.queue_free()


func _spawn_half(word: String, poly: PackedVector2Array, seam: PackedVector2Array, pos: Vector2, vel: Vector2, spin: float) -> void:
	var inst: Node = sliced_half_scene.instantiate()
	if not (inst is SlicedHalf):
		inst.queue_free()
		return
	var half: SlicedHalf = inst
	half.position = pos
	add_child(half)
	half.setup_half(word, poly, seam, vel, spin)


func _spawn_paper_scraps(pos: Vector2) -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = pos
	p.texture = scrap_particle_texture
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 14
	p.lifetime = 0.65
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 310.0
	p.gravity = Vector2(0.0, 720.0)
	p.angular_velocity_min = -320.0
	p.angular_velocity_max = 320.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.55
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true
