extends RefCounted

const PATH := "user://baloos_chase.cfg"

var best_time := -1.0
var writable := true


func load_record() -> Error:
	if not FileAccess.file_exists(PATH):
		return OK
	var config := ConfigFile.new()
	var error := config.load(PATH)
	if error != OK:
		writable = false
		push_error("Baloo's Chase: could not read best time (%s)." % error_string(error))
		return error
	var value: Variant = config.get_value("backyard", "best_time", null)
	if not (value is float or value is int) or not is_finite(float(value)) or float(value) <= 0.0:
		writable = false
		push_error("Baloo's Chase: invalid best-time save; it has not been overwritten.")
		return ERR_INVALID_DATA
	best_time = float(value)
	return OK


func record(seconds: float) -> Error:
	if not is_finite(seconds) or seconds <= 0.0:
		push_error("Baloo's Chase: refusing an invalid recovery time.")
		return ERR_INVALID_PARAMETER
	if not writable:
		return ERR_FILE_CANT_WRITE
	if best_time > 0.0 and seconds >= best_time:
		return OK
	var config := ConfigFile.new()
	config.set_value("backyard", "best_time", seconds)
	var error := config.save(PATH)
	if error != OK:
		push_error("Baloo's Chase: could not save best time (%s)." % error_string(error))
		return error
	best_time = seconds
	return OK
