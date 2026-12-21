extends Node
# v84: everyone mumbles when they speak. No words, just the tune of how they
# talk: Dewey drags every syllable, Lenny rattles, Billy squeaks through a
# beaver head. The text always says it all, so nothing is lost with the sound
# off. Each voice is five short vowels made once, then played in a row with a
# melody on top.
const Who := preload("res://characters.gd")
const RATE := 16000
# First and second formant of five vowels: a, e, o, i, u.
const VOWELS := [[730.0,1090.0],[530.0,1840.0],[570.0,840.0],[330.0,2200.0],[380.0,900.0]]
const LOUDNESS := -13.0
const LONGEST := 13

var out: AudioStreamPlayer
var bank := {}
var tune: Tween
var spoken := 0          # how many lines have been voiced (for the tests)

func setup(host) -> void:
	host.add_child(self)
	out = AudioStreamPlayer.new()
	out.volume_db = LOUDNESS
	add_child(out)

# Only what stands in quotes is said out loud; a line without quotes is all speech
# when it comes from say() or the door, and silent when it is the narrator.
static func quoted(text: String) -> String:
	var parts := text.split("\"")
	var said := ""
	for i in range(1,parts.size(),2): said += parts[i] + " "
	return said.strip_edges()

func narrated(id: String, text: String) -> void:
	var said := quoted(text)
	if said != "": speak(id,said)

func speak(id: String, text: String) -> void:
	if not Who.VOICES.has(id) or text.strip_edges() == "": return
	var v: Array = Who.VOICES[id]
	var vowels := voice(id)
	hush()
	spoken += 1
	var r := RandomNumberGenerator.new()
	r.seed = hash(id + text)
	var count := clampi(int(text.length()/5.0),2,LONGEST)
	var asks := text.strip_edges().ends_with("?")
	tune = create_tween()
	for i in count:
		var along := float(i)/maxf(1.0,count-1.0)
		# Falls a little through the sentence; a question ends high.
		var pitch: float = 1.06 - 0.12*along + r.randf_range(-1.0,1.0)*float(v[2])*0.5
		if asks and i >= count-2: pitch += 0.18
		var loud := LOUDNESS + r.randf_range(-3.0,0.0)
		var stream: AudioStreamWAV = vowels[r.randi() % vowels.size()]
		tune.tween_callback(func():
			out.stream = stream
			out.pitch_scale = clampf(pitch,0.5,2.0)
			out.volume_db = loud
			out.play())
		# A breath now and then, like between words.
		tune.tween_interval(float(v[1])*(1.7 if r.randf() < 0.22 else 1.0))

func hush() -> void:
	if tune != null and tune.is_valid(): tune.kill()
	if out != null: out.stop()

func voice(id: String) -> Array:
	if not bank.has(id):
		var made := []
		for f in VOWELS: made.append(vowel(Who.VOICES[id],f,id == "billy"))
		bank[id] = made
	return bank[id]

# A buzz at the pitch of the voice through two resonances: a very small mouth.
func vowel(v: Array, formant: Array, muffled: bool) -> AudioStreamWAV:
	var length: float = float(v[1])*1.05
	var n := int(RATE*length)
	var data := PackedByteArray()
	data.resize(n*2)
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(v) + str(formant))
	# Small people have short throats, so their resonances sit higher.
	var size := clampf(0.82 + float(v[0])/900.0,0.86,1.12)
	var a := [0.0,0.0]
	var b := [0.0,0.0]
	var c1: float = 2.0*0.965*cos(TAU*float(formant[0])*size/RATE)
	var c2: float = 2.0*0.95*cos(TAU*float(formant[1])*size/RATE)
	var phase := 0.0
	var low := 0.0
	var samples := PackedFloat32Array()
	samples.resize(n)
	var top := 0.0001
	for i in n:
		var k := float(i)/n
		var hz: float = float(v[0])*(1.0 + 0.10*(0.5-k)*float(v[4])*2.0)
		phase = fmod(phase + hz/RATE,1.0)
		var buzz: float = (1.0 - phase*2.0)*(1.0 - float(v[3])) + r.randf_range(-1.0,1.0)*float(v[3])
		var x: float = buzz + c1*a[0] - 0.965*0.965*a[1]
		a[1] = a[0]
		a[0] = x
		var y: float = buzz + c2*b[0] - 0.95*0.95*b[1]
		b[1] = b[0]
		b[0] = y
		var s := x*0.7 + y*0.35
		if muffled:
			low += (s-low)*0.22
			s = low
		# A soft start like m or b, and a tail that closes.
		s *= smoothstep(0.0,0.16,k)*(1.0-smoothstep(0.62,1.0,k))
		samples[i] = s
		top = maxf(top,absf(s))
	for i in n: data.encode_s16(i*2,int(clampf(samples[i]/top*0.8,-1.0,1.0)*32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
