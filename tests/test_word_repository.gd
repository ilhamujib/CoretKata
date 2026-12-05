class_name TestWordRepository
extends RefCounted
## Unit tests for WordRepository JSON parsing, grade filtering, and anti-repeat randomness.


func test_load_words_sd_json_count_and_balance() -> Array[String]:
	var failures: Array[String] = []
	var repo: WordRepository = WordRepository.new()
	var loaded: bool = repo.load_from_file()
	if not loaded:
		failures.append("Failed to load default words_sd.json")
		return failures

	var entries: Array[WordEntry] = repo.get_all_entries()
	if entries.size() != 120:
		failures.append("Expected 120 entries, got %d" % entries.size())

	var std_count: int = 0
	var nonstd_count: int = 0
	for entry: WordEntry in entries:
		if entry.raw_word.is_empty() or entry.standard_word.is_empty():
			failures.append("Empty word field in entry id=%s" % entry.id)
		if entry.is_standard:
			std_count += 1
		else:
			nonstd_count += 1
	if std_count != 60 or nonstd_count != 60:
		failures.append("Expected 60/60 balance, got std=%d nonstd=%d" % [std_count, nonstd_count])
	return failures


func test_filter_by_grade_levels() -> Array[String]:
	var failures: Array[String] = []
	var repo: WordRepository = WordRepository.new()
	repo.setup()

	var all_entries: Array[WordEntry] = repo.get_entries_by_grade(WordRepository.GRADE_ALL)
	if all_entries.size() != 120:
		failures.append("GRADE_ALL should return 120 entries, got %d" % all_entries.size())

	for grade: int in [3, 4, 5]:
		var filtered: Array[WordEntry] = repo.get_entries_by_grade(grade)
		if filtered.size() != 40:
			failures.append("Grade %d expected 40 entries, got %d" % [grade, filtered.size()])
		for entry: WordEntry in filtered:
			if entry.grade_level != grade:
				failures.append("Grade %d filter leaked entry with grade %d" % [grade, entry.grade_level])
	return failures


func test_random_entry_no_consecutive_duplicate() -> Array[String]:
	var failures: Array[String] = []
	var repo: WordRepository = WordRepository.new()
	repo.setup()
	repo.set_rng_seed(424242)

	for grade: int in [0, 3, 4, 5]:
		repo.reset_history()
		var prev_word: String = ""
		for step: int in range(200):
			var entry: WordEntry = repo.get_random_entry(grade)
			if entry == null:
				failures.append("Grade %d returned null at step %d" % [grade, step])
				break
			if entry.raw_word == prev_word:
				failures.append("Grade %d repeated word '%s' consecutively at step %d" % [grade, entry.raw_word, step])
				break
			prev_word = entry.raw_word
	return failures


func test_invalid_json_fails_gracefully() -> Array[String]:
	var failures: Array[String] = []
	var repo: WordRepository = WordRepository.new()
	var ok: bool = repo.load_from_json_string("{not valid json")
	if ok:
		failures.append("Expected invalid JSON to return false")
	if not repo.get_all_entries().is_empty():
		failures.append("Expected empty repository after invalid JSON")
	return failures
