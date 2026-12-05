class_name SaveService
extends RefCounted
## Local persistence service for high score and audio mute preference.

const DEFAULT_SAVE_PATH: String = "user://coret_kata_save.cfg"
const SECTION_PROGRESS: String = "progress"
const KEY_HIGH_SCORE: String = "high_score"
const SECTION_SETTINGS: String = "settings"
const KEY_MUTED: String = "muted"

var _save_path: String = DEFAULT_SAVE_PATH


func _init(p_save_path: String = DEFAULT_SAVE_PATH) -> void:
	_save_path = p_save_path


func bind_services(save_path: String) -> void:
	if not save_path.is_empty():
		_save_path = save_path


func setup() -> void:
	pass


func load_high_score() -> int:
	var config: ConfigFile = _load_config()
	var val: Variant = config.get_value(SECTION_PROGRESS, KEY_HIGH_SCORE, 0)
	if val is int:
		var score_i: int = val
		return maxi(0, score_i)
	if val is float:
		var score_f: float = val
		return maxi(0, int(score_f))
	return 0


func save_high_score(score: int) -> bool:
	var config: ConfigFile = _load_config()
	config.set_value(SECTION_PROGRESS, KEY_HIGH_SCORE, maxi(0, score))
	return config.save(_save_path) == OK


func load_muted() -> bool:
	var config: ConfigFile = _load_config()
	var val: Variant = config.get_value(SECTION_SETTINGS, KEY_MUTED, false)
	return val if val is bool else false


func save_muted(is_muted: bool) -> bool:
	var config: ConfigFile = _load_config()
	config.set_value(SECTION_SETTINGS, KEY_MUTED, is_muted)
	return config.save(_save_path) == OK


func _load_config() -> ConfigFile:
	var config: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(_save_path):
		var err: Error = config.load(_save_path)
		if err != OK:
			push_warning("SaveService: failed to load '%s' (err=%d)" % [_save_path, err])
	return config
