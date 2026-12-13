extends Node
# Still Here v43: the sound of the camper and a few hard scares.
# Everything is synthesised here (no audio files), like the zombie groan.
#   - wind against the walls, always; birds by day, crickets by night
#   - the camper creaks now and then
#   - a heartbeat when health is low
#   - a low drone that swells when a hostile night begins
#   - sting(): the hit under a jumpscare
# Jumpscares are rare and have a cooldown (see main.gd / visuals_v4.gd):
# a face at the rear window, a face slamming the peephole, a face at the
# windshield as you fall asleep.

const RATE := 22050

var h
var wind: AudioStreamPlayer
var life: AudioStreamPlayer     # birds or crickets
var heart: AudioStreamPlayer
var one: AudioStreamPlayer      # creaks
var hit: AudioStreamPlayer      # stings and drones
var cache := {}
var next_creak := 12.0
var night_state := -1
var last_scare_day := -10
var rng := RandomNumberGenerator.new()

func setup(host) -> void:
	h = host
	rng.randomize()
	h.add_child(self)
	wind = player(-19.0)
	life = player(-24.0)
	heart = player(-80.0)
	one = player(-14.0)
	hit = player(-3.0)
	wind.stream = get_sound("wind")
	heart.stream = get_sound("heart")
	wind.play()
	heart.play()

func player(db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = db
	add_child(p)
	return p

# ---------- Per frame ----------

func _process(delta: float) -> void:
	# The house has its own sounds; the camper waits.
	var away: bool = h.intro_active
	wind.volume_db = -80.0 if away else (-17.0 if h.night else -21.0)
	var want := 1 if h.night else 0
	if want != night_state and not away:
		night_state = want
		life.stream = get_sound("crickets" if h.night else "birds")
		life.volume_db = -26.0 if h.night else -30.0
		life.play()
	if away: life.volume_db = -80.0
	# Heartbeat: in below 35 health, loud below 15.
	var hp: float = h.health
	var target := -80.0
	if not away and hp < 35 and hp > 0: target = lerpf(-22.0,-6.0,clampf((35.0-hp)/25.0,0.0,1.0))
	heart.volume_db = move_toward(heart.volume_db,target,delta*30.0)
	next_creak -= delta
	if next_creak <= 0.0:
		next_creak = rng.randf_range(14.0,40.0) if not h.night else rng.randf_range(8.0,24.0)
		if not away:
			one.stream = get_sound("creak")
			one.pitch_scale = rng.randf_range(0.8,1.15)
			one.play()

func drone() -> void:
	hit.stream = get_sound("drone")
	hit.pitch_scale = 1.0
	hit.volume_db = -6.0
	hit.play()

func sting(volume := -1.0) -> void:
	hit.stream = get_sound("sting")
	hit.pitch_scale = rng.randf_range(0.95,1.05)
	hit.volume_db = volume
	hit.play()

# A scare may happen tonight: rare, never two in three days, not on day 1-2.
func scare_ready(chance: float) -> bool:
	if h.day < 3 or h.day - last_scare_day < 3: return false
	if rng.randf() >= chance: return false
	last_scare_day = h.day
	return true

# ---------- Synthesis ----------

func get_sound(kind: String) -> AudioStreamWAV:
	if not cache.has(kind): cache[kind] = make(kind)
	return cache[kind]

func make(kind: String) -> AudioStreamWAV:
	var length: float = {"wind":8.0,"crickets":6.0,"birds":9.0,"creak":0.9,"heart":0.95,"drone":4.5,"sting":1.6}[kind]
	var n := int(RATE*length)
	var data := PackedByteArray()
	data.resize(n*2)
	var r := RandomNumberGenerator.new()
	r.seed = kind.hash()
	var lp := 0.0
	var lp2 := 0.0
	var ph := [0.0,0.0,0.0,0.0]
	var chirps := []
	if kind == "birds":
		for i in 5: chirps.append([r.randf_range(0.3,length-0.6),r.randf_range(2600.0,4200.0),r.randi_range(2,4)])
	for i in n:
		var t := float(i)/RATE
		var v := 0.0
		match kind:
			"wind":
				# Brown noise, slowly swelling; seamless because both ends are quiet-equal.
				lp += (r.randf_range(-1,1)-lp)*0.02
				lp2 += (lp-lp2)*0.05
				var gust := 0.55+0.45*sin(t*TAU/length*2.0)*sin(t*TAU/length*3.0+1.0)
				v = lp2*6.0*gust
			"crickets":
				var cyc := fmod(t,0.55)
				var on := 1.0 if cyc < 0.2 and fmod(cyc,0.065) < 0.035 else 0.0
				var far := 0.6+0.4*sin(t*TAU/length)
				v = sin(t*TAU*4600.0)*on*0.22*far + sin(t*TAU*4180.0)*(1.0 if fmod(t+0.27,0.61) < 0.03 else 0.0)*0.12
			"birds":
				for c in chirps:
					var d: float = t - c[0]
					if d >= 0.0 and d < 0.09*c[2]:
						var k := fmod(d,0.09)
						if k < 0.06:
							var f: float = c[1] + 900.0*(k/0.06)
							v += sin(TAU*f*d)*0.18*sin(PI*k/0.06)
			"creak":
				var f := 150.0 - 60.0*t + 18.0*sin(t*40.0)
				ph[0] = fmod(ph[0]+f/RATE,1.0)
				var saw: float = ph[0]*2.0-1.0
				var grain := 1.0 if fmod(t*f*0.5,1.0) < 0.3 else 0.4
				lp += (saw*grain-lp)*0.18
				v = lp*0.55*sin(PI*clampf(t/0.9,0.0,1.0))
			"heart":
				var b1 := exp(-pow((t-0.08)/0.035,2.0))
				var b2 := exp(-pow((t-0.32)/0.04,2.0))*0.75
				v = sin(TAU*48.0*t)*(b1+b2)*1.2
			"drone":
				for j in 3:
					var f: float = [55.0,58.3,82.4][j]
					ph[j] = fmod(ph[j]+f/RATE,1.0)
					v += sin(ph[j]*TAU)*0.28
				lp += (r.randf_range(-1,1)-lp)*0.03
				v += lp*1.5
				v *= minf(1.0,t/2.5)*minf(1.0,(length-t)*1.2)
			"sting":
				# A crash of noise and a dissonant cluster that rings out.
				var crash := r.randf_range(-1,1)*exp(-t*9.0)*0.9
				var cl := 0.0
				for j in 4:
					var f: float = [622.0,659.0,932.0,1245.0][j]
					ph[j] = fmod(ph[j]+f/RATE,1.0)
					cl += (ph[j]*2.0-1.0)*0.16
				lp += (cl-lp)*0.35
				var thud := sin(TAU*45.0*t)*exp(-t*7.0)*0.8
				v = crash + lp*exp(-t*2.2) + thud
		data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*28000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if kind in ["wind","crickets","birds","heart"]:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav
