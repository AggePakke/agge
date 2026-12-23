extends Node
# Still Here v43: the sound of the camper and a few hard scares.
# v89: nearly everything is now a real recording in sounds/ (all CC0, see
# sounds/CREDITS.md), in several takes. What has no file is synthesised here.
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
var bang: AudioStreamPlayer     # v54: the slam on the glass, on top of the sting
var breath: AudioStreamPlayer   # v54: breathing on the other side
var rain_loop: AudioStreamPlayer  # v69: rain on the roof
var motor: AudioStreamPlayer      # v69: the engine while driving
var fx: Array = []              # v65: night sounds that can overlap
var hush := 0.0                 # v54: seconds of near-silence before a scare
var cache := {}
var next_creak := 12.0
var night_state := -1
var pulse := 0.0          # v0.90: your own heart, after something, never before it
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
	bang = player(0.0)
	breath = player(-12.0)
	for i in 5: fx.append(player(-6.0))
	build_buses()
	for i in 10: spots.append(spot())
	hum = spot()
	hum.stream = get_sound("hum")
	hum.position = FRIDGE
	hum.volume_db = -80.0
	sleeper = spot()
	sleeper.position = BENCH
	rain_loop = player(-80.0)
	motor = player(-80.0)
	rain_loop.stream = get_sound("rain")
	motor.stream = get_sound("motor")
	wind.stream = get_sound("wind")
	heart.stream = get_sound("heart")
	wind.play()
	heart.play()
	hum.play()

# ---------- v0.90: where a sound is ----------
# Everything used to come from straight ahead, equally near. Now a sound has a
# place in the camper: you can point at it with your eyes shut. What is outside
# comes through a wall; what is under the floor has no edges at all.

const SPOTS := {"door":Vector3(2.05,1.35,1.10),"peephole":Vector3(2.05,1.72,1.10),"curtain":Vector3(-2.05,1.55,1.3),"curtain_back":Vector3(-2.05,1.5,-2.4),
	"rear":Vector3(0.0,1.85,-4.7),"roof":Vector3(0.1,2.9,0.6),"roof_back":Vector3(0.0,2.9,-3.4),"floor":Vector3(-0.2,-0.4,0.6),
	"front":Vector3(0.1,1.8,6.0),"woods":Vector3(-9.0,1.5,-11.0),"woods_right":Vector3(13.0,1.5,-5.0),"bench":Vector3(-1.2,1.2,-1.6)}
const FRIDGE := Vector3(-1.5,0.5,0.0)
const BENCH := Vector3(-1.2,1.1,-1.6)
# Which wall it comes through, if any.
const THROUGH := {"door":"Wall","peephole":"Wall","curtain":"Wall","curtain_back":"Wall","rear":"Glass","roof":"Wall","roof_back":"Wall","floor":"Under","front":"Glass","woods":"Far","woods_right":"Far","bench":"Master"}
# A sound that says where it is by what it is, unless somebody knows better.
const AT := {"knock":"door","rap":"door","handle":"door","glass":"rear","pat":"rear","scrape":"curtain","steps":"curtain","step":"curtain",
	"m_scratch":"curtain","howl":"woods","m_howl":"woods","m_wail":"woods","m_cry":"woods_right","branch":"woods_right","shot":"woods"}
var spots: Array = []
var hum: AudioStreamPlayer3D
var sleeper: AudioStreamPlayer3D
var sleep_in := 5.0
var home_level := 1.0     # 0: even the camper has stopped
var home_want := 1.0
var pause_in := 40.0      # the crickets stop now and then, for no reason
var pause_left := 0.0
var shut := 0.0           # 0 open eyes, 1 shut: you hear more

func build_buses() -> void:
	# Nothing is ever louder than the speakers can say.
	if AudioServer.get_bus_effect_count(0) == 0:
		var top := AudioEffectHardLimiter.new()
		top.ceiling_db = -1.0
		AudioServer.add_bus_effect(0,top)
	for b in [["Glass",4200.0,-1.0],["Wall",2300.0,0.0],["Far",1500.0,-2.0],["Under",420.0,4.0],["Close",9000.0,1.0],["Phone",3200.0,-2.0]]:
		if AudioServer.get_bus_index(b[0]) >= 0: continue
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i,b[0])
		AudioServer.set_bus_send(i,"Master")
		AudioServer.set_bus_volume_db(i,b[2])
		var low := AudioEffectLowPassFilter.new()
		low.cutoff_hz = b[1]
		AudioServer.add_bus_effect(i,low)
		if b[0] == "Phone":
			var high := AudioEffectHighPassFilter.new()
			high.cutoff_hz = 420.0
			AudioServer.add_bus_effect(i,high)
		if b[0] == "Far":
			var wood := AudioEffectReverb.new()
			wood.room_size = 0.85
			wood.damping = 0.75
			wood.wet = 0.35
			wood.dry = 0.8
			AudioServer.add_bus_effect(i,wood)

func spot() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = 4.0
	p.max_db = 4.0
	p.panning_strength = 1.5
	p.attenuation_filter_cutoff_hz = 20500.0
	h.world.add_child(p)
	return p

# where: a name from SPOTS or a place in the camper.
func put(kind: String, where, volume := -6.0, pitch := 1.0, bus := "") -> AudioStreamPlayer3D:
	var p: AudioStreamPlayer3D = spots[0]
	for q in spots:
		if not q.playing:
			p = q
			break
	p.stream = get_sound(kind)
	p.position = SPOTS[where] if where is String else where
	p.bus = bus if bus != "" else (THROUGH.get(where,"Master") if where is String else "Master")
	p.pitch_scale = pitch*rng.randf_range(0.97,1.03)
	p.volume_db = volume
	p.play()
	log_heard.append([Time.get_ticks_msec(),kind,where,volume])
	if log_heard.size() > 60: log_heard.pop_front()
	return p
var log_heard: Array = []

# The door shuts, and the outside goes to the other side of it.
func muffle(_level: float) -> void:
	for p in [wind,life]:
		var t := create_tween()
		t.tween_property(p,"volume_db",p.volume_db-7.0,0.25)

# Only in the camper do these places mean anything.
func at_home() -> bool:
	if h.intro_active or h.get("v4") == null or h.v4.driving: return false
	if h.get("outdoor") != null and h.outdoor != null and h.outdoor.active: return false
	return h.camera != null and h.camera.is_inside_tree()

# Somebody walks from one place to another. Returns how long it takes.
func walk(from, to, steps: int, gap := 0.62, volume := -12.0, pitch := 1.0) -> float:
	var a: Vector3 = SPOTS[from] if from is String else from
	var b: Vector3 = SPOTS[to] if to is String else to
	var t := create_tween()
	for i in steps:
		var at := a.lerp(b,float(i)/maxf(1.0,steps-1.0))
		at.y = 0.1
		t.tween_callback(func(): put("step",at,volume+rng.randf_range(-1.5,1.5),pitch,"Wall"))
		t.tween_interval(gap*rng.randf_range(0.92,1.10))
	return steps*gap

# The three silences: 1 the camper as it always is, 0 even that has stopped.
func home(level: float) -> void:
	home_want = level

func home_sounds(delta: float, away: bool) -> void:
	home_level = move_toward(home_level,home_want,delta*(2.5 if home_want < home_level else 0.35))
	var indoors: bool = not away and at_home()
	var base := (-23.0 if h.night else -30.0) + 3.0*shut
	hum.volume_db = -80.0 if not indoors else lerpf(-70.0,base,home_level)
	# Whoever is asleep on the bench. When it stops, somebody is awake.
	sleep_in -= delta
	if sleep_in > 0.0: return
	sleep_in = rng.randf_range(3.8,5.2)
	if not indoors or not h.night or not h.event_active or home_level < 0.5 or h.survival == null: return
	var p: Dictionary = h.survival.passenger
	if p.is_empty() or h.survival.away() or h.survival.has_trait("sleepless") or awake: return
	sleeper.stream = get_sound("snore" if h.survival.has_weakness("snorer") else "breath")
	sleeper.pitch_scale = rng.randf_range(0.72,0.80)
	sleeper.volume_db = (-19.0 if h.survival.has_weakness("snorer") else -25.0) + 4.0*shut
	sleeper.play()
var awake := false        # the one on the bench is lying there listening too

func player(db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = db
	add_child(p)
	return p

# ---------- Per frame ----------

func _process(delta: float) -> void:
	# The house has its own sounds; the camper waits.
	var away: bool = h.intro_active
	hush = maxf(0.0,hush-delta)
	wind.volume_db = -80.0 if away else (-17.0 if h.night else -21.0)
	# v69: wind days and storms are louder against the walls.
	if not away and h.survival != null and h.survival.seasons != null:
		if h.survival.seasons.winter: wind.volume_db += 1.5
		match h.survival.seasons.weather:
			"storm": wind.volume_db += 7.0
			"wind": wind.volume_db += 4.0
	# v54: before a scare the world goes quiet, so the hit lands harder.
	if hush > 0.0: wind.volume_db = -44.0
	var want := 1 if h.night else 0
	if want != night_state and not away:
		night_state = want
		life.stream = get_sound("crickets" if h.night else "birds")
		life.volume_db = -26.0 if h.night else -30.0
		life.play()
	# v0.90: the crickets used to stop, and your heart to pound, exactly when
	# something hostile was out there. That gave the answer away before you had
	# looked. They stop when they like now, and they may well sing on.
	home_sounds(delta,away)
	pause_in -= delta
	if pause_in <= 0.0:
		pause_in = rng.randf_range(35.0,140.0)
		pause_left = rng.randf_range(4.0,17.0)
	pause_left -= delta
	if away or (h.survival!=null and h.survival.seasons!=null and h.survival.seasons.winter): life.volume_db = -80.0
	elif h.night and pause_left > 0.0: life.volume_db = move_toward(life.volume_db,-70.0,delta*40.0)
	elif not h.night and h.ambience != null and not h.ambience.birds_ok(): life.volume_db = -80.0
	elif hush > 0.0: life.volume_db = -60.0
	elif h.stage!=null and h.stage.frost.step in [1,2]: life.volume_db = -35.0 if h.stage.frost.step==1 else -39.0
	elif life.volume_db < -40.0: life.volume_db = -26.0 if h.night else -30.0
	# v69 (G): rain on the roof when it rains, the engine while driving.
	var wet: bool = not away and h.nightfx != null and h.nightfx.raining
	if h.survival!=null and h.survival.seasons!=null and h.survival.seasons.winter: wet=false
	loop_to(rain_loop,-15.0 if wet else -80.0,delta)
	var driving: bool = not away and h.v4 != null and h.v4.driving
	loop_to(motor,-13.0 if driving else -80.0,delta)
	if driving: motor.pitch_scale = lerpf(motor.pitch_scale,0.62+0.5*clampf(float(h.v4.highway.revs(h.v4.drive_clock)),0.0,1.3),minf(1.0,delta*6.0))
	# Heartbeat: in below 35 health, loud below 15.
	var hp: float = h.health
	var target := -80.0
	if not away and hp < 35 and hp > 0: target = lerpf(-22.0,-6.0,clampf((35.0-hp)/25.0,0.0,1.0))
	# v69: your own heart, loud in your ears, while a stranger stands at the door.
	if not away and h.detail_mode == "peephole" and h.survival != null and not h.survival.visitor.is_empty(): target = maxf(target,-15.0)
	if pulse > 0.0: target = maxf(target,lerpf(-30.0,-11.0,pulse))
	pulse = maxf(0.0,pulse-delta*0.09)
	heart.volume_db = move_toward(heart.volume_db,target,delta*30.0)
	next_creak -= delta
	if next_creak <= 0.0:
		next_creak = rng.randf_range(14.0,40.0) if not h.night else rng.randf_range(8.0,24.0)
		if not away:
			# v56: at night the creaks are sometimes not the camper.
			var odd: bool = h.night and rng.randf() < 0.3
			# v0.90: on an awake night every sound means something, or means
			# nothing on purpose. The camper itself keeps quiet.
			if h.get("vigil") != null and h.vigil.active and (odd or home_level < 0.9 or h.survival.current_event in ["t_count","t_cal","t_earl","t_glass","t_phone"]): return
			var kind: String = ("scrape" if rng.randf() < 0.5 else "steps") if odd else "creak"
			if at_home():
				# Tin and wood give anywhere; what isn't the camper is outside it.
				var place = ["curtain_back","roof_back","woods","woods_right","floor"][rng.randi()%5] if odd else Vector3(rng.randf_range(-1.7,1.7),rng.randf_range(0.1,2.5),rng.randf_range(-4.2,2.2))
				put(kind,place,-15.0 if odd else -12.0,rng.randf_range(0.8,1.15))
			else:
				one.stream = get_sound(kind)
				one.pitch_scale = rng.randf_range(0.8,1.15)
				one.volume_db = -20.0 if odd else -14.0
				one.play()

func loop_to(p: AudioStreamPlayer, target: float, delta: float) -> void:
	if target > -79.0 and not p.playing: p.play()
	p.volume_db = move_toward(p.volume_db,target,delta*(25.0 if target > p.volume_db else 18.0))
	if p.volume_db <= -79.0 and p.playing: p.stop()

func drone() -> void:
	hit.stream = get_sound("drone")
	hit.pitch_scale = 1.0
	hit.volume_db = -6.0
	hit.play()

func sting(volume := -1.0) -> void:
	told("sting",volume)
	hit.stream = get_sound("sting")
	hit.pitch_scale = rng.randf_range(0.95,1.05)
	hit.volume_db = volume
	hit.play()

# v89: the dog and the cat hear it too.
func told(kind: String, volume: float) -> void:
	if h.get("pets") != null: h.pets.heard(kind,volume)

# v54: the room goes quiet for a while; the crickets stop.
func silence(seconds: float) -> void:
	hush = seconds

func slam(volume := 2.0) -> void:
	told("slam",volume)
	bang.stream = get_sound("slam")
	bang.pitch_scale = rng.randf_range(0.85,1.1)
	bang.volume_db = volume
	bang.play()

func shriek(volume := -2.0) -> void:
	told("shriek",volume)
	one.stream = get_sound("shriek")
	one.pitch_scale = rng.randf_range(0.9,1.15)
	one.volume_db = volume
	one.play()
	var t := create_tween()
	t.tween_interval(3.0)
	t.tween_callback(func(): one.volume_db = -14.0)

# v63: a one-shot for a routine action (chop, splash, pour, strike, tear).
func sfx(kind: String, volume := -4.0) -> void:
	one.stream = get_sound(kind)
	one.pitch_scale = rng.randf_range(0.93,1.07)
	one.volume_db = volume
	one.play()

# v65: a night sound on its own channel, so several can overlap
# (knocking while the dog growls, a whistle over the rain).
func play_fx(kind: String, volume := -6.0, pitch := 1.0) -> void:
	told(kind,volume)
	# v0.90: a knock comes from the door, claws from the wall.
	if AT.has(kind) and at_home(): put(kind,AT[kind],volume+3.0,pitch)
	else: yours(kind,volume,pitch)

# Something you do yourself: nobody's ears go up.
func yours(kind: String, volume := -6.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = fx[0]
	for q in fx:
		if not q.playing:
			p = q
			break
	p.stream = get_sound(kind)
	p.pitch_scale = pitch*rng.randf_range(0.95,1.05)
	p.volume_db = volume
	p.play()

func cue(kind: String) -> void:
	told(kind,-6.0)
	if AT.has(kind) and at_home():
		put(kind,AT[kind],-3.0,rng.randf_range(0.9,1.1))
		return
	one.stream = get_sound(kind)
	one.pitch_scale = rng.randf_range(0.9,1.1)
	one.volume_db = -6.0
	one.play()
	var t := create_tween()
	t.tween_interval(3.2)
	t.tween_callback(func(): one.volume_db = -14.0)

func breathe() -> void:
	breath.stream = get_sound("breath")
	breath.pitch_scale = rng.randf_range(0.85,1.05)
	breath.play()

# A scare may happen tonight: rare, never two in three days, not on day 1-2.
func scare_ready(chance: float) -> bool:
	# v74: the director decides (pause, rhythm, tension); this keeps the old
	# last_scare_day in step for code that still reads it.
	if h.get("director") != null:
		if not h.director.ok("jump",chance): return false
		last_scare_day = h.day
		return true
	# v54: at least two days apart (was three), so they come back sooner.
	if h.day < 3 or h.day - last_scare_day < 2: return false
	if rng.randf() >= chance: return false
	last_scare_day = h.day
	return true

# ---------- Synthesis ----------

# v57: a real recording wins. Drop sounds/<kind>.ogg (or .wav/.mp3) into the
# project and it replaces the made-up one, no code needed. The list of names
# is in sounds/README.txt.
const LOOPS := ["wind","crickets","birds","heart","rain","motor","frogs","creek","fire","hum"]

# v69 (G): sounds that have their own name, so a recording can replace
# them, but borrow a synthesised one until it exists.
const STAND_INS := {"pat":"thump","swing":"whistle","hit":"thump","door":"creak","pickup":"tear","lock":"knock","bag":"tear","toast":"bell","rap":"knock","step":"steps","handle":"creak","hum":"motor"}

func get_sound(kind: String) -> AudioStream:
	if not cache.has(kind):
		var real := takes(kind)
		if real.is_empty(): real = [get_sound(STAND_INS[kind]) if STAND_INS.has(kind) else make(kind)]
		cache[kind] = real
	var all: Array = cache[kind]
	if all.size() == 1: return all[0]
	# v89: never the same take twice in a row. That was half of why it
	# sounded like a machine.
	var i := rng.randi() % all.size()
	if i == int(last_take.get(kind,-1)): i = (i+1) % all.size()
	last_take[kind] = i
	return all[i]

var last_take := {}

# knock.ogg, knock_2.ogg, knock_3.ogg ...
static func takes(kind: String) -> Array:
	var out := []
	var one_take := recorded(kind)
	while one_take != null:
		out.append(one_take)
		one_take = recorded("%s_%d" % [kind,out.size()+1])
	return out

static func recorded(kind: String) -> AudioStream:
	for ext in ["ogg","wav","mp3"]:
		var path := "res://sounds/%s.%s" % [kind,ext]
		if not ResourceLoader.exists(path): continue
		var st: AudioStream = load(path)
		if st == null: continue
		if kind in LOOPS:
			if st is AudioStreamOggVorbis or st is AudioStreamMP3: st.loop = true
			elif st is AudioStreamWAV and st.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				st.loop_mode = AudioStreamWAV.LOOP_FORWARD
				st.loop_end = int(st.get_length()*st.mix_rate)
		return st
	return null

func make(kind: String) -> AudioStreamWAV:
	var length: float = {"wind":8.0,"crickets":6.0,"birds":9.0,"creak":0.9,"heart":0.95,"drone":4.5,"sting":1.6,"slam":1.1,"shriek":1.4,"breath":3.2,"steps":3.0,"scrape":2.2,"chop":1.8,"splash":1.6,"pour":1.4,"strike":0.9,"tear":0.7,
		"knock":1.5,"growl":2.0,"howl":2.6,"thunder":3.0,"whistle":1.2,"hiss":2.2,"shutter":0.35,"glass":1.0,
		"engine":3.4,"shot":1.4,"snore":2.4,"squeak":1.2,"yawn":2.0,"drip":1.6,"thump":0.6,"bell":2.0,"rain":6.0,"motor":4.0,
		"buzz":0.42,"siren":6.0,"frogs":6.0,"creek":6.0,"branch":0.8,"loose_door":1.4,"owl":2.2,"car_far":5.0,"loon":3.0,"tick":1.0,"powder":0.86,"lake_ice":1.7,"skid":1.5,"saw":2.4,"caw":0.5}[kind]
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
			"buzz":
				# A phone on a seat: the motor, and the plastic answering.
				var on := clampf(t/0.02,0,1)*clampf((length-t)/0.03,0,1)
				v = on*(0.34*signf(sin(TAU*158.0*t))*0.5+0.22*sin(TAU*316.0*t)+0.05*r.randf_range(-1,1))
			"siren":
				# Comes from behind, goes past, and falls as it leaves.
				var near := exp(-pow((t-1.7)/1.5,2.0))
				var f := (900.0+420.0*sin(TAU*t*2.6))*(1.06 if t < 1.7 else 0.94)
				ph[0] = fmod(ph[0]+f/RATE,1.0)
				lp += ((ph[0]*2.0-1.0)-lp)*0.35
				v = lp*0.30*near
			"rain":
				# Many small hits on a metal roof over a soft hiss.
				lp += (r.randf_range(-1,1)-lp)*0.35
				v = lp*0.25
				if r.randf() < 0.004: lp2 = r.randf_range(0.3,0.8)
				lp2 *= 0.992
				v += lp2*r.randf_range(-1,1)*0.5
			"motor":
				# A tired engine at road speed: a low firing note and road noise.
				var fire := 38.0 + 1.5*sin(t*TAU/4.0)
				v = 0.30*sin(TAU*fire*t) + 0.15*sin(TAU*fire*2.0*t+0.4) + 0.06*sin(TAU*fire*3.0*t)
				lp += (r.randf_range(-1,1)-lp)*0.04
				v += lp*1.4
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
			"slam":
				# v54: palms hitting glass and metal: a deep boom, a sharp crack,
				# and the whole body of the camper buzzing after it.
				var boom := sin(TAU*(58.0-20.0*t)*t)*exp(-t*5.0)*1.4
				var crack := r.randf_range(-1,1)*exp(-t*38.0)*1.3
				ph[0] = fmod(ph[0]+(140.0+r.randf_range(-30,30))/RATE,1.0)
				var buzz: float = (ph[0]*2.0-1.0)*exp(-t*6.0)*0.35
				var second := 0.0
				if t > 0.14: second = sin(TAU*52.0*(t-0.14))*exp(-(t-0.14)*7.0)*1.0 + r.randf_range(-1,1)*exp(-(t-0.14)*40.0)*0.8
				v = boom + crack + buzz + second
			"shriek":
				# v54: a torn, rising howl: noise through a moving formant.
				var f := 420.0 + 900.0*sin(PI*clampf(t/1.1,0.0,1.0)) + 40.0*sin(t*70.0)
				ph[0] = fmod(ph[0]+f/RATE,1.0)
				ph[1] = fmod(ph[1]+f*1.51/RATE,1.0)
				var tone: float = (ph[0]*2.0-1.0)*0.45 + (ph[1]*2.0-1.0)*0.25
				lp += (r.randf_range(-1,1)-lp)*0.5
				v = (tone + lp*0.6)*sin(PI*clampf(t/1.4,0.0,1.0))*(0.8+0.2*sin(t*31.0))*1.3
			"powder":
				var k := fmod(t,0.43)
				lp += (r.randf_range(-1,1)-lp)*0.19
				v = (lp*1.6+r.randf_range(-0.15,0.15))*minf(1.0,k*90)*exp(-k*13.0)
				if k>0.06: v+=lp*exp(-(k-0.06)*22)
			"lake_ice":
				var freq := 74.0+350.0*exp(-t*7.0)
				ph[0] = fmod(ph[0]+freq/RATE,1.0)
				v = (sin(TAU*ph[0])*0.35+sin(TAU*ph[0]*2.0)*0.09)*exp(-t*3.2)*minf(1.0,t*65)
				v += r.randf_range(-0.36,0.36)*exp(-t*36)
			"steps":
				# v56: slow steps on gravel, coming closer.
				var k := fmod(t,0.72)
				var near := 0.35 + 0.65*t/length
				lp += (r.randf_range(-1,1)-lp)*0.6
				v = lp*exp(-k*28.0)*1.4*near + r.randf_range(-1,1)*exp(-maxf(0.0,k-0.08)*40.0)*0.3*near*(1.0 if k > 0.08 else 0.0)
			"scrape":
				# v56: nails dragged along the outside of the wall.
				var f := 900.0 + 300.0*sin(t*3.0)
				ph[0] = fmod(ph[0]+f/RATE,1.0)
				lp += (r.randf_range(-1,1)-lp)*0.25
				var grit := 1.0 if fmod(t*37.0,1.0) < 0.6 else 0.3
				v = ((ph[0]*2.0-1.0)*0.25 + lp*0.9)*grit*sin(PI*clampf(t/2.2,0.0,1.0))*0.9
			# v63 (Agge, "sound instead of text"): small sounds for the routine
			# things, so the line under the view can be shorter.
			# v76: hard braking on a gritty road, and a hand saw in green wood.
			"skid":
				lp += (r.randf_range(-1,1)-lp)*0.55
				lp2 += (r.randf_range(-1,1)-lp2)*0.06
				var chatter := 0.6 + 0.4*sin(TAU*(26.0-12.0*t)*t)
				v = (lp*0.7 + lp2*1.4)*chatter*clampf(t*12.0,0.0,1.0)*clampf((1.5-t)/0.5,0.0,1.0)
			"saw":
				# Strokes in and out: rasp rising and falling, a short gap between.
				var st := fmod(t,0.6)/0.6
				lp += (r.randf_range(-1,1)-lp)*0.45
				var teeth := 0.55 + 0.45*sin(TAU*(140.0+60.0*st)*t)
				v = lp*teeth*sin(PI*st)*1.3
			"chop":
				# Three hatchet blows into wood: a knock and a short split.
				var k := fmod(t,0.6)
				lp += (r.randf_range(-1,1)-lp)*0.5
				v = sin(TAU*(180.0-120.0*k)*k)*exp(-k*30.0)*1.2 + lp*exp(-k*45.0)*0.9 + r.randf_range(-1,1)*exp(-maxf(0.0,k-0.05)*60.0)*0.25*(1.0 if k > 0.05 else 0.0)
			"splash":
				# A vessel pushed under the surface and lifted out.
				lp += (r.randf_range(-1,1)-lp)*0.22
				var gl := sin(TAU*(300.0+200.0*sin(t*23.0))*t)*0.12
				v = (lp*1.6+gl)*exp(-pow((t-0.25)/0.18,2.0)) + lp*0.6*exp(-pow((t-0.95)/0.3,2.0))
			"pour":
				# Water poured into a tank: a steady gurgle that fades.
				lp += (r.randf_range(-1,1)-lp)*0.3
				var bub := sin(TAU*(220.0+80.0*sin(t*31.0))*t)*0.15
				v = (lp*0.9+bub)*sin(PI*clampf(t/1.4,0.0,1.0))
			"strike":
				# A match struck and catching.
				lp += (r.randf_range(-1,1)-lp)*0.7
				v = lp*exp(-t*25.0)*1.3 + lp*0.25*exp(-maxf(0.0,t-0.12)*4.0)*(1.0 if t > 0.12 else 0.0)
			"tear":
				# Cloth or a wrapper torn.
				lp += (r.randf_range(-1,1)-lp)*0.8
				v = lp*(0.6+0.4*sin(t*180.0))*sin(PI*clampf(t/0.7,0.0,1.0))
			# v65 (Agge): nights you hear instead of read.
			"knock":
				# Three knocks on the door, knuckles on thin metal.
				var k := fmod(t,0.32)
				var on := 1.0 if t < 0.96 else 0.0
				v = (sin(TAU*(160.0-40.0*k)*k)*exp(-k*38.0)*1.3 + r.randf_range(-1,1)*exp(-k*90.0)*0.5)*on
			"growl":
				var f := 70.0 + 12.0*sin(t*9.0) + 6.0*sin(t*31.0)
				ph[0] = fmod(ph[0]+f/RATE,1.0)
				lp += (r.randf_range(-1,1)-lp)*0.15
				var rasp := 0.6+0.4*sin(t*TAU*24.0)
				v = ((ph[0]*2.0-1.0)*0.6 + lp*1.4)*rasp*sin(PI*clampf(t/2.0,0.0,1.0))
			"howl":
				var f := 380.0 + 260.0*sin(PI*clampf(t/2.4,0.0,1.0)) - 120.0*maxf(0.0,t-1.8)
				ph[0] = fmod(ph[0]+(f+6.0*sin(t*30.0))/RATE,1.0)
				ph[1] = fmod(ph[1]+f*2.0/RATE,1.0)
				v = (sin(ph[0]*TAU)*0.5 + sin(ph[1]*TAU)*0.12)*sin(PI*clampf(t/2.6,0.0,1.0))*0.7
			"thunder":
				lp += (r.randf_range(-1,1)-lp)*0.04
				lp2 += (lp-lp2)*0.08
				var crack := r.randf_range(-1,1)*exp(-t*14.0)*0.7
				v = crack + lp2*14.0*exp(-t*0.9)*(0.7+0.3*sin(t*7.0))
			"whistle":
				# Three sharp blasts.
				var k := fmod(t,0.4)
				var on := 1.0 if k < 0.3 else 0.0
				ph[0] = fmod(ph[0]+(2900.0+120.0*sin(t*TAU*28.0))/RATE,1.0)
				v = sin(ph[0]*TAU)*0.35*on*sin(PI*clampf(k/0.3,0.0,1.0))
			"hiss":
				# A flare catching and burning.
				lp += (r.randf_range(-1,1)-lp)*0.85
				v = lp*(0.5+0.5*exp(-t*6.0))*minf(1.0,(2.2-t)*2.0)*0.8 + r.randf_range(-1,1)*exp(-t*20.0)*0.6
			"shutter":
				lp += (r.randf_range(-1,1)-lp)*0.9
				v = lp*(exp(-t*80.0) + exp(-maxf(0.0,t-0.12)*80.0)*(1.0 if t > 0.12 else 0.0))*1.2
			"glass":
				# Fingernails tapping on the window.
				var k := fmod(t,0.22)
				v = sin(TAU*2400.0*k)*exp(-k*60.0)*0.5*(1.0 if t < 0.88 else 0.0)
			"engine":
				# A car passing on the road, rising and falling.
				var near := exp(-pow((t-1.6)/0.9,2.0))
				ph[0] = fmod(ph[0]+(38.0+14.0*near)/RATE,1.0)
				lp += (r.randf_range(-1,1)-lp)*0.08
				v = ((ph[0]*2.0-1.0)*0.5 + lp*1.2)*near*0.9
			"shot":
				lp += (r.randf_range(-1,1)-lp)*0.5
				lp2 += (lp-lp2)*0.05
				v = r.randf_range(-1,1)*exp(-t*30.0)*1.2 + lp2*6.0*exp(-t*2.5)
			"snore":
				var cyc := fmod(t,2.4)
				lp += (r.randf_range(-1,1)-lp)*0.1
				ph[0] = fmod(ph[0]+60.0/RATE,1.0)
				v = (lp*1.5 + (ph[0]*2.0-1.0)*0.2)*sin(PI*clampf(cyc/1.4,0.0,1.0))*0.6
			"squeak":
				# Rats under the floor.
				for j in 3:
					var d: float = t - 0.15 - j*0.33
					if d >= 0.0 and d < 0.12: v += sin(TAU*(3200.0+2000.0*d)*d)*0.25*sin(PI*d/0.12)
				lp += (r.randf_range(-1,1)-lp)*0.5
				v += lp*0.15*(1.0 if fmod(t*9.0,1.0) < 0.3 else 0.0)
			"yawn":
				# You, waking: a breath in and out.
				lp += (r.randf_range(-1,1)-lp)*0.05
				lp2 += (lp-lp2)*0.2
				v = lp2*4.0*sin(PI*clampf(t/2.0,0.0,1.0))
			"drip":
				var k := fmod(t,0.4)
				v = sin(TAU*(900.0+1400.0*k)*k)*exp(-k*40.0)*0.4
			"thump":
				v = sin(TAU*(55.0-25.0*t)*t)*exp(-t*9.0)*1.5 + r.randf_range(-1,1)*exp(-t*50.0)*0.4
			"bell":
				# The radio, for the item animation: a carrier whine under static.
				lp += (r.randf_range(-1,1)-lp)*0.7
				ph[0] = fmod(ph[0]+(1000.0+300.0*sin(t*3.0))/RATE,1.0)
				v = (lp*0.4 + sin(ph[0]*TAU)*0.1)*sin(PI*clampf(t/2.0,0.0,1.0))
			"frogs":
				# v69: a lake at dusk, frogs in two voices, croaking in bursts.
				for k in 2:
					var rate: float = [2.1,3.3][k]
					var cyc := fmod(t*rate+k*0.37,1.0)
					if cyc < 0.18:
						ph[k] = fmod(ph[k]+([310.0,520.0][k]+40.0*sin(cyc*60.0))/RATE,1.0)
						v += (1.0 if ph[k] < 0.5 else -1.0)*0.07*sin(PI*cyc/0.18)*(0.5+0.5*sin(t*0.7+k))
			"creek":
				# v69: running water, close: bright noise that swells and falls.
				lp += (r.randf_range(-1,1)-lp)*0.55
				lp2 += (lp-lp2)*0.2
				v = (lp-lp2)*0.6*(0.7+0.3*sin(t*1.7)*sin(t*0.9))
			"branch":
				# v69: a dry branch snapping somewhere in the trees.
				var e := exp(-t*22.0) + 0.6*exp(-maxf(0.0,t-0.09)*30.0)*(1.0 if t > 0.09 else 0.0)
				v = r.randf_range(-1,1)*e*0.8
			"loose_door":
				# v69: a door that won't stay shut, banging in the wind.
				var hit1 := exp(-t*14.0)
				var hit2 := exp(-maxf(0.0,t-0.55)*16.0)*(1.0 if t > 0.55 else 0.0)
				ph[0] = fmod(ph[0]+90.0/RATE,1.0)
				v = (sin(ph[0]*TAU)*0.5 + r.randf_range(-1,1)*0.4)*(hit1+0.6*hit2)
			"owl":
				# v69: two soft hoots.
				for k in 2:
					var st: float = [0.2,1.1][k]
					if t > st and t < st+0.55:
						var e := sin(PI*(t-st)/0.55)
						ph[k] = fmod(ph[k]+(380.0-30.0*(t-st))/RATE,1.0)
						v += sin(ph[k]*TAU)*0.3*e*e
			"car_far":
				# v69: an engine far off that comes closer, then goes. It never stops.
				var near := sin(PI*clampf(t/5.0,0.0,1.0))
				ph[0] = fmod(ph[0]+(55.0+10.0*near)/RATE,1.0)
				lp += (r.randf_range(-1,1)-lp)*0.03
				v = (sin(ph[0]*TAU)*0.12 + lp*0.8)*near*near
			"loon":
				# v69: a loon across the water, rising and falling.
				var e := sin(PI*clampf(t/3.0,0.0,1.0))
				ph[0] = fmod(ph[0]+(700.0+250.0*sin(t*2.2))/RATE,1.0)
				v = sin(ph[0]*TAU)*0.18*e
			"tick":
				# v69: a hot engine ticking as it cools.
				if fmod(t,0.23) < 0.004: v = r.randf_range(-0.6,0.6)
			"breath":
				# v54: two slow, wet breaths against the outside of the wall.
				var cyc := fmod(t,1.6)
				var env := sin(PI*clampf(cyc/1.25,0.0,1.0))
				lp += (r.randf_range(-1,1)-lp)*(0.08 if cyc < 0.6 else 0.04)
				lp2 += (lp-lp2)*0.3
				v = lp2*3.0*env*env
		data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*28000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if kind in ["wind","crickets","birds","heart","frogs","creek"]:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav
