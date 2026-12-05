class_name TestScoreController
extends RefCounted
## Unit tests for ScoreController scoring, per-swipe multi-slice combo, and high score persistence.


class MockSaveService extends SaveService:
	var stored_high_score: int = 0
	var save_call_count: int = 0

	func _init(initial_best: int = 0) -> void:
		stored_high_score = initial_best

	func load_high_score() -> int:
		return stored_high_score

	func save_high_score(score: int) -> bool:
		stored_high_score = maxi(0, score)
		save_call_count += 1
		return true


func test_multi_slice_combo_and_score_progression() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var mock_save: MockSaveService = MockSaveService.new(0)
	var controller: ScoreController = ScoreController.new()
	controller.bind_services(state, mock_save)

	var events: Array[Vector2i] = []
	controller.score_changed.connect(func(s: int, c: int) -> void: events.append(Vector2i(s, c)))
	controller.setup()

	var p1: int = controller.register_correct_slice()
	var p2: int = controller.register_correct_slice()
	var p3: int = controller.register_correct_slice()

	if p1 != 10 or p2 != 15 or p3 != 20:
		failures.append("Expected slice points 10, 15, 20; got %d, %d, %d" % [p1, p2, p3])
	if state.get_score() != 45:
		failures.append("Expected total score 45, got %d" % state.get_score())
	if controller.get_combo() != 3:
		failures.append("Expected combo 3, got %d" % controller.get_combo())
	if events.is_empty() or events[events.size() - 1] != Vector2i(45, 3):
		failures.append("Expected final score_changed (45, 3), got %s" % str(events))
	return failures


func test_end_swipe_resets_combo_preserves_score() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: ScoreController = ScoreController.new()
	controller.bind_services(state, MockSaveService.new(0))
	controller.setup()

	controller.register_correct_slice()
	controller.register_correct_slice()
	controller.end_swipe()

	if controller.get_combo() != 0:
		failures.append("Expected combo 0 after end_swipe(), got %d" % controller.get_combo())
	if state.get_score() != 25:
		failures.append("Expected score preserved at 25, got %d" % state.get_score())

	var next_pts: int = controller.register_correct_slice()
	if next_pts != 10 or controller.get_combo() != 1:
		failures.append("Expected fresh swipe to award 10 pts (combo=1), got %d (combo=%d)" % [next_pts, controller.get_combo()])
	return failures


func test_reset_combo_on_mistake() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: ScoreController = ScoreController.new()
	controller.bind_services(state, MockSaveService.new(0))
	controller.setup()

	controller.register_correct_slice()
	controller.register_correct_slice()
	var combo_events: Array[int] = []
	controller.score_changed.connect(func(_s: int, c: int) -> void: combo_events.append(c))
	controller.reset_combo()

	if controller.get_combo() != 0 or combo_events != [0]:
		failures.append("Expected combo reset to 0 and signal [0], got combo=%d events=%s" % [controller.get_combo(), str(combo_events)])
	return failures


func test_high_score_updates_and_persists_via_mock() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var mock_save: MockSaveService = MockSaveService.new(20)
	var controller: ScoreController = ScoreController.new()
	controller.bind_services(state, mock_save)

	var high_events: Array[int] = []
	controller.high_score_changed.connect(func(h: int) -> void: high_events.append(h))
	controller.setup()

	controller.register_correct_slice()
	if state.get_high_score() != 20 or mock_save.save_call_count != 0:
		failures.append("Score 10 must not overwrite high_score 20 (best=%d calls=%d)" % [state.get_high_score(), mock_save.save_call_count])

	controller.register_correct_slice()
	if state.get_high_score() != 25 or mock_save.stored_high_score != 25 or mock_save.save_call_count != 1:
		failures.append("Score 25 should persist new high_score (best=%d stored=%d calls=%d)" % [state.get_high_score(), mock_save.stored_high_score, mock_save.save_call_count])
	if high_events.size() != 1 or high_events[0] != 25:
		failures.append("Expected high_score_changed(25), got %s" % str(high_events))
	return failures


func test_save_service_temp_file_roundtrip_and_cleanup() -> Array[String]:
	var failures: Array[String] = []
	var tmp_path: String = "user://test_coret_kata_tmp_save.cfg"
	var svc: SaveService = SaveService.new(tmp_path)
	svc.setup()

	if not svc.save_high_score(135) or svc.load_high_score() != 135:
		failures.append("SaveService high_score roundtrip failed")
	if not svc.save_muted(true) or not svc.load_muted():
		failures.append("SaveService muted roundtrip failed")

	var abs_path: String = ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(tmp_path):
		var rm_err: Error = DirAccess.remove_absolute(abs_path)
		if rm_err != OK:
			failures.append("Failed to clean up temp save file: err=%d" % rm_err)
	return failures
