class_name BladeTrail
extends Node2D
## Continuous Fruit Ninja-style pointer/touch swipe trail with smooth tail decay,
## burst combo window, and Area2D raycast slicing.

signal swipe_started()
signal slice_hit(target: Node2D, hit_pos: Vector2, swipe_dir: Vector2)
signal swipe_ended()

const MAX_HITS_PER_SEGMENT: int = 8
const MIN_SEGMENT_LENGTH: float = 4.0
const MAX_MOTION_DT: float = 0.05

@export var trail_line: Line2D
@export var max_points: int = 18
@export var trail_lifetime: float = 0.16
@export var min_slice_speed: float = 180.0
@export var combo_burst_window: float = 0.35
@export var slice_collision_mask: int = 1

var _is_active: bool = true
var _is_swiping: bool = false
var _has_hit_in_burst: bool = false
var _burst_elapsed: float = 0.0
var _last_pos: Vector2 = Vector2.ZERO
var _last_motion_msec: int = 0
var _hit_instance_ids: Dictionary = {}
var _points: PackedVector2Array = PackedVector2Array()
var _point_ages: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	if trail_line != null:
		trail_line.clear_points()


func _process(delta: float) -> void:
	_decay_trail_points(delta)
	if _is_swiping and _has_hit_in_burst:
		_burst_elapsed += delta
		if _burst_elapsed >= combo_burst_window:
			_has_hit_in_burst = false
			_burst_elapsed = 0.0
			_hit_instance_ids.clear()
			swipe_ended.emit()
	_sync_trail_line()


func _input(event: InputEvent) -> void:
	if not _is_active:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_swipe(get_global_mouse_position())
			elif _is_swiping:
				_end_swipe()
	elif event is InputEventMouseMotion and _is_swiping:
		_process_motion(get_global_mouse_position())


func set_active(active: bool) -> void:
	_is_active = active
	if not _is_active:
		if _is_swiping:
			_end_swipe()
		_points.clear()
		_point_ages.clear()
		_sync_trail_line()


func is_swiping() -> bool:
	return _is_swiping


func _begin_swipe(pos: Vector2) -> void:
	_is_swiping = true
	_has_hit_in_burst = false
	_burst_elapsed = 0.0
	_last_pos = pos
	_last_motion_msec = Time.get_ticks_msec()
	_hit_instance_ids.clear()
	_points.clear()
	_point_ages.clear()
	_append_point(pos)
	_sync_trail_line()
	swipe_started.emit()


func _end_swipe() -> void:
	if not _is_swiping:
		return
	_is_swiping = false
	_has_hit_in_burst = false
	_burst_elapsed = 0.0
	_hit_instance_ids.clear()
	swipe_ended.emit()


func _process_motion(current_pos: Vector2) -> void:
	var segment: Vector2 = current_pos - _last_pos
	var dist: float = segment.length()
	if dist < MIN_SEGMENT_LENGTH:
		return
	var now_msec: int = Time.get_ticks_msec()
	var dt: float = clampf(float(now_msec - _last_motion_msec) * 0.001, 0.008, MAX_MOTION_DT)
	_last_motion_msec = now_msec
	if _points.is_empty():
		_append_point(_last_pos)
	_append_point(current_pos)
	if dist / dt >= min_slice_speed:
		_cast_slice_segment(_last_pos, current_pos, segment.normalized())
	_last_pos = current_pos
	_sync_trail_line()


func _append_point(pos: Vector2) -> void:
	_points.append(pos)
	_point_ages.append(0.0)
	while _points.size() > max_points:
		_points.remove_at(0)
		_point_ages.remove_at(0)


func _decay_trail_points(delta: float) -> void:
	if _points.is_empty():
		return
	var count: int = _point_ages.size()
	for i: int in range(count):
		_point_ages[i] += delta
	while not _point_ages.is_empty() and _point_ages[0] >= trail_lifetime:
		_points.remove_at(0)
		_point_ages.remove_at(0)
	if _points.is_empty() and not _has_hit_in_burst:
		_hit_instance_ids.clear()


func _cast_slice_segment(from_pos: Vector2, to_pos: Vector2, swipe_dir: Vector2) -> void:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var excluded_rids: Array[RID] = []
	for _step: int in range(MAX_HITS_PER_SEGMENT):
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from_pos, to_pos, slice_collision_mask, excluded_rids
		)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		query.hit_from_inside = true
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			break
		var rid_val: Variant = hit.get("rid", RID())
		if rid_val is RID:
			var hit_rid: RID = rid_val
			excluded_rids.append(hit_rid)
		var pos_val: Variant = hit.get("position", to_pos)
		var hit_pos: Vector2 = pos_val if pos_val is Vector2 else to_pos
		var collider_val: Variant = hit.get("collider", null)
		if collider_val is Node2D:
			var target: Node2D = collider_val
			var inst_id: int = target.get_instance_id()
			if not _hit_instance_ids.has(inst_id):
				_hit_instance_ids[inst_id] = true
				_has_hit_in_burst = true
				_burst_elapsed = 0.0
				slice_hit.emit(target, hit_pos, swipe_dir)


func _sync_trail_line() -> void:
	if trail_line == null:
		return
	var local_pts: PackedVector2Array = PackedVector2Array()
	for pt: Vector2 in _points:
		local_pts.append(to_local(pt))
	trail_line.points = local_pts
