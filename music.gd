extends Node
# Still Here v69 (G): sparse music. The camper's own sounds come first;
# music only marks a few moments: the title, a morning after a bad night,
# Cal, and the end. A file in music/<cue>.ogg (or .wav/.mp3) is used when it
# exists. Without one, the title and dawn get a quiet synthesised motif and
# the other cues stay silent.

const RATE := 22050
const CUES := ["title","dawn","cal","ending","demo"]

var h
var player: AudioStreamPlayer
var volume := 0.6          # 0..1, set from the settings
var current := ""
var cache := {}

func setup(host) -> void:
	h = host
	h.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	player.volume_db = -80.0
	add_child(player)

func db() -> float:
	return linear_to_db(maxf(volume,0.001)) - 12.0

static func recorded(cue: String) -> AudioStream:
	for ext in ["ogg","wav","mp3"]:
		var path := "res://music/%s.%s" % [cue,ext]
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path)
			if st != null: return st
	return null

func stream_for(cue: String) -> AudioStream:
	if not cache.has(cue):
		var st: AudioStream = recorded(cue)
		if st == null and cue in ["title","dawn"]: st = motif(cue)
		cache[cue] = st
	return cache[cue]

func play(cue: String) -> void:
	if volume <= 0.01 or DisplayServer.get_name() == "headless": return
	var st: AudioStream = stream_for(cue)
	if st == null: return
	current = cue
	player.stream = st
	player.volume_db = -40.0
	player.play()
	var tw := create_tween()
	tw.tween_property(player,"volume_db",db(),2.5)

func stop(fade := 3.0) -> void:
	if not player.playing: return
	current = ""
	var tw := create_tween()
	tw.tween_property(player,"volume_db",-60.0,fade)
	tw.tween_callback(player.stop)

func set_volume(v: float) -> void:
	volume = v
	if player.playing: player.volume_db = db()

# A few soft plucked notes in A minor with a long tail. The title loops.
func motif(cue: String) -> AudioStreamWAV:
	var notes: Array = [57,60,64,62,60,55,57] if cue == "title" else [64,62,57]
	var step := 2.1 if cue == "title" else 1.7
	var length := step*notes.size() + 4.0
	var n := int(RATE*length)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in notes.size():
		var f := 440.0*pow(2.0,(float(notes[i])-69.0)/12.0)
		var start := int(i*step*RATE)
		for k in int(RATE*4.0):
			var j := start + k
			if j >= n: break
			var tt := float(k)/RATE
			var env := exp(-tt*1.1)*minf(1.0,tt*40.0)
			var v := sin(TAU*f*tt) + 0.35*sin(TAU*f*2.0*tt)*exp(-tt*2.5) + 0.12*sin(TAU*f*3.0*tt)*exp(-tt*4.0)
			buf[j] += v*env*0.40
	# A cheap room: two quiet echoes.
	for d in [int(0.37*RATE),int(0.83*RATE)]:
		for j in range(n-1,d-1,-1): buf[j] += buf[j-d]*0.28
	var data := PackedByteArray()
	data.resize(n*2)
	for j in n:
		data.encode_s16(j*2,int(clampf(buf[j],-1.0,1.0)*30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if cue == "title":
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav
