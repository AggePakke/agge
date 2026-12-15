# Still Here Camper v15 | Claude Handoff

## Open the project

The complete Godot project is this folder. Its absolute path is:
`C:\Users\aggeb\OneDrive\Dokumenter\ChatGPT\Game Development\Still Here`

Do not search other folders or start from an empty project. Open this folder in Claude Code, or double-click `OPEN_CLAUDE.bat` here. The launcher changes into this exact folder and explicitly adds it to Claude Code's working directories. The game source is in the project root and its art is in `art/`.

## Start message for Claude

Continue the existing Still Here Godot project in this folder. First read `CLAUDE.md`, `GAME_DESIGN_VISION.md`, this file, and `ASSET_CATALOG.md`. The vision is the final design target; this handoff lists what is already implemented. The project is `project.godot`; the main scene and source files are in the root. Do not recreate the project or move it. Inspect the existing game before editing. Capture a baseline with `review/capture.gd`, then make the next useful improvement in the current project. Keep the low-resolution pixel-art look, fixed camera views, world-anchored sprites, and resource placement rules. Capture screenshots from Godot after changes and report the exact files changed.

## Claude v67 (2026-12-15): places instead of the kiosk

- `places.gd`: every drive arrives at a place (lake, creek under the mountains, farm, woods) with its own limited stock: dead wood, fish, game, berries, farm rooms, a rain barrel, sometimes a wreck with fuel. Jobs take from it and it never refills. Places get poorer with the days and in winter. The windshield shows the place (`set_windshield`).
- The kiosk stop is gone. Clicking the windshield (`main.open_stop`) offers: Step outside, Siphon the wreck, Go out yourself (4 of 6 daylight).
- Firewood needs a hatchet, saw or knife. The stove only lasts the night on real wood. A campfire warms you before bed and keeps animals away, but it draws walkers.
- `gear.REMOVED` lists 33 items taken out of the game. They are not in the house or the camper, and events never ask for them.
- Water always needs something to carry it in (`dayjobs.carry()`), and boiling needs the pot. The dog warns without being fed; dog food is only a bonus.
- `backdrops.gd` paints the distant mountains and forest ridges as pixel plates.
- `night_fx.focus()` turns the head toward where the night event happens. Night one is always rain.
- Tests: `review/v67.gd` (V67_OK) and `review/v67n.gd` (night screenshots).

## Current work in v16

- `survival.gd`: mood, item pipeline (`give`/`pay`/`chance`), door visitors (8 roster characters, hidden bites), one passenger (trust, traits, infection), night events shown as choice cards with visible percentages, stop loot tables, overnight upkeep.
- `ui.gd`: theme, needs panel, bottom message strip, hover tag.
- Peephole: fisheye lens shader in `visuals_v4.gd` (`PEEPHOLE_SHADER`).
- The seat at the table starts empty; the first visitor waits outside on day 1.
- `review/capture.gd` is now the v16 review (16 screenshots, prints V16_OK).

## Previous work in v15

- Three open display shelves above the kitchen worktop, with six visible item sprites.
- 16 new survival item sprites, 16 nature and environment sprites, and eight full-body passenger sprites. See `ASSET_CATALOG.md`.
- A new pixel-art forest scene for the door peephole. The passenger is a separate overlay and is selected from the passenger sprite set.
- Project screenshots are under `review/screenshots/`.

## Where the code lives

| File | Purpose |
|---|---|
| `GAME_DESIGN_VISION.md` | Focused design target for the intended finished game |
| `project.godot` | Godot project entry point |
| `main.tscn` and `main.gd` | Main scene, game state, camera, cabin geometry and interaction |
| `spatial_stage.gd` | Cabin props, storage, visitors, animals and outdoor scene |
| `visuals_v4.gd` | Driving, sleep and event sequences |
| `interaction_visuals.gd` | Hover highlighting |
| `survival.gd` | v16 survival rules, visitors, passenger, night events |
| `ui.gd` | v16 interface |
| `art/` | Runtime art and the new reusable PNG sprites |
| `ASSET_CATALOG.md` | New asset index and suggested uses |
| `review/capture.gd` | Automated gameplay capture and interaction review |
| `review/screenshots/` | v15 reference screenshots |

## Run the game

Open `project.godot` in Godot 4.7.2 and press F5, or double-click `START.bat`. The launcher imports assets before starting the game on a fresh copy.

## Review

From this directory run:

```powershell
godot --headless --editor --path . --quit
godot --path . --script res://review/capture.gd
godot --headless --path . --script res://review/capture.gd
```

The graphical review saves screenshots into `review/screenshots/` when launched from the project. Set `STILL_HERE_REVIEW_DIR` to an absolute path to choose another folder.
