# Still Here - spilbar stilprøve

## Version 17

Ny, enklere brugerflade inspireret af Don't Sleep With The Fishes. Se `DESIGN_NOTES_INSPIRATION.md`.
- Øverst til venstre: hjerte (helbred), ansigt (humør) og lyn (energi). Advarsler for mad og vand dukker kun op, når det er lavt. Dagen står i et rundt mærke øverst til højre. Hold musen over et ikon for at se tallet.
- Træskiltet nederst til højre afslutter dagen. Når du kigger mod forruden (mellemrum), står der "Kør videre" på det. Lageret åbnes ved at klikke på hylderne.
- Om natten står hændelsen som kort tekst øverst med få valg. Den passive mulighed ligger som en pille med en måne nederst til venstre.
- Kighullet er et bredt fiskeøje i turkis natkameratone med en sort tekstboks, og den besøgende står tæt på døren.

## Version 16

**Besøgende ved døren.** Klik på døren for at kigge gennem kighullet. Du kan spørge, hvem personen er, spørge om bid, se nærmere eller beslutte at lukke ind eller afvise. Der er otte personer med hver sin historie, styrke og svaghed. 30 % af dem er bidt i hemmelighed. At se nærmere har en chance for at afsløre et bid: 65 % om dagen, 30 % om natten og 80 %, hvis lommelygten er tændt. Der er plads til én passager, som sidder ved bordet.

**Passageren.** Klik på passageren for at snakke (tillid), undersøge for bid (1 energi) eller bede personen gå. Passageren spiser og drikker med om natten. Lav tillid giver skænderier, og til sidst går passageren, måske med noget af dit udstyr. Et overset bid giver feber og forvandler passageren efter to nætter. Medicin kan stoppe det, hvis du opdager det i tide.

**Natten.** "Slut dagen" starter en hændelse: regn, utæt luge, noget ved døren, dyr, en stille nat, banken på døren, skænderi eller forvandling. Hvert valg viser pris og chance i procent, og hvad der ændrer chancen: hund, lanterne, humør, passagerens evner og dit udstyr. Radioen kan om dagen afsløre nattens vejr og trusler. Larm ved søgninger øger risikoen for besøg om natten.

**Humør** er et nyt behov. Katten, radioen, varm mad, lanternen og selskab hjælper. Ensomhed, kulde, sult og overfald trækker ned. Under 25 har du kun 2 energi.

**Udstyr har effekt.** Tape bruges til lugen og til at barrikadere døren. Nødtæppet bruges mod kulde. Lommelygten øger chancen for at se et bid og skræmmer dyr væk. Medicin (ny på baghylden) kurerer bid og giver helbred. Med tændstikker fra køkkenhylden kan gryden lave varm mad. Fodrer du hunden, advarer den altid om natlige trusler. Søgninger ved stop giver tilfældigt udbytte efter faste chancer.

**Nyt udseende.** Ny statuslinje med bjælker for helbred og humør og energi vist som sten. Nyt hændelseskort og en beskedlinje nederst. Kighullet har nu fiskeøje-glas, en metalkrave og en mørk dør omkring.

Den automatiske gennemgang ligger i `review/capture.gd` og gemmer 16 skærmbilleder.


## Version 14

Klik på køkkenskabene eller tryk K for et nærbillede af det samme køkken. Her kan du bruge radioen, gryden, kruset og redskaberne. Esc går tilbage. Lanternen står på det lave skab bagerst til højre. Den kan tændes fra sædet eller lagervisningen. Det koster ét sæt batterier at tænde den første gang på en spildag, og strømmen holder til næste morgen.

Start spillet med START.bat. Brug OPEN_CLAUDE.bat til at åbne Claude Code direkte i denne projektmappe. Se HANDOFF.md for projektstatus, test og næste arbejdsopgave.

## Version 13

Køkkenet har en flisevæg med skærebræt og dåseåbner. Det blå krus på køkkenbordet bruger vand direkte fra dunken. Klik på værktøjsrullen ved døren for at pakke udstyr til næste redningsskab. Værktøjet kan bruges to gange til at åbne skabet uden at skære sig på glasset. Klik igen i kabinen for at lade værktøjet blive hængende.

Stoppestedet viser serviceboden, vandtanken og redningsskabet samlet i billedet. Klik på et af stederne eller brug knapperne nederst. Valget koster 1 energi.

## Version 12

De fem pladser i reolen bruges til tape, førstehjælp, lommelygte, batterier og nødtæppe. Hundefoder står på hylden under bagvinduet. Klik på udstyret for at bruge det. L tænder eller slukker lommelygten. Et batterisæt giver tre tændinger. Når hunden får mad, kan den finde en ekstra portion ved næste søgning i en servicebod, hvor der er plads til det i køleskabet. Nødtæppet kan bruges ved taglækage.

Køleskabet har fire slags mad, der hver tæller som én portion. Klik på en bestemt vare for at spise den. Klik på bakspejlet fra førerpladsen eller direkte på bagvinduet for at se ud bagtil.

## Version 11

Start med START.bat, eller åbn project.godot i Godot. Brug mellemrum til at vende mod forruden, hold højre museknap for at kigge rundt, og tryk Esc for at gå tilbage fra et nærbillede. Genstande og gennemkig lyser, når du peger på dem.

Mad ligger i køleskabet. Vanddunken oven på køleskabet rummer 24 liter og viser fyldestand. Gryden står i køkkenet, radioen står ved enden af køkkenbordet, og spanden står på gulvet ved døren. På baghylderne kan du klikke på førstehjælp, tape og lommelygte. Udstyrets pladser blandes ved starten af et nyt spil.

Klik på døren for at se den besøgende gennem kighullet. Klik på bagvinduet for at se ud. Kighullet, forruden, bagudsigten og hunden bruger nye billeder. Spillerens krop, hænder og arme vises ikke i førerpladsen eller under de natlige handlinger.

## Version 9

Start med START.bat, eller åbn project.godot. Kabine, lager, køleskab, vej og stoppested vises gennem det samme kamera i 3D. Forsyningerne bruger billeder på flader, som står i rummet og påvirkes af lys og dybde. Klik på hylder, dør og genstande, hold højre museknap for at kigge, og brug mellemrum til at vende mod forruden. Slut dagen for at prøve regnscenen og taglugen. Begge sekvenser afspilles med det eksisterende kamera og de samme genstande som under spil.

## Version 8

Lageret har 12 klikbare pladser, og lagertallene følger det, spilleren bruger og finder. Kørsel og gennemsøgning koster hver én energi. Ved et stop kan spilleren vælge mellem mad, vand og udstyr. Når dagen slutter, kan regn eller en utæt tagluge kræve et valg. Korte scener ved døren og førersædet bruger egne billeder, bevægelse og lyde.

## Version 7

Start med START.bat på denne computer, eller åbn project.godot i Godot. Spillet viser fire illustrerede miljøer med separate lag til figurer og forsyninger. Klik på kighullet, køleskabet eller tingene i kabinen. Mellemrum vender frem mod vejen, højre museknap giver et lille kig til siderne, og Esc går tilbage fra kighullet og køleskabet.

## Version 6 - tidligere

Visuel retning er nu 2.5D. Kabinen er kortere, opbevaring er aabne hylder taettere paa kameraet, de store overskabe er fjernet, og varer paa baghylderne er stoerre. Passageren, hunden og katten er tydelige, haandtegnede 2D-figurer. Forruden og kighullet bruger lagdelte, illustrerede baggrunde, og den besoegende vises i et bredere udsnit. Gardinerne er bygget som stofpaneler med folder, skinne og baand.

Version 6 aendrer kun stilproeven. Den er endnu ikke afproevet i Godot efter denne visuelle revision.

## Version 5 - tidligere

Klikbare objekter får en varm lys kontur, når musen peger på dem. Konturen følger modellens geometri; tomme interaktionsområder får en tynd kant. Knapper i brugerfladen blokerer musevalg af ting bagved.

Pixeludtrykket er genindført med skarp teksturfiltrering og lavere intern opløsning. Figurerne har facetteret 3D-geometri med grove overflader, og menneskernes ansigter er originale pixelmalede portrætter på volumetriske hoveder. Dette er fortsat en foreløbig stilmæssig iteration, ikke en kopi af referencefigurerne.

Bagvinduet er frit igen. Hylderne står i to grupper på hver side og holder den centrale sigtelinje fri. Kighullet har et tættere portræt af den besøgende, blød mørk vignette, begrænset farvetoning og let linseforvrængning frem for den tidligere hårde metalring. Talevalgene fungerer som før.

Ingen nye tests er kørt efter brugerens ønske om selv at teste. Afsnit om version 3 og 4 herunder er historik, ikke en beskrivelse af alle aktuelle funktioner.

## Version 4

Brug Mellemrum til at vende udsynet mellem camper og forrude. Kør en strækning starter en kort automatisk kørselsanimation med fysisk 3D-landskab, vejstriber, vejtræer, motorlyd og let kamerabevægelse. Sov i sædet drejer udsynet fremad, sænker og vipper kameraet, lukker billedet ned og går til en ny morgen. Disse er demonstrationssekvenser uden det endelige energiforbrug, brændstofsystem eller natlige hændelsesforløb.

Passager, hund og kat er nu sammensatte 3D-modeller frem for sprites. Scenen vises med en højere intern opløsning og forbedret teksturfiltrering. En besøgende i kighulsvisningen kan svare på to spørgsmål, mens døren forbliver lukket. Der er endnu ikke et færdigt passagerrekrutterings- eller smittesystem.

Dørvinduet er fjernet og kighullet flyttet højere op. Udsynet gennem det er bredere. Udenfor er der fysisk 3D-geometri frem for en tegnet baggrund. Bagvæggen har brede hylder med tydelige pladsholderforsyninger. Disse visuelle bagvægslagergenstande er endnu ikke koblet til hele inventaret. Køleskabet er under bordhøjde, og vanddunken står på det. Køleskabet åbnes stadig som en separat nærscene.

Denne version afleveres til brugerens egen afprøvning. Ingen yderligere manuel gennemgang er foretaget efter den seneste anmodning om selv at teste.

Start med START.bat på denne computer. Alternativt åbnes project.godot i Godot 4.7.2 eller nyere, og projektet køres med F6/F5.

Klik på ressourcer, passager og dyr. Hold højre museknap og bevæg musen for at kigge. Mellemrum drejer udsynet 180 grader mellem beboelsesdelen og forruden, uden at kameraet forlader førersædet. N skifter dag/nat. R starter en lille regnhændelse. F12 gemmer et billede i projektmappen.

Version 3 har plisserede gardiner, et mere detaljeret plankegulv, flere opbevaringshylder og et lavere køleskab. Køleskabets faste front vender mod højre væg/midtergangen. Klik det for at skifte til en separat indvendig scene, hvor du kan spise. Der er ingen svingende låge, der kan ramme hylderne. Esc eller Tilbage vender tilbage til præcis samme udsyn som før.

Døren på højre side har et klikbart kighul. Hele døren kan også klikkes for at kigge ud. Det viser en afgrænset udendørs nærscene med cirkulær maske. Det er ikke en frit udforskelig lejr. Mellemrum vender udsynet mod et forbedret instrumentbræt og et tegnet vejlandskab med mere dybde, vejpæle, skilt og et efterladt køretøj. Vejen er foreløbig stillestående; kørselssystem og kørselsanimation er ikke implementeret.

Klik vanddunken for at drikke; målevinduet ændrer sig med vandmængden. Knappen Sov i sædet går til næste dag. Passageren og dyrene er originale SVG-figurer.

Denne prøve indeholder et ægte lille 3D-rum, flade originale figurer, håndkodede SVG-illustrationer, grove genererede teksturer, klikbare genstande, enkel lyd, dag/nat og en animeret genstandshandling. Den anvender ingen genererede konceptbilleder som baggrund og ingen importerede modeller.

Det er en visuel og interaktiv prototype. Mad/vand-tal er demonstrationsværdier. Hordelogik, infektion, hele økonomien, ekspeditioner, slutninger og husets indsamling er ikke implementeret. Regnhændelsen er bevidst deterministisk og viser samlet vand uden rensningssystem.

Ældre skærmbilleder fra version 3 viser ikke den nye version 4. Historiske verifikationsfunktioner for version 2 og 3 svarer ikke længere til alle de nye kamerasekvenser.

## v19 (Claude)

- Needs: hunger and thirst are now personal 0-100 meters. They drop overnight and with every action. Eat from the fridge, drink from the jug or canteen, or cook a hot meal. Starving or dehydrated costs health; being hungry, thirsty, hurt or low costs morning energy; being well fed and rested gives a 4th energy. Rest heals when fed and watered.
- Scale: the cabin is ~1.3x real size, and props now follow that (24 L jug, radio, bucket, pot, cat, the seated passenger).
- Peephole: visitors stand right at the door, head and chest in the lens; their lines type out and they lean in while talking.
- New sprites placed in natural spots: kitchen shelves (water and fire things), the rear top shelf, the left wall shelves (personal finds), and plants, rocks, goods and car parts at the stop. Each cabin item has a hover target and a short description.

## v21 (Claude)

- Looking around: move the mouse to the screen edges (or A/D, arrow keys) to turn your head. Click a place to look closer; right-click or Esc goes back. Keys 1-8: rear shelves, kitchen, peephole, left shelf, right shelf, passenger, rear window, roof hatch. Space faces the windshield. Views glide in and out.
- Placement: jug back on the fridge, table flush with the fridge top, tool roll on the end of the counter above the bucket, cutting board flat on the tiles, pot as the saucepan sprite, cat and dog moved so nothing clips, bigger radio, new wall shelf on the right with car parts, a low cabinet under the rear window.
- Looks: glass, sill, reveal and curtains on the rear window with the view set further back; new rug, worktop and ceiling textures (textures.gd); warmer, more saturated curtains and sofa; dome lamp with a glowing lens and the light right under it; open roof hatch shows treetops.
- review/views.gd captures every look-closer view.

## v22 (Claude)

- Fridge turned so its door faces the seat; one tabletop runs over it. Rear-window curtains hang over the glass and slide aside when you look out. Open shelves under the window and a bottom board on the rear shelves, with rope, filters, saw, flares and more. Bigger radio and mug, pot on a burner, cat cropped to its visible pixels so it rests on the shelf. Keys on a hook by the cab.

## v23 (Claude)
- Table leg centred under the free part of the tabletop, with a foot plate.
- Cat and dog sit a little lower and have darker contact shadows.
- Rear-window curtains now hang inside the frame and slide aside within it.
- Splashback tiles line up with the worktop; the sink is a real recessed basin with a drain; faucet moved over it.
- Prop sizes differentiated (small items smaller, dog food and lantern bigger).
- Sofa in mustard corduroy (textures.upholstery) so it no longer matches the red curtains.
- New wood stove on a tiled plinth in the rear right corner. "Light the stove" costs 1 match once a day: mood +8 now, mood +2 and +3 extra healing overnight.
- Cab: dark vinyl dashboard, subtle windshield glass, thicker frame, sun visors with a map, side windows, passenger seat with backrest, compass on the dash, carved bird hanging from the mirror.

## v24 (Claude)
- Sofa upholstery is a calm plain mustard wool.
- Fixed the groove beside the sink; splashback tiles now run from the rear wall to the end of the worktop.
- Cutting board leans on the worktop against the tiles instead of hanging.
- Table leg moved forward so it reads as centred under the free tabletop.
- Cab: real side window in the right door (opening, rubber seal, door card, armrest, crank), rounded rear-view mirror on a roof mount, hooded gauge pod with speedo/fuel/temp and warning lights, three-spoke wheel with horn pad and stalks, bonnet visible through the windshield, defroster grille, speaker grilles, switch row with hazard button, grab handles, gear lever and handbrake, pocket knife/goggles on the dash and a letter tucked in the visor.

## v25 (Claude)
- Sofa keeps its shape but uses the woven fabric texture, tinted mustard.
- Clicking the side door now asks: look through the peephole, or open the door (the door swings open and you look outside). The peephole lens itself still opens the peephole directly.
- Hover highlights: the storage shelf highlights both the tall shelving and the low shelves, the wood stove has its own close view, and the kitchen highlights the worktop instead of the cupboards.
- New opening, house_phase.gd: 15 seconds to look around a small house (hall, living room, kitchen, bathroom, bedroom, utility room), then 100 seconds to carry supplies out to the camper. Two hands; big things (water bottles, dog food) need both. Stand in the yellow LOAD HERE area in front of the camper door and press E to stow what you hold; F there drives away early. When time runs out you leave and keep what is in the camper; what you still hold is lost. Starting supplies are now what you carried out (plus 1 food, 2 L water, 1 match).
- The opening only runs when the game is started normally (not from review scripts). Start with `-- --skip-intro` to skip it.

## v26: the house, the garage and an empty camper

- Mouse look in the house is read in `_input`, so it always turns the head. Click recaptures the mouse; Esc releases it.
- Three hand slots, shown as a bar at the bottom. The water can and dog food take two slots, the cat takes two.
- Only existing sprites are used in the house. Every item sits on a measured surface (table, shelf, counter, bench) instead of floating.
- Doorways are 1.1 m and kept clear; the TV unit no longer blocks the bedroom door.
- The camper starts empty. Food, water, matches, gear, decor, the radio, lantern, tool roll, flashlight, dog and cat appear only if you load them (`main.apply_intro`). Without the dog there are no dog warnings; without the cat no cat lines.
- The house is rebuilt: per-room wallpaper and tiles, door frames, skirting, windows with a view and curtains, sofa with cushions, bookshelf, kitchen with cabinets and fridge, bathroom with tub, bedroom with wardrobe, utility room with washer.
- A garage on the east side with a workbench, pegboard, shelves, tyres and car parts.
- Outside: pitched roof, chimney, porch, a fenced plot with a closed gate, hedges, a road with streetlights, an abandoned car, neighbouring houses and woods.

## v27: polishing the opening

- The porch no longer blocks the front door; you can run straight out with full hands.
- 45 seconds to pack (after 15 seconds to look).
- A red "NO MORE SPACE" warning and red slot borders when your hands are full. Q drops the last thing you picked up.
- Forgiving aim: the nearest item close to the centre of view is selected, so small things are easy to grab.
- Small items are drawn larger so they read at a glance.
- The camper is truly empty: the water jug, pot, bucket, mug and cutting board now wait in the house too. Rain can only be caught if you brought the bucket or the pot.
- Plank floors, painted cabinets and doors, open interior doors and sunlight with shadows outside.

## v28: night, fewer things, items that catch the eye

- 15 seconds to look, 60 seconds to pack.
- The dog is picked up like the cat (two slots).
- The house holds only basic things: food, two water cans, matches, pot, bucket, flashlight, batteries, tape, radio, blanket, medicine, bandages, dog food, tool roll, the dog and the cat.
- Every item twinkles and pulses gently and is lit on its own, so you can tell what can be taken.
- It is night outside: moonlight, dark windows, warm lamps inside, streetlights, porch and camper lights.
- Camper: the table no longer pokes through the sofa, and the worktop overhangs the front end of the counter.

## v29: the zombie

- 15 seconds to look, then the back door in the utility room swings open and a zombie walks in. It is slow, but it follows you through the house and the yard (grid path-finding around walls and furniture). If it reaches you, you die at once and the opening starts over.
- 100 seconds to pack, and you move faster (walk 3.9, run 6.0 m/s).
- Things outside worth the risk: a pallet behind the garage, a bin next to the camper, a crate and a water can at the shed.
- A new camper model: van cab with bonnet, sloping windscreen, grille and lights, luton over the cab, framed windows with blinds, stripes, awning, hatches, dual rear wheels, ladder, spare wheel, roof vents and solar panel.
- The house ceiling no longer flickers (it shared a plane with the roof).

## v34: scarier house, item animations, nights you can see

- `house_scare.gd`: a real window next to the utility-room back door. During the 15 s look phase the zombie stands outside it and bangs on the glass, faster and faster; blood smears and cracks appear. House lamps are dimmer and warmer, two of them buzz, and while packing and being chased the lights flicker and black out more often the closer the zombie gets.
- `item_anims.gd`: flashlight stutters on and sweeps, matches/lighter/fire steel flare at the stove or pot, the pot steams, bandages and medicine pulse a red vignette with a heartbeat, the dog hops, the cat purrs, the radio glows, taping the door leaves metal strips until morning, and getting hurt shakes the camera. The rain bucket already goes out of the door.
- `night_fx.gd`: night events are shown in the cabin: shadows walking past the left curtains (walkers, thief, wolf, animals), a face rising in the rear window (curtains slide open), thumps and dust on the roof, headlights sweeping the cabin, power cuts, muzzle flashes and storm lightning.

## v33: something to do with every point of energy

- No percentages on the choice buttons or in the texts. The game still rolls the odds; the tooltip only says what helps or hurts.
- Small items in the camper are bigger and easier to read. Each view has a minimum item size, and the medical things (splint, tourniquet, rehydration salts, inhaler) now sit on a new bottom board of the right wall shelf, with the solar charger up top.
- In the house you can pick up items low in shelves and on top of tall furniture. The aim assist gives each item its own sight line, so a shelf board in front no longer blocks it, but walls still do. All 75 house items can now be reached.
- Daily energy uses, inspired by Don't Sleep With The Fishes:
  - At the stop: fish at the lake (1 energy, again and again, with or without bait; raw meat, a rare sunken backpack, and the odd thing in the reeds), or go deep into the forest (all energy, at least 2; big finds, new gear, a locked box, or a bad run-in).
  - The tool roll: work on the camper (1 energy, or 2 with the patch kit). Every drive wears it down. A worn camper can stall on the road and costs energy, and at 100 it won't start. You can also reinforce the door for the night (1 energy and a roll of tape).
  - The locked box (olive steel case on the floor): pry it open (1 energy, with a chance to fail) or take your time (2 energy, always works).
  - The passenger: spend the afternoon together (1 energy, once a day; trust and mood, sometimes a slip of the sleeve or a small gift).
  - The roof hatch: keep watch (1 energy; a hint about the night, a better next stop, and someone on watch tonight).
- The windshield always opens the stop view; drive with the DRIVE ON sign.
- The people are North American now: Walt (trapper), Tess (mechanic), Marcus (guard), Earl (farmer), Doris (pharmacist), Frank (butcher), Ellis (scholar), Gus (carpenter) and Ruth (painter) join Asha, Jun and Mira. Their stories happen around Duluth, Lake Superior, Bemidji, Thunder Bay, Brainerd, Hibbing, Ely, Grand Rapids, Grand Marais, Minneapolis and Chicago. Spelling is American (tire, liter, meter).
- A new zombie model (zombie_model.gd): a narrower skull with brow, sunken eyes, cheekbones, a missing nose tip, bared teeth and a hanging jaw; a tapered chest, neck tendons, clawed hands with knuckles, boots with soles and laces, a bite on the forearm. The worker wears a plaid flannel shirt, jeans and a canvas jacket; the patient a printed gown with ECG pads and a wristband; the hiker a shell jacket, a pack with straps and a beanie. It is still angular, with pixel textures for skin, cloth, plaid and denim.

## v32: on the road, more nights, more tools, livelier house

- The new characters no longer have a dark outline: the edge pixels from the sheet background are stripped.
- 10 road events while you drive to the next stop (roadblock, hitchhiker, a herd crossing, a crashed supply truck, a pharmacy detour, an orchard, a broken bridge, a lake for fishing, a burning farm, a stray dog you can adopt).
- 7 more night events: something on the roof, smoke from a fire, gunshots, a dog barking (adopt it), the lights die, something under the camper, a hand at the window.
- 7 new tools with real uses, also in the house: solar charger (batteries), disposable camera (a flash that scares wolves, boars and walkers, or a photo for mood), splint (+15 health), tourniquet kit (softens one heavy injury automatically), water test strips (safer stream water), waterproof tinder (the fire steel always lights), inhaler (smoke).
- Items change the odds in specific events: the whistle lures walkers away, the hand saw or tool roll lets you fight at the door, the map and compass find routes, binoculars make searches safer, rope tows, and so on.
- House details: cushions and a blanket on the sofa, a wall clock, shoes and umbrellas in the hall, a shower curtain, taps and a toilet seat in the bathroom, a chair with clothes in the bedroom, a laundry line, water heater, mop and broom in the utility room, real tools on the pegboard, a bicycle, a lawnmower and paint tins in the garage.
- The zombie comes in three kinds (farm worker, hospital patient, hiker with a rucksack), with sloped shoulders and long, clawed fingers.

## v31: nights full of choices, four new passengers, everything has a use

- 20 new night events, each with odds that are not 50/50 and a rare (<5%) twist: a wolf (throw food: about 76% it leaves, otherwise it bites; ~4% it brings you something back), cold snaps, rats, headlights on the road, a voice in the woods, storm, wild boar (you can try to hunt it), a deer, a face at the rear window, a clear sky, sleepless nights, a voice on the radio, something under the camper, hail, fog, an owl, an abandoned car, and passenger nights (nightmare, fridge thief, confession).
- 11 morning events in the camper: the snare, a trader on a cargo bike (several trades), a wandering passenger, mushrooms (some are poisonous), a stream (filter or boil it), a flat tyre, a fallen tree, frost, a note on the windscreen, wolf tracks, and the dog bringing something back.
- New states: raw meat (cook it in the pot with a flame; the cutting board, pocketknife and the butcher make it go further; it spoils), wounds (clean with a bandage, antiseptic, medicine, soap or the sewing kit, or they fester), stomach sickness (medicine or rehydration salts), firewood (hand saw; the stove burns all night).
- Every item has a job. Bucket and pot catch rain and scare animals, the pot cooks meat and boils stream water, rope ties the door and the bucket down, binoculars and the map improve the next stop, the walkie-talkie calls traders, the cassette player and notebook lift your mood, the fire steel and storm lighter replace matches, the flare scatters anything once, and more. 30 new pickups in the house (living room, hall, kitchen, bathroom, bedroom, utility room and garage).
- Four new passengers from Agge's character sheets: Preben the butcher, Viggo the museum scholar, Ejnar the carpenter and Tove the painter. They sit in a pose that shows how they feel (content, sad, arms crossed), and visitors with crossed arms at the door are more often hiding a bite.
- Talking is deeper: up to three topics a day (how they are, their story in three parts that opens with trust, what they need, are they hiding something, share a meal, make tea), requests that expire, gifts (a rare carved bird gives +5% to every chance), and one help action per passenger per day.
- The zombie wears a torn open jacket, is balding, has a torn cheek, one ear and a bare foot; it turns its head to you, reaches with both arms when close, stumbles now and then, lunges at the end, and groans (generated sound, no files).

## v30: a sharper zombie, no dead ends, more to find

- The zombie is rebuilt from hard-edged blocks with pixel textures: hunched, torn shirt, exposed ribs, one bare shin, a hanging jaw. Hips, knees, shoulders and elbows are jointed; it limps and drags with choppy 12 fps poses. It is slower (1.15 m/s) and faces where it walks.
- No dead ends: a new doorway joins the bedroom and the bathroom, so every room is on a loop (hall, living room, bedroom, bathroom; hall, kitchen, utility, yard). The yard runs all the way round the house.
- More useful things: jam, two canteens (water), a first aid pouch (bandages), antiseptic (medicine), extra matches, a blanket, batteries and tape, and a garden table on the lawn.
