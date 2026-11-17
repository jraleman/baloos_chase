extends RefCounted

const Course = preload("res://games/baloos_chase/chase/course.gd")
const Medals = preload("res://games/baloos_chase/chase/medals.gd")
const PATH := "user://baloos_chase.cfg"

var writable := true
var _path: String
var _best_times: Dictionary[String, float] = {}
var _best_medals: Dictionary[String, int] = {}
var _config := ConfigFile.new()


func _init(save_path := PATH) -> void:
	_path = save_path


func best_time(course_id := "backyard") -> float:
	assert(course_id in Course.IDS, "Unknown Baloo course: %s" % course_id)
	return _best_times.get(course_id, -1.0)


func best_medal(course_id := "backyard") -> int:
	assert(course_id in Course.IDS, "Unknown Baloo course: %s" % course_id)
	return _best_medals.get(course_id, Medals.NONE)


func load_record() -> Error:
	if not FileAccess.file_exists(_path):
		_best_times.clear()
		_best_medals.clear()
		_config = ConfigFile.new()
		writable = true
		return OK
	var config := ConfigFile.new()
	var error := config.load(_path)
	if error != OK:
		writable = false
		push_error("Baloo's Chase: could not read course records (%s)." % error_string(error))
		return error
	var times: Dictionary[String, float] = {}
	var medals: Dictionary[String, int] = {}
	for course_id in Course.IDS:
		if not config.has_section(course_id):
			continue
		var value: Variant = config.get_value(course_id, "best_time", null)
		if (
			not (value is float or value is int)
			or not is_finite(float(value))
			or float(value) <= 0.0
		):
			writable = false
			push_error("Baloo's Chase: invalid %s best time; the save has been kept." % course_id)
			return ERR_INVALID_DATA
		times[course_id] = float(value)
		# A legacy recovery proves Bronze, but its time does not prove a clean run.
		var medal: Variant = config.get_value(course_id, "best_medal", Medals.BRONZE)
		if not medal is int or medal < Medals.BRONZE or medal > Medals.GOLD:
			writable = false
			push_error("Baloo's Chase: invalid %s medal; the save has been kept." % course_id)
			return ERR_INVALID_DATA
		medals[course_id] = medal
	if times.is_empty():
		writable = false
		push_error("Baloo's Chase: the existing save has no course records; it has been kept.")
		return ERR_INVALID_DATA
	_best_times = times
	_best_medals = medals
	_config = config
	writable = true
	return OK


func record(seconds: float, course_id := "backyard", stumbles := -1) -> Error:
	if course_id not in Course.IDS or not is_finite(seconds) or seconds <= 0.0 or stumbles < -1:
		push_error("Baloo's Chase: refusing an invalid recovery result.")
		return ERR_INVALID_PARAMETER
	if not writable:
		push_error("Baloo's Chase: the unreadable save has not been overwritten.")
		return ERR_FILE_CANT_WRITE
	var previous := best_time(course_id)
	var previous_medal := best_medal(course_id)
	var next_time := minf(previous, seconds) if previous > 0.0 else seconds
	var next_medal := maxi(
		previous_medal, Medals.for_recovery(seconds, stumbles, Course.new(course_id).gold_target)
	)
	if next_time == previous and next_medal == previous_medal:
		return OK
	var had_section := _config.has_section(course_id)
	var previous_values := {}
	for key in ["best_time", "best_medal"]:
		if _config.has_section_key(course_id, key):
			previous_values[key] = _config.get_value(course_id, key)
	_config.set_value(course_id, "best_time", next_time)
	_config.set_value(course_id, "best_medal", next_medal)
	var error := _config.save(_path)
	if error != OK:
		if not had_section:
			_config.erase_section(course_id)
		else:
			for key in ["best_time", "best_medal"]:
				if previous_values.has(key):
					_config.set_value(course_id, key, previous_values[key])
				else:
					_config.erase_section_key(course_id, key)
		push_error("Baloo's Chase: could not save course records (%s)." % error_string(error))
		return error
	_best_times[course_id] = next_time
	_best_medals[course_id] = next_medal
	return OK
