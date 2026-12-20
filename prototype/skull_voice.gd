extends AudioStreamPlayer

# Two damped resonances per vowel, with deliberately dark, rounded timbres.
const RATE := 16000
const VOWELS := ["aą","o","uó","eę","iy"]
const FORMANTS := [Vector2(625,1080),Vector2(405,790),Vector2(300,660),Vector2(490,1460),Vector2(360,1690)]
var _clips: Array[AudioStreamWAV] = []
var _rng := RandomNumberGenerator.new()
var _next_letter := 0

func _ready():
	# Precompute once so revealing letters never synthesizes audio on a frame.
	for formant in FORMANTS:
		_clips.append(_murmur(formant,84.0,0.205))
		_clips.append(_murmur(formant,98.0,0.155))

func say_syllable(text: String, index: int):
	if index < 0 or index >= text.length(): return
	if index == 0: _next_letter = 0
	var letter := text[index].to_lower()
	if letter in ",.!?…;:\n":
		_next_letter = maxi(_next_letter,index + 4)
		return
	if index < _next_letter or playing: return
	for i in VOWELS.size():
		if letter not in VOWELS[i]: continue
		stream = _clips[2*i + _rng.randi_range(0,1)]
		pitch_scale = _rng.randf_range(0.91,1.05)
		_next_letter = index + _rng.randi_range(6,10)
		play()
		return

func _murmur(formant: Vector2, pitch: float, duration: float) -> AudioStreamWAV:
	var size := int(RATE * duration)
	var pcm := PackedByteArray()
	pcm.resize(2 * size)
	var phase := 0.0
	var jitter := 1.0
	var roughness := 1.0
	var breath := 0.0
	for i in size:
		var t := float(i) / size
		var envelope := smoothstep(0.0,0.12,t) * (1.0 - smoothstep(0.53,1.0,t))
		var frequency := pitch * (1.0 + 0.09*sin(5.0*t) - 0.08*t) * jitter
		phase += frequency / RATE
		if phase >= 1.0:
			phase -= 1.0
			jitter = _rng.randf_range(0.965,1.035)
			roughness = _rng.randf_range(0.48,0.76) if roughness > 0.8 else 1.0
		# Each uneven glottal pulse excites both resonances. Fade the pulse
		# before the next cycle to keep the growl free of clicks.
		var age := phase / frequency
		var shape := smoothstep(0.0,0.0007,age) * (1.0 - smoothstep(0.7,1.0,phase))
		var tone := sin(TAU*formant.x*age) * exp(-270.0*age)
		tone += 0.46 * sin(TAU*formant.y*age) * exp(-440.0*age)
		breath = lerpf(breath,_rng.randf_range(-1.0,1.0),0.29)
		var sample := 0.37*sin(TAU*phase) + shape*roughness*tone + 0.16*breath
		pcm.encode_s16(i*2,roundi(4400.0 * envelope * sample))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip
