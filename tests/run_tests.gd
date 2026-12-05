extends SceneTree
## Lightweight headless CLI test runner executing all tests/test_*.gd scripts.

const TESTS_DIR: String = "res://tests"


func _init() -> void:
	var test_files: PackedStringArray = _discover_test_files()
	if test_files.is_empty():
		print("[TEST] No test_*.gd files found in %s" % TESTS_DIR)
		quit(1)
		return

	var total_passed: int = 0
	var total_failed: int = 0

	for file_path: String in test_files:
		var counts: Vector2i = _run_suite_file(file_path)
		total_passed += counts.x
		total_failed += counts.y

	print("\n========================================")
	print("[TEST SUMMARY] Passed: %d | Failed: %d" % [total_passed, total_failed])
	print("========================================")
	quit(0 if total_failed == 0 else 1)


func _discover_test_files() -> PackedStringArray:
	var files: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(TESTS_DIR)
	if dir == null:
		push_error("Cannot open tests directory: %s" % TESTS_DIR)
		return files
	dir.list_dir_begin()
	var entry_name: String = dir.get_next()
	while not entry_name.is_empty():
		if not dir.current_is_dir() and entry_name.begins_with("test_") and entry_name.ends_with(".gd"):
			files.append("%s/%s" % [TESTS_DIR, entry_name])
		entry_name = dir.get_next()
	dir.list_dir_end()
	files.sort()
	return files


func _run_suite_file(file_path: String) -> Vector2i:
	var passed: int = 0
	var failed: int = 0
	var res: Resource = load(file_path)
	if not (res is GDScript):
		printerr("[ERROR] Failed to load script: %s" % file_path)
		return Vector2i(0, 1)

	var script_res: GDScript = res
	var instance_val: Variant = script_res.new()
	if not (instance_val is Object):
		printerr("[ERROR] Failed to instantiate suite: %s" % file_path)
		return Vector2i(0, 1)

	var suite: Object = instance_val
	print("\n--- Suite: %s ---" % file_path.get_file())
	var methods: Array[Dictionary] = suite.get_method_list()
	for method_info: Dictionary in methods:
		var name_val: Variant = method_info.get("name", "")
		var method_name: String = str(name_val)
		if not method_name.begins_with("test_"):
			continue
		var result_val: Variant = suite.call(method_name)
		var failures: Array[String] = []
		if result_val is Array:
			var raw_failures: Array = result_val
			failures.assign(raw_failures)
		if failures.is_empty():
			passed += 1
			print("  [PASS] %s" % method_name)
		else:
			failed += 1
			print("  [FAIL] %s" % method_name)
			for msg: String in failures:
				print("         -> %s" % msg)
	return Vector2i(passed, failed)
