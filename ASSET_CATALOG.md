# Sprite Catalog v15

All files are separate PNG images in `art/`. The 40 new sprites have transparent backgrounds. Use them as `Sprite3D` textures in the game or as regular 2D textures. Names are stable asset IDs.

## Survival props (16)

- `art/peaches_jar.png`
- `art/sardine_tin.png`
- `art/ration_pouch.png`
- `art/matches.png`
- `art/canteen.png`
- `art/enamel_bowl.png`
- `art/folded_map.png`
- `art/compass.png`
- `art/bandage_roll.png`
- `art/medicine_bottle.png`
- `art/walkie_talkie.png`
- `art/wool_socks.png`
- `art/pocketknife.png`
- `art/snare_trap.png`
- `art/yellow_rope.png`
- `art/keyring.png`

## Nature and environment (16)

- `art/spruce.png`
- `art/birch.png`
- `art/oak_sapling.png`
- `art/fallen_moss_log.png`
- `art/pine_boughs.png`
- `art/brown_mushrooms.png`
- `art/amanita_mushrooms.png`
- `art/fern.png`
- `art/gray_rock.png`
- `art/mossy_rock.png`
- `art/branch_pile.png`
- `art/dry_grass.png`
- `art/puddle.png`
- `art/reeds.png`
- `art/white_flowers.png`
- `art/pinecone.png`

## Passenger cutouts (8)

Full-body, static character sprites intended to layer over a background, including the peephole scene.

- `art/passenger_mira.png`
- `art/passenger_older_man.png`
- `art/passenger_asha.png`
- `art/passenger_burgundy.png`
- `art/passenger_jun.png`
- `art/passenger_braids.png`
- `art/passenger_beanie.png`
- `art/passenger_older_woman.png`

## Integration notes

- The passenger sprites can be placed as a separate transparent overlay above a background plate. No animation is required.
- Nature sprites can be placed in roadside scenes, forest clearings, campsites, or as small environmental loot.
- Survival props can be assigned to inventory or storage views. Keep food in the refrigerator, water in the 24 L jug, and kitchen tools in the kitchen. Use rear shelves for general supplies such as first aid and tape.
- Preserve transparency and nearest-neighbor filtering for the pixel-art look.
- Add a collision hotspot sized to the visible object when placing a clickable sprite in the 3D cabin.
- Existing project sprites are also in `art/`; these 40 files are the new additions for v15.

## Monsters (v36, from Agge)

Static sprites used by the monster nights in `monsters.gd`. They are shown outside the rear window or as shadows on the left curtains.

- `art/monster_deer.png`: infected buck with white eyes (rear window)
- `art/monster_wolf.png`: infected wolf (curtain shadow, digging)
- `art/monster_bear.png`: infected bear (curtain shadow, camper rocks)
- `art/monster_antlered.png`: tall antlered thing with a deer skull (three-night chain)
- `art/monster_pale_woman.png` and `art/monster_pale_woman_point.png`: translucent pale woman (rear window, returns later)
- `art/monster_pointer.png`: dead man in flannel pointing (calls the horde)
