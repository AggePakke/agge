Still Here - sound files

Put a real recording here with one of these names (.ogg is best, .wav and .mp3 also work).
The game uses it instead of the built-in synthesized sound. Nothing else needs to change.
Loops (wind, crickets, birds, heart, rain, motor, frogs, creek) should be seamless.

v89: most names now have real recordings, all CC0 (CREDITS.md), built by
tools/build_sounds.py. Several takes: knock.ogg, knock_2.ogg, knock_3.ogg ...
The game picks one and never the same twice in a row. To replace a sound,
replace every take of it. Also new: bark, meow, pat, and m_growl, m_wail,
m_howl, m_scratch, m_cry, m_crack for the monsters. Still synthesised: heart,
whistle, owl, loon, powder, lake_ice, skid, toast, the voices and the music.

wind      - wind against the camper, loop, about 8 s
crickets  - night insects, loop, about 6 s
birds     - morning birds, loop, about 9 s
heart     - one slow heartbeat (low health), loop, about 1 s
creak     - the camper creaking once, under 1 s
drone     - low dread tone when something hostile comes, about 4-5 s
sting     - sharp horror hit for jumpscares, about 1.5 s
slam      - a hand slamming the glass, about 1 s
shriek    - a short scream, about 1.4 s
breath    - slow wet breathing on the other side of the door, about 3 s
steps     - footsteps on gravel outside, about 3 s
scrape    - claws/scraping along the wall, about 2 s

Routine actions (v63):
chop      - three hatchet blows into wood, about 1.8 s
splash    - a vessel pushed under the surface and lifted out, about 1.6 s
pour      - water poured into a tank, about 1.4 s
strike    - a match struck and catching, under 1 s
tear      - cloth or a wrapper torn, under 1 s

Night sounds and item use (v65). Most nights are told only by these:
knock     - three knocks on the camper door, about 1.5 s
growl     - a dog or wolf growling low, about 2 s
howl      - a wolf howl far off, about 2.5 s
thunder   - a thunder crack rolling away, about 3 s
whistle   - three sharp blasts on a whistle, about 1.2 s
hiss      - a road flare catching and burning, about 2 s
shutter   - a disposable camera shutter and flash whine, under 0.5 s
glass     - fingernails tapping a window, about 1 s
engine    - a car passing on the road outside, about 3.5 s
shot      - one gunshot far off, about 1.5 s
snore     - someone snoring softly, about 2.5 s
squeak    - rats squeaking under the floor, about 1.2 s
yawn      - you waking: one breath in and out, about 2 s
drip      - water dripping from the roof hatch, about 1.5 s
thump     - a heavy body hitting the camper wall, under 1 s
bell      - radio static with a faint carrier tone, about 2 s

House raid and sounds with their own names (v69). Until a file exists they
borrow a synthesised sound:
swing     - a crowbar or hatchet swung through the air, under 0.5 s
hit       - a heavy blow landing on a body, under 0.6 s
groan     - a zombie groaning, low and wet, about 2 s (the house and the raid)
drag      - a foot dragged over floorboards, about 1.5 s
door      - a house door creaking open, about 1 s
pickup    - something grabbed off a shelf, under 0.5 s
lock      - a locked door rattled, under 1 s
bag       - an item stuffed into a bag, under 0.6 s
toast     - a soft chime for an achievement, under 1 s

Awake nights (v0.90): real recordings, one of eight each time, and each placed
where it comes from (soundscape.gd, SPOTS):
rap       - one knuckle, one knock, under 0.7 s (rap, rap_2 .. rap_8)
step      - one footstep outside, under 0.6 s (step, step_2 .. step_8)
handle    - a door handle pressed down slowly, about 1 s
hum       - the fridge, a loop

The recorded voices live in voices/ (see voices/CREDITS.md).
Music lives in music/ (see music/README.txt).
