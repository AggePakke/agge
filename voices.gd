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

# v0.90: the ones who have a recording speak with a human throat: short pieces
# of real reading, cut into syllables and put through a mumble (see
# tools/build_voices.py). There are no words in it, only a person who means
# something. Each has five moods. The rest still use the vowels below.
const DIR := "res://voices/"
const MOODS := ["calm","scared","angry","sad","happy"]
var tapes := {}          # id -> {"stream":..,"pause":..,"moods":..} or {}
var mouth: AudioStreamPlayer        # near you, flat
var there: AudioStreamPlayer3D      # from where they are
var said := []           # [id, mood, pieces] for the tests

var out: AudioStreamPlayer
var bank := {}
var tune: Tween
var spoken := 0          # how many lines have been voiced (for the tests)

func tape(id: String) -> Dictionary:
	if tapes.has(id): return tapes[id]
	tapes[id] = {}
	if not FileAccess.file_exists(DIR+id+".json"): return tapes[id]
	var data = JSON.parse_string(FileAccess.get_file_as_string(DIR+id+".json"))
	if not data is Dictionary: return tapes[id]
	data["streams"] = {}
	for m in data.moods:
		var path: String = DIR+id+"_"+str(m)+".ogg"
		if not ResourceLoader.exists(path): return tapes[id]
		data.streams[m] = load(path)
	tapes[id] = data
	return data

# A clause and how it ends, counted in syllables: a vowel or a run of them.
static func clauses(text: String) -> Array:
	var out_list := []
	var now := ""
	var i := 0
	while i < text.length():
		var c := text[i]
		now += c
		if c in [".","!","?",",",";",":"]:
			var kind := "say"
			var stop := 1.0
			if c == "?": kind = "ask"
			elif c == ",": stop = 0.45
			elif c == "." and text.substr(i,3) == "...":
				kind = "trail"
				stop = 1.6
				i += 2
			var n := syllables(now)
			if n > 0: out_list.append([kind,n,stop])
			now = ""
		i += 1
	if syllables(now) > 0: out_list.append(["say",syllables(now),1.0])
	return out_list

static func syllables(text: String) -> int:
	var n := 0
	var was := false
	for c in text.to_lower():
		var v: bool = c in ["a","e","i","o","u","y"]
		if v and not was: n += 1
		was = v
	return n

# How they are right now, from what the game already knows.
func mood_of(id: String, text: String) -> String:
	var s = h.survival
	var p: Dictionary = s.passenger if str(s.passenger.get("id","")) == id else s.visitor
	if p.get("bitten",false) and int(p.get("infection",0)) >= 1: return "sad"
	var trust := int(p.get("trust",50))
	if h.night and h.event_active and s.night_phase != "" and trust >= 0: return "scared"
	if text.contains("!"): return "happy" if trust >= 50 else "angry"
	if str(p.get("pose","")) == "sad": return "sad"
	if trust < 28: return "angry"
	if trust >= 72: return "happy"
	if int(s.mood) < 28: return "sad"
	return "calm"

func recorded(id: String, text: String, mood: String, where: String) -> bool:
	var t := tape(id)
	if t.is_empty(): return false
	if not t.moods.has(mood): mood = "calm"
	var feel: Dictionary = t.moods[mood]
	var line := clauses(text)
	if line.is_empty(): return false
	hush()
	spoken += 1
	var r := RandomNumberGenerator.new()
	r.seed = hash(id+text)
	var speaker: Node = mouth
	mouth.bus = "Master"
	mouth.volume_db = -4.0
	if where == "door":
		mouth.bus = "Glass"
		mouth.volume_db = -1.0
	elif where == "bench":
		speaker = there
		there.volume_db = 0.0
		there.position = Vector3(-1.2,1.35,-1.4)
	speaker.stream = t.streams[mood]
	tune = create_tween()
	var pieces := 0
	var length := 0.0
	var last := -1
	for part in line:
		var left: int = part[1]
		while left > 0 and length < LONGEST_TIME:
			var kind: String = part[0] if left <= 8 else "say"
			var best := []
			var gap := 99
			for i in feel.clips.size():
				var c: Array = feel.clips[i]
				if str(c[0]) != kind or i == last: continue
				var d := absi(int(c[1])-left)
				if d < gap:
					gap = d
					best = []
				if d == gap: best.append(i)
			if best.is_empty(): break
			last = best[r.randi()%best.size()]
			var clip: Array = feel.clips[last]
			var pitch := r.randf_range(0.975,1.03)
			var start: float = clip[2]
			var long: float = float(clip[3])/pitch
			tune.tween_callback(func():
				speaker.pitch_scale = pitch
				speaker.play(start))
			tune.tween_interval(long+0.03)
			tune.tween_callback(speaker.stop)
			left -= int(clip[1])
			length += long
			pieces += 1
			if left > 0: tune.tween_interval(0.05)
		var rest: float = 0.30*float(part[2])*float(t.get("pause",1.0))*float(feel.get("pause",1.0))
		tune.tween_interval(rest)
		length += rest
	said.append([id,mood,pieces,length])
	if said.size() > 40: said.pop_front()
	return pieces > 0
const LONGEST_TIME := 7.0
var h

# Test menu: the three of them, the same line five ways.
func audition() -> void:
	const LINE := "I heard it again last night. Did you? It was... right outside, by the door."
	for id in ["dewey","mortimer","pearl"]:
		for mood in MOODS:
			h.message.text = "%s, %s" % [id.capitalize(),mood]
			speak(id,LINE,mood)
			await get_tree().create_timer(minf(8.5,float(said[-1][3])+0.9) if not said.is_empty() else 4.0).timeout
	h.message.text = ""

func setup(host) -> void:
	host.add_child(self)
	out = AudioStreamPlayer.new()
	out.volume_db = LOUDNESS
	add_child(out)
	h = host
	mouth = AudioStreamPlayer.new()
	add_child(mouth)
	there = AudioStreamPlayer3D.new()
	there.unit_size = 6.0
	there.panning_strength = 1.2
	host.world.add_child(there)

# Only what stands in quotes is said out loud; a line without quotes is all speech
# when it comes from say() or the door, and silent when it is the narrator.
static func quoted(text: String) -> String:
	var parts := text.split("\"")
	var spoken_part := ""
	for i in range(1,parts.size(),2): spoken_part += parts[i] + " "
	return spoken_part.strip_edges()

func narrated(id: String, text: String) -> void:
	var line := quoted(text)
	if line != "": speak(id,line,"","bench")

# mood "" = however they are right now. where: "" near, "door", "bench".
func speak(id: String, text: String, mood := "", where := "") -> void:
	if not Who.VOICES.has(id) or text.strip_edges() == "": return
	if recorded(id,text,mood if mood != "" else mood_of(id,text),where): return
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
	if mouth != null: mouth.stop()
	if there != null and there.is_inside_tree(): there.stop()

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
