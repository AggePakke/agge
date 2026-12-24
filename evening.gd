extends RefCounted
# Still Here v56: before you sleep. When you press END DAY, one short card
# shows how ready the camper is for the night and lets you do the last few
# things: lights, the door, the dog, who keeps watch. Then you sleep.
# Nothing here is new as a rule; it gathers what already matters at night
# into one place, so a bad night can be traced back to the evening.

var s
var h
var done_day := -1
var enabled: bool = not (OS.has_environment("STILL_HERE_REVIEW_DIR") or DisplayServer.get_name() == "headless")

func setup(survival) -> void:
	s = survival
	h = survival.h

func wanted() -> bool:
	return enabled and done_day != h.day and not s.game_over and h.health > 0

func close_card(text: String) -> void:
	s.after_card = Callable()
	s.hide_card()
	s.morning_active = false
	h.event_active = false
	h.clear_choices()
	h.update_status()
	if text != "": h.message.text = text

# v0.90: closing up. The same small sounds every night, in the same order, so
# that you know them. That is what makes it home, and what makes it matter the
# one evening they come in the wrong order. A click skips it.
var closed := 0            # evenings this run
var broken := false        # the evening the lock was first
var crew := -1             # how many there were last time
var skip := false
func ritual() -> void:
	if h.v4.driving or h.looking_forward: return
	h.animation_busy = true
	h.clear_choices()
	h.message.text = ""
	skip = false
	closed += 1
	var n: int = h.haunt.aboard().size()
	var fewer: bool = crew >= 0 and n < crew
	var wrong: bool = not broken and h.day >= 7 and h.director.ok("ritual",0.25)
	var door := Vector3(1.9,1.25,1.15)
	if wrong:
		# You hear it lock. You haven't got up yet.
		broken = true
		h.sound.put("lock","door",-4.0,0.9)
		await pause(1.9)
		h.pets.notice(door,1,"door")
	await gaze(door,46.0,0.8)
	h.sound.put("door",Vector3(1.9,1.2,1.1),-9.0,0.95)
	h.sound.muffle(1.0)
	await pause(0.7)
	if not wrong:
		h.sound.put("lock",Vector3(1.9,1.1,1.1),-5.0)
		await pause(0.6)
	# The long look round belongs to the first evenings, and to the ones when
	# somebody is new, or isn't there.
	if closed <= 2 or n != crew:
		if h.has_dog and h.pets.dog != null: await gaze(h.pets.dog.global_position+Vector3(0,0.3,0),40.0,0.9)
		if h.has_cat and h.pets.cat != null: await gaze(h.pets.cat.global_position+Vector3(0,0.1,0),40.0,0.9)
		if n > 1 or fewer:
			await gaze(Vector3(-1.1,1.15,-1.6),44.0,1.0)
			# The empty place gets a little longer.
			if fewer: await pause(1.8)
	crew = n
	h.end_peek()
	await pause(0.3)
	h.animation_busy = false
	var line: String = h.haunt.evening_echo()
	if line != "":
		h.message.text = line
		await h.get_tree().create_timer(3.2).timeout

func gaze(at: Vector3, fov: float, hold: float) -> void:
	if skip: return
	h.peek_frame([h.peek_home.origin if h.peeking else h.camera.position,at,fov])
	await pause(0.45+hold)

func pause(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not skip:
		await h.get_tree().process_frame
		left -= h.get_process_delta_time()
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and closed > 1: skip = true

var offer_day := -1
var offer := false
# Decided once a day. Trust has to be there; time spent together today makes
# the offer much more likely. Never explained.
func offer_watch() -> bool:
	if offer_day == h.day: return offer
	offer_day = h.day
	var p: Dictionary = s.passenger
	var spent := 60 if s.jobs.afternoon_day == h.day else (32 if s.talk_paid_day == h.day else 14)
	offer = int(p.get("trust",0)) >= 35 and s.roll(spent)
	return offer

# v0.98: the day ends on something that isn't finished. Not every evening, and
# never what to do about it.
const LOOSE := ["Far away, a car horn. Twice, then nothing.","A light goes on across the valley. Then it goes off.",
	"The radio hums on its shelf. It isn't switched on.","Something knocks in the woods, and something answers.",
	"The birds stopped a while ago. All of them at once.","There's a smell of smoke, and it isn't yours.",
	"The road ahead bends out of sight. You keep looking at the bend.","Somebody has whistled three notes. You wait for the fourth."]
const OPEN_ENDS := {"fox":"Two eyes by the tree line, low down. The same two.","nail":"Your hand has its own pulse tonight.",
	"leak":"The ceiling ticks. Drop, drop, and then it waits.","voice":"You catch yourself listening for that man on the radio.",
	"car":"You think of the people by the road, and if their car ever started.","tin":"The tin on the dashboard is still where you left it."}
var hook_of := -1
var told := []             # one evening for each story, no more
var hook_text := ""
func hook() -> String:
	if hook_of == h.day: return hook_text
	hook_of = h.day
	if h.day <= 2: told.clear()
	hook_text = ""
	if s.away():
		hook_text = "The bench is empty. You leave the step light where %s can find it." % str(s.passenger.get("name","they"))
		return hook_text
	var open := []
	for id in s.strands.live:
		if int(s.strands.live[id].part) > 1 and OPEN_ENDS.has(id) and not id in told: open.append(id)
	if not open.is_empty() and s.roll(60):
		var one: String = open.pick_random()
		told.append(one)
		hook_text = OPEN_ENDS[one]
	elif s.roll(55): hook_text = LOOSE[(h.day*3+int(s.run_salt)) % LOOSE.size()]
	return hook_text

const QUIET := ["You count what's on the shelves. Then you count it again.","The kettle ticks as it cools.","You fold the blanket and unfold it.","Nothing out there but trees. You look anyway.","The seat has started to fit you.","The light goes out of the windshield a little at a time.","You wind your watch. It's something to do with the evening."]
const UNBRACED := ["The latch is no thicker than a pencil.","You try the door. It holds. It would hold for you, too, if you pushed.","The door doesn't close all the way. You can see a strip of night beside it.","The door moves a little when the wind leans on it.","The last daylight comes in past the latch."]

func show() -> void:
	# What matters most first, and no more of it than you can take in.
	var lines := []
	var lit: bool = h.stage.lantern_light.visible
	var p: Dictionary = s.passenger
	var here: bool = not p.is_empty() and not s.away()
	var coming: bool = s.horde.active and s.horde.dist <= 0
	var can_flee: bool = s.jobs.fuel >= 8 and s.jobs.wear < 100
	if coming: lines.append("They'll reach you tonight. You can hear them from here. " + ("" if can_flee else "The tank is too low to run. You'll have to hold the camper."))
	elif s.horde.active and s.horde.dist == 1: lines.append("They're close. Another night here and they may be on you.")
	if s.satiety < 40 and s.hydration < 40: lines.append("You're hungry, and your mouth is dry.")
	elif s.satiety < 40: lines.append("You're going to bed hungry.")
	elif s.hydration < 40: lines.append("Your mouth is dry.")
	if s.reinforced_night != h.day:
		# v0.99: said plainly while it is new. The button says it after that.
		if h.day <= 2: lines.append("The door is only latched.")
		elif posmod(h.day*7+int(s.run_salt),3) == 0: lines.append(UNBRACED[posmod(h.day*5+int(s.run_salt),UNBRACED.size())])
	if s.watch_night == h.day: lines.append("%s sits by the door with the lights off." % str(p.get("name","Someone")) if here else "Someone will keep watch.")
	elif here and offer_watch(): lines.append("%s: \"I'm not tired. I can sit up with the door.\"" % p.name)
	elif here: lines.append(h.company.evening_line() if h.get("company") != null else "%s is already half asleep." % p.name)
	if h.has_dog and s.dog_hurt > 0: lines.append("The dog is hurt and sleeps heavily.")
	if s.noise >= 2: lines.append("It was loud today.")
	var last := "" if coming else hook()
	var room := 27-last.split(" ",false).size()
	var kept := []
	for l in lines:
		var n: int = str(l).strip_edges().split(" ",false).size()
		if n > room and not kept.is_empty(): continue
		room -= n
		kept.append(str(l).strip_edges())
	if last != "": kept.append(last)
	if kept.is_empty(): kept.append("The door is braced. Nothing left to do that won't keep." if s.reinforced_night == h.day else QUIET[posmod(h.day*11+int(s.run_salt),QUIET.size())])
	s.jobs.open_card("Before you sleep"," ".join(kept),func(): h.next_day())
	# At most four things to press. When one is done the next takes its place.
	var free := 2
	# v58 (sim): the horde never comes without a last chance to leave.
	if coming and can_flee:
		var go = s.chance(75,[[s.jobs.wear >= 60,-15,"the engine is tired"],[h.has_dog and s.dog_hurt == 0,5,"the dog heard them early"]])
		s.add_choice({"label":"Drive off into the dark","pct":go.pct,"reasons":go.reasons,"win":func():
			s.jobs.after_drive()
			s.horde.on_drive()
			h.stop_number += 1
			h.searched_stop = false
			s.place.arrive()
			show()
			return null,
			"lose":func():
			s.jobs.after_drive()
			s.horde.on_drive()
			h.stop_number += 1
			h.searched_stop = false
			s.place.arrive()
			s.jobs.wear = mini(100,s.jobs.wear+12)
			var dmg: int = s.ev.hurt(4,9)
			s.jobs.pending_note = "You hit something in the dark leaving. Health -%d, and the engine took it badly." % dmg
			show()
			return null})
		free -= 1
	# v69 (Agge's idea 28): food on the road behind you buys a night.
	if s.ev.side.lure_ok():
		free -= 1
		s.add_choice({"label":"Leave food on the road behind","win":func():
			var t: String = s.ev.side.lure()
			show()
			h.message.text = t
			return null})
	# v75 (Agge): no watch on demand. Now and then, and more often on a day
	# you spent with them, the passenger offers to sit up with the door.
	if free > 0 and here and offer_watch() and s.watch_night != h.day:
		free -= 1
		s.add_choice({"label":"Let %s keep watch" % p.name,"win":func():
			s.watch_night = h.day
			s.trust_change(1)
			show()
			return null})
	if free > 0 and s.reinforced_night != h.day and h.tape > 0 and h.energy > 0:
		free -= 1
		s.add_choice({"label":"Brace the door · 1 daylight","win":func():
			await s.jobs.reinforce()
			show()
			return null})
	if free > 0 and h.has_dog and not s.dog_ready() and h.dog_food > 0 and not h.dog_search_bonus:
		free -= 1
		s.add_choice({"label":"Feed the dog","win":func():
			h.feed_dog()
			show()
			return null})
	if free > 0 and lit:
		free -= 1
		s.add_choice({"label":"Turn the lantern off","win":func():
			h.stage.set_lantern(false)
			show()
			return null})
	elif free > 0 and h.owns("Lantern") and (h.batteries > 0 or h.lantern_charge_day == h.day):
		free -= 1
		s.add_choice({"label":"Leave the lantern on","win":func():
			if h.lantern_charge_day != h.day:
				h.batteries -= 1
				h.lantern_charge_day = h.day
			h.stage.set_lantern(true)
			s.change_mood(2)
			show()
			return null})
	# v61 (Agge): one more job in the dark, at a price.
	# v68: only with a light to work by.
	var work_light := "lantern" if h.owns("Lantern") and (h.batteries > 0 or h.lantern_charge_day == h.day) else ("flashlight" if h.has_flashlight and h.flashlight_uses > 0 else "")
	if h.energy <= 0 and s.dark_work_day != h.day and not coming and work_light != "":
		s.add_choice({"label":"Work into the dark","win":func():
			h.energy = 1
			s.dark_work_day = h.day
			s.noise += 1
			if work_light == "flashlight": h.flashlight_uses = maxi(0,h.flashlight_uses-1)
			if s.roll(40): s.bad_night = true
			close_card(("You light the lantern low and keep going." if work_light == "lantern" else "You hold the flashlight in your teeth and keep going.") + " Out there, the dark gets closer.")
			return null})
	elif h.energy > 0:
		s.add_choice({"label":"Not yet","win":func():
			close_card("")
			return null})
	s.add_choice({"label":"Sleep","win":func():
		done_day = h.day
		s.continue_night()
		return null})
