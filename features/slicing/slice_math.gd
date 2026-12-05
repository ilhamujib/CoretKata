class_name SliceMath
extends RefCounted
## Pure static geometry utility for dynamic off-center zigzag paper tearing and polygon splitting.


class SplitResult extends RefCounted:
	var left_polygon: PackedVector2Array = PackedVector2Array()
	var right_polygon: PackedVector2Array = PackedVector2Array()
	var seam_points: PackedVector2Array = PackedVector2Array()
	var separation_normal: Vector2 = Vector2.LEFT

	func is_valid() -> bool:
		return left_polygon.size() >= 3 and right_polygon.size() >= 3 and seam_points.size() >= 2


const DEFAULT_SWIPE_DIR: Vector2 = Vector2(0.0, 1.0)
const EPSILON: float = 0.0001
const MAX_HIT_RATIO: float = 0.85

static func generate_zigzag_points(
	start_point: Vector2,
	end_point: Vector2,
	segments: int = 6,
	amplitude: float = 8.0,
	bounds_half_size: Vector2 = Vector2.ZERO
) -> PackedVector2Array:
	var clamped_segments: int = maxi(2, segments)
	var delta: Vector2 = end_point - start_point
	var seg_len: float = delta.length()
	var dir: Vector2 = delta / seg_len if seg_len > EPSILON else DEFAULT_SWIPE_DIR
	var normal: Vector2 = Vector2(-dir.y, dir.x)
	var safe_amp: float = minf(absf(amplitude), seg_len * 0.09)
	if bounds_half_size.x > EPSILON and bounds_half_size.y > EPSILON:
		safe_amp = minf(safe_amp, minf(bounds_half_size.x, bounds_half_size.y) * 0.25)

	var points: PackedVector2Array = PackedVector2Array()
	points.append(start_point)
	for i: int in range(1, clamped_segments):
		var t: float = float(i) / float(clamped_segments)
		var sign_val: float = 1.0 if (i % 2 == 1) else -1.0
		var pt: Vector2 = start_point.lerp(end_point, t) + normal * (sign_val * safe_amp)
		if bounds_half_size.x > EPSILON and bounds_half_size.y > EPSILON:
			pt.x = clampf(pt.x, -bounds_half_size.x, bounds_half_size.x)
			pt.y = clampf(pt.y, -bounds_half_size.y, bounds_half_size.y)
		points.append(pt)
	points.append(end_point)
	return points

static func split_card(
	card_size: Vector2,
	swipe_dir: Vector2,
	local_hit: Vector2 = Vector2.ZERO,
	segments: int = 6,
	amplitude: float = 8.0
) -> SplitResult:
	var result: SplitResult = SplitResult.new()
	var hw: float = maxf(2.0, absf(card_size.x) * 0.5)
	var hh: float = maxf(2.0, absf(card_size.y) * 0.5)
	var dir: Vector2 = swipe_dir.normalized() if swipe_dir.length_squared() > EPSILON else DEFAULT_SWIPE_DIR
	var normal: Vector2 = Vector2(-dir.y, dir.x)
	var origin: Vector2 = Vector2(
		clampf(local_hit.x, -hw * MAX_HIT_RATIO, hw * MAX_HIT_RATIO),
		clampf(local_hit.y, -hh * MAX_HIT_RATIO, hh * MAX_HIT_RATIO)
	)

	var t_range: Vector2 = _intersect_line_with_box(origin, dir, hw, hh)
	var p_start: Vector2 = origin + dir * t_range.x
	var p_end: Vector2 = origin + dir * t_range.y
	var seam: PackedVector2Array = generate_zigzag_points(p_start, p_end, segments, amplitude, Vector2(hw, hh))

	var corners: Array[Vector2] = [Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)]
	var left_corners: Array[Vector2] = []
	var right_corners: Array[Vector2] = []
	for corner: Vector2 in corners:
		var side: float = (corner - origin).dot(normal)
		if side > EPSILON:
			left_corners.append(corner)
		elif side < -EPSILON:
			right_corners.append(corner)

	_sort_by_perimeter(left_corners, _perimeter_param(p_end, hw, hh), hw, hh)
	_sort_by_perimeter(right_corners, _perimeter_param(p_start, hw, hh), hw, hh)

	var left_poly: PackedVector2Array = PackedVector2Array(seam)
	for corner: Vector2 in left_corners:
		left_poly.append(corner)
	var right_poly: PackedVector2Array = PackedVector2Array()
	for i: int in range(seam.size() - 1, -1, -1):
		right_poly.append(seam[i])
	for corner: Vector2 in right_corners:
		right_poly.append(corner)

	result.left_polygon = left_poly
	result.right_polygon = right_poly
	result.seam_points = seam
	result.separation_normal = normal
	return result

static func compute_signed_area(polygon: PackedVector2Array) -> float:
	var count: int = polygon.size()
	if count < 3:
		return 0.0
	var area_sum: float = 0.0
	for i: int in range(count):
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % count]
		area_sum += a.x * b.y - b.x * a.y
	return area_sum * 0.5

static func compute_centroid(polygon: PackedVector2Array) -> Vector2:
	if polygon.is_empty():
		return Vector2.ZERO
	var total: Vector2 = Vector2.ZERO
	for pt: Vector2 in polygon:
		total += pt
	return total / float(polygon.size())

static func _intersect_line_with_box(origin: Vector2, dir: Vector2, hw: float, hh: float) -> Vector2:
	var t_min: float = -INF
	var t_max: float = INF
	if absf(dir.x) > EPSILON:
		var tx1: float = (-hw - origin.x) / dir.x
		var tx2: float = (hw - origin.x) / dir.x
		t_min = maxf(t_min, minf(tx1, tx2))
		t_max = minf(t_max, maxf(tx1, tx2))
	if absf(dir.y) > EPSILON:
		var ty1: float = (-hh - origin.y) / dir.y
		var ty2: float = (hh - origin.y) / dir.y
		t_min = maxf(t_min, minf(ty1, ty2))
		t_max = minf(t_max, maxf(ty1, ty2))
	return Vector2(t_min, t_max)

static func _perimeter_param(pt: Vector2, hw: float, hh: float) -> float:
	if absf(pt.y + hh) <= 0.05:
		return clampf((pt.x + hw) / (2.0 * hw), 0.0, 1.0)
	if absf(pt.x - hw) <= 0.05:
		return 1.0 + clampf((pt.y + hh) / (2.0 * hh), 0.0, 1.0)
	if absf(pt.y - hh) <= 0.05:
		return 2.0 + clampf((hw - pt.x) / (2.0 * hw), 0.0, 1.0)
	return 3.0 + clampf((hh - pt.y) / (2.0 * hh), 0.0, 1.0)

static func _sort_by_perimeter(points: Array[Vector2], start_param: float, hw: float, hh: float) -> void:
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		var da: float = fposmod(_perimeter_param(a, hw, hh) - start_param, 4.0)
		var db: float = fposmod(_perimeter_param(b, hw, hh) - start_param, 4.0)
		return da < db
	)
