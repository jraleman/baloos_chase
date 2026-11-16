extends RefCounted

static var _cache: Dictionary = {}


static func cue(name: String) -> AudioStreamWAV:
	if _cache.has(name):
		return _cache[name]
	var duration := 0.42 if name == "retrieve" else 0.16
	var frequency: float = (
		{
			"throw": 520.0,
			"pickup": 660.0,
			"chase": 780.0,
			"jump": 430.0,
			"stumble": 135.0,
			"sniff": 310.0,
			"retrieve": 660.0,
			"lost": 180.0,
		}
		. get(name, 400.0)
	)
	var samples := int(duration * 22050)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for index in samples:
		var time := float(index) / 22050.0
		var progress := time / duration
		var pitch := frequency
		if name == "retrieve":
			pitch *= [1.0, 1.25, 1.5][mini(2, int(progress * 3))]
		else:
			pitch *= lerpf(1.25, 0.85, progress)
		phase += TAU * pitch / 22050.0
		var envelope := minf(time * 120.0, 1.0) * pow(1.0 - progress, 1.7)
		var sample := (sin(phase) + sin(phase * 2.0) * 0.16) * envelope * 0.22
		data.encode_s16(index * 2, int(sample * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.data = data
	_cache[name] = stream
	return stream
