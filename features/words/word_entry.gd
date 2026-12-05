class_name WordEntry
extends RefCounted
## Pure data model representing a single Indonesian KBBI word entry.

var id: String = ""
var raw_word: String = ""
var standard_word: String = ""
var is_standard: bool = false
var grade_level: int = 3


func _init(
	p_raw_word: String = "",
	p_standard_word: String = "",
	p_is_standard: bool = false,
	p_grade_level: int = 3,
	p_id: String = ""
) -> void:
	id = p_id
	raw_word = p_raw_word
	standard_word = p_standard_word
	is_standard = p_is_standard
	grade_level = p_grade_level


static func from_dict(data: Dictionary) -> WordEntry:
	var id_val: Variant = data.get("id", "")
	var raw_val: Variant = data.get("raw_word", "")
	var std_val: Variant = data.get("standard_word", "")
	var is_std_val: Variant = data.get("is_standard", false)
	var grade_val: Variant = data.get("grade_level", 3)

	var parsed_id: String = id_val if id_val is String else str(id_val)
	var parsed_raw: String = raw_val if raw_val is String else str(raw_val)
	var parsed_std: String = std_val if std_val is String else str(std_val)
	var parsed_is_std: bool = is_std_val if is_std_val is bool else false
	var parsed_grade: int = 3
	if grade_val is int:
		parsed_grade = grade_val
	elif grade_val is float:
		var grade_f: float = grade_val
		parsed_grade = int(grade_f)

	return WordEntry.new(parsed_raw, parsed_std, parsed_is_std, parsed_grade, parsed_id)
