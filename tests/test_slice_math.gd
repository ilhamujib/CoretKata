class_name TestSliceMath
extends RefCounted
## Unit tests for SliceMath centered and off-center zigzag polygon card splitting.

const CARD_SIZE: Vector2 = Vector2(400.0, 140.0)
const FULL_AREA: float = 56000.0


func test_zigzag_points_endpoints_and_bounds() -> Array[String]:
	var failures: Array[String] = []
	var half_bounds: Vector2 = CARD_SIZE * 0.5
	var p_start: Vector2 = Vector2(0.0, -half_bounds.y)
	var p_end: Vector2 = Vector2(0.0, half_bounds.y)
	var pts: PackedVector2Array = SliceMath.generate_zigzag_points(p_start, p_end, 6, 8.0, half_bounds)

	if pts.size() != 7:
		failures.append("Expected 7 zigzag points for 6 segments, got %d" % pts.size())
	if pts[0].distance_to(p_start) > 0.01 or pts[pts.size() - 1].distance_to(p_end) > 0.01:
		failures.append("Zigzag endpoints do not match cut boundary points")
	for pt: Vector2 in pts:
		if absf(pt.x) > half_bounds.x + 0.01 or absf(pt.y) > half_bounds.y + 0.01:
			failures.append("Zigzag point out of card bounds: %s" % str(pt))
	if pts[1].x * pts[2].x >= 0.0:
		failures.append("Interior zigzag vertices should alternate sides")
	return failures


func test_split_card_centered_cardinal_and_diagonal() -> Array[String]:
	var failures: Array[String] = []
	var directions: Array[Vector2] = [
		Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0),
		Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(400.0, 140.0), Vector2.ZERO,
	]
	for dir: Vector2 in directions:
		failures.append_array(_verify_split_invariants(dir, Vector2.ZERO))
	return failures


func test_split_card_off_center_top_and_bottom() -> Array[String]:
	var failures: Array[String] = []
	# dir=(1,0) => normal=(0,1): left_poly is BOTTOM (+y), right_poly is TOP (-y)
	var top_cut: SliceMath.SplitResult = SliceMath.split_card(CARD_SIZE, Vector2(1.0, 0.0), Vector2(0.0, -35.0))
	failures.append_array(_verify_split_invariants(Vector2(1.0, 0.0), Vector2(0.0, -35.0)))
	var top_area: float = SliceMath.compute_signed_area(top_cut.right_polygon)
	var bottom_area: float = SliceMath.compute_signed_area(top_cut.left_polygon)
	if top_area >= bottom_area:
		failures.append("Top cut (-35) expected smaller top piece than bottom (top=%.1f bottom=%.1f)" % [top_area, bottom_area])

	var bot_cut: SliceMath.SplitResult = SliceMath.split_card(CARD_SIZE, Vector2(1.0, 0.0), Vector2(0.0, 35.0))
	failures.append_array(_verify_split_invariants(Vector2(1.0, 0.0), Vector2(0.0, 35.0)))
	var top_area_2: float = SliceMath.compute_signed_area(bot_cut.right_polygon)
	var bottom_area_2: float = SliceMath.compute_signed_area(bot_cut.left_polygon)
	if bottom_area_2 >= top_area_2:
		failures.append("Bottom cut (+35) expected smaller bottom piece than top (top=%.1f bottom=%.1f)" % [top_area_2, bottom_area_2])
	return failures


func test_split_card_off_center_left_and_right() -> Array[String]:
	var failures: Array[String] = []
	# dir=(0,1) => normal=(-1,0): left_poly is LEFT (-x), right_poly is RIGHT (+x)
	var left_cut: SliceMath.SplitResult = SliceMath.split_card(CARD_SIZE, Vector2(0.0, 1.0), Vector2(-95.0, 0.0))
	failures.append_array(_verify_split_invariants(Vector2(0.0, 1.0), Vector2(-95.0, 0.0)))
	if SliceMath.compute_signed_area(left_cut.left_polygon) >= SliceMath.compute_signed_area(left_cut.right_polygon):
		failures.append("Left cut (-95) expected smaller left piece than right")

	var right_cut: SliceMath.SplitResult = SliceMath.split_card(CARD_SIZE, Vector2(0.0, 1.0), Vector2(95.0, 0.0))
	failures.append_array(_verify_split_invariants(Vector2(0.0, 1.0), Vector2(95.0, 0.0)))
	if SliceMath.compute_signed_area(right_cut.right_polygon) >= SliceMath.compute_signed_area(right_cut.left_polygon):
		failures.append("Right cut (+95) expected smaller right piece than left")
	return failures


func test_split_card_off_center_diagonals_and_extreme_clamp() -> Array[String]:
	var failures: Array[String] = []
	var cases: Array[Array] = [
		[Vector2(1.0, 1.0), Vector2(90.0, -30.0)],
		[Vector2(1.0, -1.0), Vector2(-90.0, -30.0)],
		[Vector2(-2.0, 1.0), Vector2(85.0, 28.0)],
		[Vector2(1.0, 3.0), Vector2(-80.0, 25.0)],
		[Vector2(1.0, 1.0), Vector2(500.0, 500.0)],
	]
	for pair: Array in cases:
		var dir: Vector2 = pair[0]
		var hit: Vector2 = pair[1]
		failures.append_array(_verify_split_invariants(dir, hit))
	return failures


func _verify_split_invariants(swipe_dir: Vector2, local_hit: Vector2) -> Array[String]:
	var failures: Array[String] = []
	var tag: String = "dir=%s hit=%s" % [str(swipe_dir), str(local_hit)]
	var split: SliceMath.SplitResult = SliceMath.split_card(CARD_SIZE, swipe_dir, local_hit, 6, 8.0)

	if not split.is_valid():
		failures.append("%s: SplitResult is invalid" % tag)
		return failures
	var area_l: float = SliceMath.compute_signed_area(split.left_polygon)
	var area_r: float = SliceMath.compute_signed_area(split.right_polygon)
	if area_l <= 0.0 or area_r <= 0.0:
		failures.append("%s: Winding area must be positive (L=%.1f, R=%.1f)" % [tag, area_l, area_r])
	if absf((area_l + area_r) - FULL_AREA) > 2.0:
		failures.append("%s: Sum of split areas %.1f != %.1f" % [tag, area_l + area_r, FULL_AREA])

	var hw: float = CARD_SIZE.x * 0.5
	var hh: float = CARD_SIZE.y * 0.5
	var clamped_origin: Vector2 = Vector2(
		clampf(local_hit.x, -hw * SliceMath.MAX_HIT_RATIO, hw * SliceMath.MAX_HIT_RATIO),
		clampf(local_hit.y, -hh * SliceMath.MAX_HIT_RATIO, hh * SliceMath.MAX_HIT_RATIO)
	)
	var centroid_l: Vector2 = SliceMath.compute_centroid(split.left_polygon)
	var centroid_r: Vector2 = SliceMath.compute_centroid(split.right_polygon)
	if (centroid_l - clamped_origin).dot(split.separation_normal) <= 0.0:
		failures.append("%s: Left centroid not on +normal side" % tag)
	if (centroid_r - clamped_origin).dot(split.separation_normal) >= 0.0:
		failures.append("%s: Right centroid not on -normal side" % tag)

	for pt: Vector2 in split.left_polygon:
		if absf(pt.x) > hw + 0.05 or absf(pt.y) > hh + 0.05:
			failures.append("%s: Left vertex out of bounds: %s" % [tag, str(pt)])
	for pt: Vector2 in split.right_polygon:
		if absf(pt.x) > hw + 0.05 or absf(pt.y) > hh + 0.05:
			failures.append("%s: Right vertex out of bounds: %s" % [tag, str(pt)])
	return failures
