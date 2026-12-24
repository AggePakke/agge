# Still Here: latest shared version

**v0.83, 2026-12-22.** The shared version Claude and Codex both build on. It is v0.82 (Claude's and Codex' newest versions merged) without Tess.

- Git: `main` is the shared version. Nobody works directly in it.
- Claude works in his own copy, branch `claude/project-thread-ve7c6b` (v0.100; it continues `claude/project-thread-puag8y`).
- Codex works in his own copy, branch `codex/v083`. On a PC: clone the repository into its own folder and check out that branch, so the two copies never touch the same files.
- Both can work at the same time. Push often. Claude merges the two copies into the next shared version when Agge asks for it.
- Codex makes all sprites. A new passenger can only knock once their door picture is in `art/` (see `survival.has_picture`).
- Godot 4.7.2, open `project.godot` in this folder. Start with `START.bat` on Windows.
- Read `CLAUDE_START_HERE.txt`, `HANDOFF.md` and `CLAUDE.md` first. All in-game text is English.

## In Claude's copy since v0.83 (v0.100, not in `main` yet)
- v0.100.11: 52 rare results and the name tags say plainly what happened or what a thing is for.
- v0.100.10: a passenger is described in plain words ("You can ask today.", "doesn't quite trust you yet").
- v0.100.9: raw meat that goes in the pot looks like meat (`chores.raw_piece`), not a red box.
- v0.100.8: the Test nights page fits the screen too; no empty tag in the corner of the title screen.
- v0.100.7: fixed: the Controls page was taller than the screen, with Back outside of it.
- v0.100.6: a morning with fewer suns says why ("You overslept, because ...").
- v0.100.5: the pale woman stands in the broken farmhouse window again (`dusk_woods.window`, test `review/v100_window.gd`).
- v0.100.4: fixed: an error every frame outside a farmhouse without the porch window (`dusk_woods.window_tick`).
- v0.100.3: the morning no longer says twice that you are thirsty; the branches explain themselves on days 1-3 only.
- v0.100.2: lines you read every day (driving, sleeping, eating, drinking) say it plainly and vary.
- v0.100.1: small things: no message sticks out below the notebook, larger buttons at the peephole, crossed-out lines on BEFORE DARK, old phone messages fade out, a morning is at most about 32 words.
- v0.100: `tags.gd`: a small paper tag, which is also a button, on everything you can use in an event (`survival.prepared`), on every open job in a camp (`outdoor_stop.asks()` gives its price in suns, -1 = no tag) and on the thing the day before asks for. A choice you can't pay for has no tag and doesn't make you "prepared".
- v0.100: fixed: on the first night `night_fx` took the head, and with it every click, just after YOU ARE PREPARED came up. Late looks now go through `night_fx.look()`, which does nothing while there is something to use. Also fixed: stepping back from the lens at a night knock left you with nothing to press (`survival.still_there()`).
- v0.100: `first_days.gd`: a page on day 1 that says what has happened, where you are going and why, and a list "BEFORE DARK" on days 1 and 2 for a new player. Lines in `prologue.gd` that explain the game use `tell()` and wait for a click. The guide pages have new words and are seen once more by everybody (`guide100`).
- v0.100: gathering wood is open from day 1. Branches are two 3D heaps by the chopping block (`outdoor_stop.HEAPS`); stacked firewood and loose dead wood are no longer decoration, so what looks like wood is wood.
- v0.100: the roof hatch costs nothing and tells the weather tonight (`dayjobs.sky_words()`), and that weather does come. Hunting, rooms and tents never give nothing at all.
- v0.100: text is VT323, drawn 30 % larger (`fonts/StillHereText.ttf`, same OFL license). Pixelify Sans is only for the logo and painted signs. Texts are whole sentences that say what happened first; write new ones that way.
- Tests: `review/v100_click.gd` (every night, four kits, real clicks; `PART=1/40`, `ONLY=regn`), `v100_first.gd` (`PART=day` or `night`), `v100_knock.gd`, `v92_start.gd` (`FROM=gravel DAYONE=1`).
- v0.99: furniture, houses, camper outside, engine bay and camp things are modelled in Blender (`asset_pipeline/proposals/v99_furniture`: `furniture.py`, `outdoors.py`, `houses.py`), and live in `models/furniture`. Colours come from `furniture.gd` PAINT.
- v0.99: `tally.gd` watches the stores and shows what changed as pictures, under the gauges or below a card. `survival.drop_counts()` takes "Food +2, water +1." out of the prose, so write numbers as their own sentence at the end. Night answers show about 30 words (`short_result`).
- v0.99: `ambush.gd`: four frights in the safe things (door, waking, fridge, turning round), each once in a run, and `grab()`, which plays when a daytime result says the dead got hold of you (add the words to `CAUGHT`). It uses a layer of its own (`ALONE`).
- v0.99: fixed: `pov.end()` could put `animation_busy` back after its owner had let go, and the game was locked for good. `main.unstick()` lets go after a minute as a safety net.
- v0.99: a message leaves when it has been read (`ui.put_away`), not in `--script` runs. After five empty days a visitor becomes more likely. American English everywhere.
- v0.99: the man on the road is his own model (`survival.road_person`), walking past in front of the camp; what is told while you are parked no longer says "in the mirror". No snow on the ground before winter (`frost.gd` cover), berries go with the frost, far sights fade in fog and rain.
- v0.99: an open wound costs 5, then 6, then 8 health a morning, in changing words. Bots: median day 30.
- Tests: `review/v99_walker.gd` (`STEP=0,3,4`), `review/v99_look.gd` (one model), `v99_people.gd` (everybody in a row), `v99_tally.gd`, `v99_ambush.gd` (`ONLY=dawn,door,fridge,turn,grab`, `WHO=`).
- v0.98: a drive is one road in one world, from backing out to the next turn-off (`north_drive.gd`). The land moves under the camps; `skyline()` changes the horizon while the nose swings, `road_type()` decides dirt or asphalt for a whole stretch, and `plant()` keeps branches out of the lane. The window, side and rear views draw every frame while you drive.
- v0.98: `strands.gd` has six stories in three parts that come back days later. `nights.gd` gives the common nights several versions and always a third answer; `COUNT` says how many. A new answer must use a thing that is still in the game (`gear.REMOVED`).
- v0.98: `last_page.gd` is the last page of a run. `unlocks.gd` holds what one road leaves for the next (nothing that makes it easier to stay alive), with three difficulties and 14 odd achievements in `runs.gd`.
- v0.98: at most four buttons and about 27 words on a card. `survival.brief()` keeps the morning short and puts the rest in the diary, `evening.hook()` ends the evening with one loose end. "High contrast" is in Settings.
- v0.98: text in the houses lies on paper or black tape (`paper_label.gd`), never straight on the picture.
- v0.98: the passenger stands by a lit campfire (`outdoor_stop.company_at_fire()`).
- v0.97: `tales.gd` has four stories over several nights, `calm.gd` four moments when nothing is wrong, `room_light.gd` the light that follows the day. Frights wait for what you do and never come twice in a run (`jumpscares.gd`, `director.gd`).
- v0.97: new clips for animals, passengers and the undead, and one that crawls in the dark.
- Tests: `review/v97_*.gd`, `review/v98_strands.gd`, `v98_nights.gd` (`PART=1/3`), `v98_pages.gd`, `v98_road.gd` (a drive looked at every second), `v98_stations.gd`, `v98_fire.gd`, `v98_play.gd` (a bot that plays whole days on the real screen), `v91_screens.gd` (word and button counts), `v98_film.gd`.
- v0.96: `talents.gd` holds everything a passenger can do for you: one ability each without a downside, how many days between, three possible gifts (`gift()`, 80 in 100), the item held out at night (`hold_out()`, usually right, Vince always) and the first talk. The nine painted passengers can't knock any more: only people with a 3D figure do.
- v0.96: no wounds at the door. Four signs instead (`people.SIGNS`: breath, arm, light, sway; played by `door_guest.gd`). Two of them mean something in this run (`story.tells`), and the phone, the news and the road signs teach which (`signs.TELLS`).
- v0.96: `cast_3d.hold_out()` puts a thing in the passenger's hand and bends the arm to it (`arms.gd`, two-bone reach). `person.pose = "hold"` holds one arm with the other hand.
- v0.96: call `pov.begin()` before you set `h.animation_busy`: it puts back what it found when it ends.
- Codex could paint: a piece of raw meat (drawn in code now, `cast_3d.cut_of_meat()`).
- Tests: `review/v96_people.gd` (pool, gifts, signs, nights), `review/v96_free.gd` (every ability gives the camper back), `review/v96_views.gd` (pictures), `review/v96_film.gd`.
- v0.95: `stalker.gd` is the head of every zombie in every house: doze, listen, investigate, chase, search, wary. It only knows what it saw or heard. `notice` has to fill up before it sees you, and on the way there it gives a sign (raises or turns its head, draws a breath). The house answers its questions (`clear_sight`, `light_at`, `floor_at`, `taken_ways`).
- v0.95: `house_doors.gd`: doors you can shut. A shut door blocks sight and sound; one that hunts you breaks it down in six blows, and every blow shows. Hiding places (`hiding_place()`): cupboards and under beds. Ctrl sneaks, Q throws what you hold and makes a noise there.
- v0.95: `house_dress.gd` furnishes the rooms, gives each house its own wallpaper and one of six stories about who lived there, and puts the photos, the height marks and Cal's things in your own house. Keep the middle third of every wall free: doors and windows go there.
- v0.95: the fourteen undead have hands with ten joints each, and new clips: Doze, Sit, Rise, Listen, Scratch, Slap (`asset_pipeline/proposals/v87_undead`). Against glass or wood use `press_reach()` first: it makes `bang()` slap instead of hammer, so nothing goes through the pane.
- Tests: `review/v95_paths.gd` (hundreds of walks through rolled houses, and a bot that loots), `review/v95_dead.gd` (sign, rise, scratch, door), `review/v95_house.gd` (pictures of every room), `review/v95_film.gd`.
- v0.94: the camps have real ground (`terrain.gd`: height, paths, mud, leaves, shore; `stand()` gives the height, `wet()` the water) and six kinds: lake, creek (`mountains`), farm (`house`), woods, `roadside`, `campground` (`camps_more.gd`). The camper stands in the camp and is seen from almost everywhere. You stand a few steps out from the door (`outdoor_stop.CAMP_EYE`) and walk between at most four spots in one movement (`way()` goes round logs and fire, `in_the_way()` lists them).
- v0.94: `chores.gd` plays every job as a scene: the thing comes forward, the work is done, you see the result, the thing goes back. Hold Space or the mouse to hurry; "Shorter scenes" in Settings. `keep()` marks things that must stay in the picture. Headless tests skip the scenes unless `STILL_HERE_CHORES=1`.
- v0.94: sticks (`survival.sticks`, max 4) light a stove or a fire, firewood keeps it going. Sticks need no tool.
- v0.94: what comes out of the trees walks round the fire and stops a few steps from where you stand, and the view turns towards it (`face_it`). In winter the lake is ice.
- Codex could paint: a farm sign, a camp sign and a caravan for the campground. They are built in code now.
- Tests: `review/v94_camps.gd` (each camp, `KINDS=`, `WINTER=1`), `review/v94_chores.gd` (each scene; fails if a thing vanishes), `review/v94_threat.gd`, `review/v94_film.gd`.
- v0.93: a drive is one movement (`north_drive.gd`, `visuals_v4.ride`). You back off the parking spot (`BACK`), roll down the track (`approach_road.leaving`), pick up speed on the road (`along`), pass a sign with a name, turn in and stop. Gears (`revs`), nose dive, lean and holes in the road (`bumps`) are all driven by the speed.
- v0.93: `outlook.gd` gives every stop something on the horizon (`FAR`) and something right behind the camper (`BEHIND`), picked from the run and the stop number, so every window agrees. The thing on the horizon already shows over the road before you arrive. A dead city is the rarest (4 in 100, from day 6).
- v0.93: the peephole is a small round hole and only shows a few metres (`PEEPHOLE_SHADER`, and the murk shader in `main.gd`). The back window is dirty, half covered by the curtains and dark early (`spatial_stage.grime`).
- v0.93: fixed: `outdoor_stop.enter()` could show an empty field when the stop was new, because the windows put the camp on their own layer after you had stepped out.
- Tests: `review/v93_views.gd` (every pane at the same stop), `review/v93_film.gd` (clip).
- v0.92: the day before (`prologue.gd`). A first run starts on Thursday morning in the camper: every gauge, the stove, the leak, the phone, a neighbour, the book and the wheel are taught by doing them once. Then you drive home, pick three things off the gravel, unlock the door and switch on the television (`house_phase.gd`: phases gravel and walkin). After that the title page offers "Skip to the house" or "From the beginning". What you answered comes along in `prologue.carry`.
- v0.92: `phone.gd` is a phone that floats up (nobody holds it). Cal's texts and voicemail, and mornings two to four; it is dead on day five. `STILL_HERE_PHONE=1` uses it in tests.
- v0.92: `signs.gd` holds everything that reminds you of the goal: Cal's marks after a drive, letters (`letter.gd`), radio news. It never says what to do next. The Road map is out of the game, and no route is shown anywhere.
- v0.92: `book.gd` replaces the diary viewer: Today, Journal, People, How to, Clippings. Click a page corner, use the arrow keys, the wheel or 1 to 5. `diary.gd` only writes the text now.
- v0.92: Earl, the neighbour from the day before, comes back after day four and remembers what you answered (`survival.neighbour_again`).
- v0.92: the digit 5 in `fonts/PixelifySans.ttf` is redrawn; it read as an S.
- Codex could paint: a phone body, letter paper, polaroid frames and book tabs. All of it is drawn in code now and works without pictures.
- Tests: `review/v92_start.gd` (title to first drive; `QUICK=1`, `ANSWER=lied`, `FROM=gravel`), `review/v92_book.gd` (book, letters, phone mornings, Earl, saving).
- v0.91: fewer, clearer jobs. A day has six suns; a job costs 1, 2, 3 or 4 and the price is in its label ("· 2 daylight", which makes the suns blink). Labels never say what you could win or lose. Talking, eating, drinking and boiling are free.
- v0.91: `pace.gd` decides what comes when: `NIGHT_FROM` (first night per event), `WINTER_ONLY` (frost and hail), `JOB_FROM` (what a first-time player gets on days 2 to 6; nothing is held back after day 6 or for somebody who has lived six days before). The first two nights can't kill.
- v0.91: the camper's condition in percent (`dayjobs.condition()`), the only number on the screen. Three sizes of repair in `REPAIRS`.
- v0.91: text is on paper, choices on cardboard, night titles on tape (`ui.paper()`, `ui.tape_style()`). Six suns or the old arc: Settings, "Daylight as six suns".
- v0.91: water tablets, the storm lighter and the canteen are out (`gear.REMOVED`). A passenger's menu is split into Talk, Time together and Decide.
- Tests: `review/v91_pace.gd` (order, prices, unlocks), `v91_screens.gd` (at most four choices and about 25 words), `v91_ui.gd` (pictures), `v91_film.gd` (clip).
- v0.90: sounds have a place. `soundscape.put(kind, where, db)` plays at a name from `SPOTS` (door, curtain, rear, roof, floor, woods ...) through the bus for what is in between; `walk(from, to, steps)` walks. The 3D view needs `audio_listener_enable_3d`, or every placed sound is silent. `review/v90_sound.gd` + `--write-movie` measures it.
- v0.90: awake nights (`vigil.gd`). Look (curtain, peephole, back window), shut your eyes (Space), strike a match (M), lie still. The answer is drawn before the first sound and has nothing to do with it. `survival.lie_awake()` decides which nights; `review/v90_guess.gd` checks that nobody can learn the answers.
- v0.90: stories over several nights (`haunt.gd`). The first one counts everybody aboard: five nights, `heat` decides the ending. Saved with the run. Esc, Test nights (debug builds) starts any of them.
- v0.90: the old tells are gone: no shared flash and shriek (`jumpscares.hit(strength, what, where)`), no drone, lamp dip or cricket stop that only comes on bad nights, never the same night twice running. Setting: Fewer sudden scares.
- v0.90: closing up for the night (`evening.ritual()`).
- v0.90: `voices.gd` plays recorded mumbling in five moods for Dewey, Mortimer and Nana Pearl (`voices/`, CC BY 4.0, built by `tools/build_voices.py`); everyone else still has the old one until Agge has judged the test.
- v0.89: every 3D model is in the game and the sprites it replaces are out of it. `person.gd` (passengers anywhere), `creatures.gd` (dog, cat, fox, wolf, moose, crow), `live.gd` (a figure as a living picture, for the peephole, shadows and reflections), `door_guest.gd` (whoever stands at the door breathes, looks around, looks at their own wound), `pets.gd` (dog and cat react to every sound, to food, to a stranger, and the dog looks longer at someone who is bitten), `fauna.gd` (animals at camp that hear you and run; just before the dead come, they leave) and roaming animals along the road.
- v0.89: the old jumpscares at the rear window, in the peephole and in the blackout could never happen, because they waited for a click the night does not allow. `jumpscares.night()` now takes you there on a quiet night, when `director.gd` says so. New ways: hanging from the roof, hands with nobody behind them, someone behind you in the reflection, an eye at the lens, something inside while the lantern is out, your passenger in the aisle and on the bench at once. `odd.gd` has two new WAYS (glass, match) and a second look. Shadows on the curtain have moonlight behind them.
- v0.89: figures stop at the glass. `undead.press_reach` measures the whole clip; `review/v89_scares.gd` fails if a bone goes through the rear wall.
- v0.89: sound. `sounds/` holds real recordings (all CC0, `sounds/CREDITS.md`) in several takes, built by `tools/build_sounds.py`; `soundscape.get_sound` never plays the same take twice in a row. Still synthesised: passenger voices, music, heartbeat and a few small ones (`sounds/README.txt`).
- Still painted, because there is no model: the passengers karsten, viggo, bent, jun, inger, ejnar, preben, tove and tom; the bear, the sick deer, the antlered one, the pale woman and the pointer; the crowd in the far horde.
- Tests: `review/v89_pets.gd`, `v89_wild.gd`, `v89_door.gd`, `v89_scares.gd` (one scare at a time, pictures), `v89_night.gd` (a whole night), `v89_house.gd`, `v89_road.gd`. `allevents.gd` takes seconds with `--headless --fixed-fps 20`.
- v0.88: whoever stands over you at night looks down at you. `cast_3d.gd` Turn follows your eye up and down as well as sideways, every frame, and `odd.gd` `near` puts your eye the same distance below every face. Test with pictures: `review/v88_down.gd`. `review/allevents.gd` can run in parts (`PART=1/3`).
- v0.87: the dead in 3D. Agge's fourteen painted undead are rigged figures (`models/undead`, `undead.gd`) with eight clips, and stand in for every zombie the game shows up close: the house, raids, camp, the road, the horde behind you, the windows, the door and the peephole. Only the far crowd is still painted. Source: `asset_pipeline/proposals/v87_undead`.
- v0.87: four new passengers from the same sheets: Winnie, Smiley, Marina and Vince (`characters.gd`, `odd.gd`, `cast_3d.gd`). Each has a gift and a cost that shows overnight (`survival.strange_nights`). Tests: `review/v87_undead.gd`, `review/v87_four.gd`, `review/v84_cast.gd`.
- Codex: `art/passenger_{duck,mask,drowned,grin}.png` are photographs of the figures too. Paint over them under the same names.
- v0.86: the nights. `nightfall.gd` is rewritten: no lamp once you have lain down, moonlight with shadows through the windshield and the back window, branches, black corners, a peephole that is a small blue dot and goes dark when somebody stands there. The lantern casts real shadows and is the only warm light. `night_fx.quiet_sight` holds what you only see (window, crosses, lens, turned). The passenger who stands over you comes in three ways (`odd.gd`, WAYS). Tests: `review/v85_odd.gd` (WAY, ONLY), `review/v86_night.gd` (pictures), `review/v86_film.gd` (clip).
- v0.85: the twelve were too sweet. Each has one tone now (listed at the top of `characters.gd`): mean, creepy, mysterious, threatening, confusing or odd, and no soft heart underneath. `odd.gd` holds what they do: small deeds in the night with a small cost, worse ones when trust is low, standing in the aisle looking at you on a quiet night, and Raven's hints about the night to come. All of it asks `director.gd`. Test: `review/v85_odd.gd`.
- Twelve new passengers with a clear, classic personality each: Casey, Dewey, Lenny, Billy, Mortimer, Crystal, Nana Pearl, Brock, Hank, Raven, Tiny, Joyce. Everything they say is in `characters.gd`; a missing line falls back to the plain one.
- `voices.gd`: everyone mumbles in their own voice when they speak (`Who.VOICES`).
- Codex: `art/passenger_<figure>.png` for these twelve are photographs of the 3D figures (`asset_pipeline/proposals/v84_door/door_pictures.gd`), 224 px tall. Replace them with painted sprites under the same names whenever you like; no code needs to change.
- Tests: `review/v84_cast.gd` (texts, voices, door, bench), `review/v84_film.gd` (clip).

## What came from where
From Codex: the drive (bridge, guard rails, bends, signs, shaped cars, live side window and mirror, turning wheel, speedometer, swinging charm), the turn-in with the painted place sign, camp skies with clouds, camp variants, the farmhouse with the figure in the window, dock, animals that stand on the ground, wipers, stove and camper details, small costume details on the passengers, steam and gas flames.

From Claude: road blocks and turning back, storms you prepare for, night cutscenes, injuries, quiet days, the man walking north, conflicts and warnings, winter, radio, sound by place, access options, safe saves, the 42 held items in 3D (`models/items`, `item_anims.gd`).

Changed to fit together: road blocks sit on Codex' road (`north_drive.road_d` must match the distance in `tick`). One set of wipers: `dusk.gd` turns the blades and `ambience.gd` clears its drops with the same sweep. The soft tire and the three-point turn work with Codex' steering.

New in v0.83: Tess and her test model are gone (`review/v83_people.gd` checks it; an old saved run goes on with Dale). 

New in v0.82: Asha, Mira, Earl, Dale and Kenzie sit on the bench as 3D figures (`cast_3d.gd`, `models/cast`). (Since v0.89 a wounded passenger is a figure too, with the wound on it.)

## Tests
`review/v81_use.gd` and `v70b.gd` (held items), `v82.gd` (who sits on the bench), `trail.gd`, `rain_run.gd`, `facets.gd`, `timber_places.gd`, `signs.gd` (Codex' road and camps), `v74*.gd` to `v76*.gd` (Claude's events). Set `STILL_HERE_BLOCK=none` for tests that time the drive.

---

# Earlier: v0.73

**v0.73, 2026-12-20.** The shared start of both versions.

- Git: branch `claude/project-thread-mry7pm` (commit 8b3ebf4 and later). Once the pull request into `main` is merged, `main` holds the same version. Start new work from there.
- Godot 4.7.2, open `project.godot` in this folder. Start with `START.bat` on Windows.
- Read `CLAUDE_START_HERE.txt`, `HANDOFF.md` and `CLAUDE.md` first. All in-game text is English.

## What v0.73 added on top of v0.72
- The passenger sits further down the bench and is never hidden by the water jug (`spatial_stage.build_actors`).
- Driving (`north_drive.gd`): asphalt with white edge lines, a yellow centre line, gravel shoulders and ditches, rolling hills (`hill()` in the shader and in GDScript must match), young spruce at the ditch, light that follows the time of day. The drive starts in the lane and lasts 20 s.
- Turn-in (`approach_road.gd`): a longer run-up (8 s), a mailbox, orange reflector posts and a gravel mouth at the track, and a turn signal on the dashboard (`main` meta `blinker`).
- Passengers (`company.gd`): a tied bedroll on the table when trust is low, a keepsake when they mean to stay (`sync_things`), and a reaction to the day before you sleep (`evening_line`, used in `evening.gd`).
- Title (`title_scene.gd`, `title_screen.gd`): dusk, fog, rain with sound, a lit window, the menu written on a note.
- 3D model proposals, **not in the game yet**: `asset_pipeline/proposals/v73/` (axe, crowbar, pot, 24 L jug, camper).

## Tests
`review/v73a.gd` (passenger and table), `review/v73b.gd` (drive and turn-in), plus the older `review/v71.gd`, `v72.gd`, `v69.gd`, `v69t.gd`, `sprite_audit.gd`, `first20.gd`, `menu.gd`, `save.gd`. Run with
`godot --path . --script res://review/<name>.gd` (screenshots go to `STILL_HERE_REVIEW_DIR`).
