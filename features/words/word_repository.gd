class_name WordRepository
extends RefCounted
## Loader and grade-filtered random provider for KBBI word entries (words_sd.json).

const DEFAULT_JSON_PATH: String = "res://features/words/words_sd.json"
const GRADE_ALL: int = 0

var _json_path: String = DEFAULT_JSON_PATH
var _all_entries: Array[WordEntry] = []
var _last_raw_word: String = ""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_json_path: String = DEFAULT_JSON_PATH) -> void:
	_json_path = p_json_path
	_rng.randomize()


func bind_services(json_path: String) -> void:
	if not json_path.is_empty():
		_json_path = json_path


func setup() -> void:
	_rng.randomize()
	_last_raw_word = ""
	load_from_file(_json_path)


func load_from_file(path: String = "") -> bool:
	var target_path: String = _json_path if path.is_empty() else path
	if not FileAccess.file_exists(target_path):
		push_error("WordRepository: file not found at '%s'" % target_path)
		return false
	var file: FileAccess = FileAccess.open(target_path, FileAccess.READ)
	if file == null:
		push_error("WordRepository: cannot open '%s'" % target_path)
		return false
	var content: String = file.get_as_text()
	file.close()
	return load_from_json_string(content)


func load_from_json_string(json_text: String) -> bool:
	var json: JSON = JSON.new()
	var err: Error = json.parse(json_text)
	if err != OK:
		push_error("WordRepository: JSON error line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return false
	var root_data: Variant = json.data
	if not (root_data is Dictionary):
		push_error("WordRepository: JSON root must be a Dictionary.")
		return false
	var root_dict: Dictionary = root_data
	var words_val: Variant = root_dict.get("words", [])
	if not (words_val is Array):
		push_error("WordRepository: 'words' field must be an Array.")
		return false
	var raw_items: Array = words_val
	var parsed: Array = []
	for item: Variant in raw_items:
		if item is Dictionary:
			var entry_dict: Dictionary = item
			parsed.append(WordEntry.from_dict(entry_dict))
	_all_entries.assign(parsed)
	_last_raw_word = ""
	return not _all_entries.is_empty()


func get_all_entries() -> Array[WordEntry]:
	var copy: Array[WordEntry] = []
	copy.assign(_all_entries)
	return copy


func get_entries_by_grade(grade_level: int) -> Array[WordEntry]:
	if grade_level == GRADE_ALL:
		return get_all_entries()
	var filtered: Array[WordEntry] = []
	for entry: WordEntry in _all_entries:
		if entry.grade_level == grade_level:
			filtered.append(entry)
	return filtered


func get_random_entry(grade_level: int = GRADE_ALL) -> WordEntry:
	var pool: Array[WordEntry] = get_entries_by_grade(grade_level)
	if pool.is_empty():
		return null
	var candidates: Array[WordEntry] = []
	for entry: WordEntry in pool:
		if entry.raw_word != _last_raw_word:
			candidates.append(entry)
	var active_pool: Array[WordEntry] = candidates if not candidates.is_empty() else pool
	var idx: int = _rng.randi_range(0, active_pool.size() - 1)
	var chosen: WordEntry = active_pool[idx]
	_last_raw_word = chosen.raw_word
	return chosen


func set_rng_seed(seed_value: int) -> void:
	_rng.seed = seed_value


func reset_history() -> void:
	_last_raw_word = ""
