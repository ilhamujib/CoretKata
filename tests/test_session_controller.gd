class_name TestSessionController
extends RefCounted
## Unit tests for SessionController rules, mistake_log deduplication, pause flow, and game_over.


func test_slice_non_standard_keeps_lives_and_clean_log() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: SessionController = _make_controller(state)
	var nonstd: WordEntry = WordEntry.new("APOTIK", "APOTEK", false, 3, "t1")
	if not controller.evaluate_slice(nonstd):
		failures.append("Slicing non-standard word should return true")
	if state.get_lives() != 3 or not state.get_mistake_log().is_empty():
		failures.append("Non-standard slice must keep 3 lives and empty mistake_log")
	return failures


func test_slice_standard_reduces_life_and_logs_mistake() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: SessionController = _make_controller(state)
	var lives_events: Array[int] = []
	controller.lives_changed.connect(func(l: int) -> void: lives_events.append(l))

	var std_word: WordEntry = WordEntry.new("APOTEK", "APOTEK", true, 3, "t2")
	if controller.evaluate_slice(std_word):
		failures.append("Slicing standard word should return false")
	if state.get_lives() != 2 or lives_events != [2]:
		failures.append("Expected lives=2 and signal [2], got lives=%d events=%s" % [state.get_lives(), str(lives_events)])
	if state.get_mistake_log().size() != 1 or state.get_mistake_log()[0].raw_word != "APOTEK":
		failures.append("Expected APOTEK in mistake_log")
	return failures


func test_missed_non_standard_reduces_life_and_logs_mistake() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: SessionController = _make_controller(state)
	var nonstd: WordEntry = WordEntry.new("NASEHAT", "NASIHAT", false, 3, "t3")
	if controller.evaluate_missed(nonstd):
		failures.append("Missing non-standard word should return false")
	if state.get_lives() != 2:
		failures.append("Expected lives=2 after missing non-standard word, got %d" % state.get_lives())
	if state.get_mistake_log().size() != 1 or state.get_mistake_log()[0].raw_word != "NASEHAT":
		failures.append("Expected NASEHAT logged in mistake_log")
	return failures


func test_missed_standard_is_safe_no_penalty() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: SessionController = _make_controller(state)
	var lives_events: Array[int] = []
	controller.lives_changed.connect(func(l: int) -> void: lives_events.append(l))

	var std_word: WordEntry = WordEntry.new("PRAKTIK", "PRAKTIK", true, 4, "t4")
	if not controller.evaluate_missed(std_word):
		failures.append("Missing standard word should be safe (return true)")
	if state.get_lives() != 3 or not lives_events.is_empty() or not state.get_mistake_log().is_empty():
		failures.append("Standard word miss must preserve lives and mistake_log")
	return failures


func test_mistake_log_deduplicates_by_raw_word() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: SessionController = _make_controller(state)
	controller.evaluate_missed(WordEntry.new("APOTIK", "APOTEK", false, 3, "d1"))
	controller.evaluate_missed(WordEntry.new("APOTIK", "APOTEK", false, 3, "d2"))

	if state.get_lives() != 1:
		failures.append("Both mistakes should decrement lives to 1, got %d" % state.get_lives())
	if state.get_mistake_log().size() != 1:
		failures.append("Duplicate 'APOTIK' must be deduplicated, got %d" % state.get_mistake_log().size())
	return failures


func test_pause_resume_and_game_over_at_zero_lives() -> Array[String]:
	var failures: Array[String] = []
	var state: GameState = GameState.new()
	var controller: SessionController = _make_controller(state)

	var flow_events: Array[GameState.FlowState] = []
	var game_over_states: Array[GameState] = []
	controller.flow_state_changed.connect(func(s: GameState.FlowState) -> void: flow_events.append(s))
	controller.game_over.connect(func(fs: GameState) -> void: game_over_states.append(fs))

	controller.toggle_pause()
	if state.get_flow_state() != GameState.FlowState.PAUSED:
		failures.append("Expected PAUSED state after toggle_pause()")
	controller.register_mistake(WordEntry.new("BIS", "BUS", false, 3, "p1"))
	if state.get_lives() != 3:
		failures.append("Mistakes must be ignored while PAUSED")

	controller.resume_game()
	if state.get_flow_state() != GameState.FlowState.PLAYING:
		failures.append("Expected PLAYING state after resume_game()")

	controller.register_mistake(WordEntry.new("BIS", "BUS", false, 3, "g1"))
	controller.register_mistake(WordEntry.new("IJIN", "IZIN", false, 3, "g2"))
	if not game_over_states.is_empty():
		failures.append("game_over must not emit while lives > 0")

	controller.register_mistake(WordEntry.new("POTO", "FOTO", false, 3, "g3"))
	controller.register_mistake(WordEntry.new("SAOS", "SAUS", false, 3, "g4"))

	if state.get_lives() != 0 or not state.is_game_over():
		failures.append("Expected lives=0 and GAME_OVER state")
	if game_over_states.size() != 1 or game_over_states[0] != state:
		failures.append("Expected game_over emitted once with final_state, got count=%d" % game_over_states.size())
	if flow_events != [GameState.FlowState.PAUSED, GameState.FlowState.PLAYING, GameState.FlowState.GAME_OVER]:
		failures.append("Unexpected flow_state sequence: %s" % str(flow_events))
	return failures


func _make_controller(state: GameState) -> SessionController:
	var controller: SessionController = SessionController.new()
	controller.bind_services(state)
	controller.setup()
	return controller
