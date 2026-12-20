extends AudioStreamPlayer

# A single breath at the start of a reply, independent of text speed or length.
const WHISPERS := [
	preload("res://art/skull/whisper_1.ogg"),
	preload("res://art/skull/whisper_2.ogg"),
	preload("res://art/skull/whisper_3.ogg"),
	preload("res://art/skull/whisper_4.ogg")
]
var _last := -1
var _rng := RandomNumberGenerator.new()

static func preview() -> AudioStream:
	return WHISPERS[0]

func set_volume(percent: float):
	volume_linear = clampf(percent / 100.0,0.0,1.0)
	if percent <= 0.0: stop()

func whisper():
	if volume_linear <= 0.0: return
	if _last < 0:
		_last = _rng.randi_range(0,WHISPERS.size()-1)
	else:
		_last = (_last + _rng.randi_range(1,WHISPERS.size()-1)) % WHISPERS.size()
	stream = WHISPERS[_last]
	play()
