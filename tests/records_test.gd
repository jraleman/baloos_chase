extends SceneTree

const Records = preload("res://games/baloos_chase/chase/records.gd")
const Medals = preload("res://games/baloos_chase/chase/medals.gd")
const Course = preload("res://games/baloos_chase/chase/course.gd")
const PATH := "user://baloo_records_test.cfg"

var failures := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_legacy_and_course_records()
	_test_medal_records()
	_test_invalid_saves()
	_test_invalid_medals()
	_test_failed_write()
	if FileAccess.file_exists(PATH):
		_expect(DirAccess.remove_absolute(PATH) == OK, "The test save must be cleaned up.")
	if failures.is_empty():
		print(
			"Baloo record tests passed: legacy saves, independent medals/times and protected failures."
		)
	else:
		for failure in failures:
			printerr(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _test_legacy_and_course_records() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("backyard", "best_time", 12.5)
	legacy.set_value("future", "note", "keep this")
	_expect(legacy.save(PATH) == OK, "The legacy fixture must be writable.")
	var records := Records.new(PATH)
	_expect(
		(
			records.load_record() == OK
			and records.best_time("backyard") == 12.5
			and records.best_time("park") < 0.0
			and records.best_time("woodland") < 0.0
			and records.best_medal("backyard") == Medals.BRONZE
			and records.best_medal("park") == Medals.NONE
			and records.best_medal("woodland") == Medals.NONE
		),
		"An old backyard-only save must load without inventing later course recoveries."
	)
	_expect(records.record(14.2, "park") == OK, "The first park recovery must save.")
	_expect(records.record(13.0, "backyard") == OK, "A slower backyard recovery must be harmless.")
	_expect(records.record(11.0, "backyard") == OK, "A faster backyard recovery must save.")
	var reloaded := Records.new(PATH)
	_expect(
		(
			reloaded.load_record() == OK
			and reloaded.best_time("backyard") == 11.0
			and reloaded.best_time("park") == 14.2
			and reloaded.best_time("woodland") < 0.0
		),
		"A two-course save must preserve both records without claiming a woodland completion."
	)
	_expect(records.record(16.8, "woodland") == OK, "The first woodland recovery must save.")
	_expect(records.record(15.0, "woodland") == OK, "A faster woodland recovery must replace it.")
	_expect(records.record(18.0, "woodland") == OK, "A slower woodland recovery must be harmless.")
	_expect(
		(
			reloaded.load_record() == OK
			and reloaded.best_time("backyard") == 11.0
			and reloaded.best_time("park") == 14.2
			and reloaded.best_time("woodland") == 15.0
			and reloaded.best_medal("woodland") == Medals.BRONZE
		),
		"Adding and improving a woodland record must keep both older course times intact."
	)
	var config := ConfigFile.new()
	_expect(config.load(PATH) == OK, "The updated save must remain a valid ConfigFile.")
	_expect(
		config.get_value("future", "note", "") == "keep this",
		"Updating course records must preserve unrelated save sections."
	)
	var before := FileAccess.get_file_as_bytes(PATH)
	for seconds in [0.0, -1.0, NAN, INF]:
		Engine.print_error_messages = false
		var error := records.record(seconds, "woodland")
		Engine.print_error_messages = true
		_expect(error == ERR_INVALID_PARAMETER, "Invalid times must be rejected explicitly.")
	Engine.print_error_messages = false
	var unknown := records.record(10.0, "unknown")
	Engine.print_error_messages = true
	_expect(unknown == ERR_INVALID_PARAMETER, "Unknown courses must not create save sections.")
	Engine.print_error_messages = false
	var invalid_stumbles := records.record(10.0, "backyard", -2)
	Engine.print_error_messages = true
	_expect(invalid_stumbles == ERR_INVALID_PARAMETER, "Invalid stumble counts must be rejected.")
	_expect(FileAccess.get_file_as_bytes(PATH) == before, "Invalid results must not alter saves.")


func _test_medal_records() -> void:
	var fixture := ConfigFile.new()
	fixture.set_value("backyard", "best_time", 4.0)
	fixture.set_value("backyard", "note", "keep this too")
	fixture.set_value("park", "best_time", 20.0)
	fixture.set_value("park", "best_medal", Medals.GOLD)
	_expect(fixture.save(PATH) == OK, "The medal migration fixture must save.")
	var records := Records.new(PATH)
	_expect(
		records.load_record() == OK and records.best_medal() == Medals.BRONZE,
		"A fast legacy time must not be mistaken for a clean Silver or Gold recovery."
	)
	_expect(
		records.best_medal("park") == Medals.GOLD,
		"An earned Gold must survive loading even if its time exceeds today's target."
	)
	_expect(records.record(10.0, "backyard", 0) == OK, "A slower clean run must save a new Silver.")
	var loaded := Records.new(PATH)
	_expect(
		(
			loaded.load_record() == OK
			and loaded.best_time() == 4.0
			and loaded.best_medal() == Medals.SILVER
		),
		"A medal-only improvement must persist without replacing the faster legacy time."
	)
	_expect(
		records.record(Course.new().gold_target, "backyard", 0) == OK,
		"A new Gold must save independently of the fastest recovery."
	)
	_expect(
		records.record(3.0, "backyard", 2) == OK, "A faster stumble run must still save its time."
	)
	_expect(
		records.record(19.0, "park", 1) == OK, "Another course's time must improve independently."
	)
	_expect(
		(
			loaded.load_record() == OK
			and loaded.best_time() == 3.0
			and loaded.best_medal() == Medals.GOLD
			and loaded.best_time("park") == 19.0
			and loaded.best_medal("park") == Medals.GOLD
			and loaded.best_medal("woodland") == Medals.NONE
		),
		"Faster or worse-medal runs must never downgrade an earned medal or affect another course."
	)
	var config := ConfigFile.new()
	_expect(config.load(PATH) == OK, "Medal records must remain a valid ConfigFile.")
	_expect(
		config.get_value("backyard", "note", "") == "keep this too",
		"Medal upgrades must preserve unrelated keys inside the same course."
	)
	var before := FileAccess.get_file_as_bytes(PATH)
	records._path = "user://missing_baloo_%d/records.cfg" % Time.get_ticks_usec()
	_expect(
		records.record(3.0, "backyard", 0) == OK and records.record(9.0, "backyard", 1) == OK,
		"Tied or slower results with no medal improvement must not attempt another write."
	)
	_expect(
		FileAccess.get_file_as_bytes(PATH) == before, "No-op results must leave saved bytes alone."
	)
	_expect(records.load_record() == OK, "Loading a missing file must reset the store.")
	_expect(
		records.best_time() < 0.0 and records.best_medal() == Medals.NONE and records.writable,
		"A fresh start must clear both time and medal caches."
	)


func _test_invalid_saves() -> void:
	for course_id in ["park", "woodland"]:
		for invalid: Variant in ["not a time", -4.0, INF]:
			var config := ConfigFile.new()
			config.set_value("backyard", "best_time", 12.5)
			config.set_value("park", "best_time", 14.2)
			config.set_value(course_id, "best_time", invalid)
			_expect(config.save(PATH) == OK, "The malformed-record fixture must save.")
			var before := FileAccess.get_file_as_bytes(PATH)
			var records := Records.new(PATH)
			Engine.print_error_messages = false
			var loaded := records.load_record()
			var written := records.record(9.0, "backyard")
			Engine.print_error_messages = true
			_expect(
				loaded == ERR_INVALID_DATA and written == ERR_FILE_CANT_WRITE,
				"An invalid course record must protect the whole existing save from overwrites."
			)
			_expect(
				FileAccess.get_file_as_bytes(PATH) == before, "Invalid save bytes must be kept."
			)


func _test_invalid_medals() -> void:
	for course_id in Course.IDS:
		for invalid: Variant in [-1, 0, 4, 1.0, "Gold", true, [Medals.GOLD]]:
			var config := ConfigFile.new()
			config.set_value("backyard", "best_time", 12.5)
			config.set_value(course_id, "best_time", 14.2)
			config.set_value(course_id, "best_medal", invalid)
			_expect(config.save(PATH) == OK, "The malformed-medal fixture must save.")
			var before := FileAccess.get_file_as_bytes(PATH)
			var records := Records.new(PATH)
			Engine.print_error_messages = false
			var loaded := records.load_record()
			var written := records.record(4.0, "backyard", 0)
			Engine.print_error_messages = true
			_expect(
				loaded == ERR_INVALID_DATA and written == ERR_FILE_CANT_WRITE,
				"An invalid medal must protect the entire existing save from overwrites."
			)
			_expect(
				FileAccess.get_file_as_bytes(PATH) == before,
				"Invalid medal metadata must remain untouched."
			)


func _test_failed_write() -> void:
	var missing_path := "user://missing_baloo_%d/records.cfg" % Time.get_ticks_usec()
	var records := Records.new(missing_path)
	_expect(records.load_record() == OK, "A missing record file is a fresh start.")
	Engine.print_error_messages = false
	var error := records.record(10.0, "woodland", 0)
	Engine.print_error_messages = true
	_expect(
		(
			error != OK
			and records.best_time("woodland") < 0.0
			and records.best_medal("woodland") == Medals.NONE
			and not records._config.has_section("woodland")
		),
		"A failed first write must not leave a time, medal or empty course section behind."
	)
	for previous in [2.0, 9.0]:
		var fixture := ConfigFile.new()
		fixture.set_value("backyard", "best_time", previous)
		fixture.set_value("backyard", "note", "retain me")
		_expect(fixture.save(PATH) == OK, "The rollback fixture must save.")
		var existing := Records.new(PATH)
		_expect(existing.load_record() == OK, "The rollback fixture must load.")
		var before: String = existing._config.encode_to_text()
		existing._path = missing_path
		Engine.print_error_messages = false
		var failed := existing.record(Course.new().gold_target, "backyard", 0)
		Engine.print_error_messages = true
		_expect(
			(
				failed != OK
				and existing.best_time() == previous
				and existing.best_medal() == Medals.BRONZE
				and existing._config.encode_to_text() == before
			),
			"Failed medal-only and combined improvements must restore every previous field."
		)
		existing._path = PATH
		_expect(
			existing.record(Course.new().gold_target, "backyard", 0) == OK,
			"A failed write must not prevent a later successful retry."
		)
		var reloaded := Records.new(PATH)
		_expect(
			reloaded.load_record() == OK and reloaded.best_medal() == Medals.GOLD,
			"A retry must really persist the medal, not just report success from stale memory."
		)
