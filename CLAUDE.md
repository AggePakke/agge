# Still Here

This is the existing, playable Godot 4.7.2 project Still Here v15. The project root is this directory and contains `project.godot`, `main.gd`, `spatial_stage.gd`, `visuals_v4.gd`, and `interaction_visuals.gd`. Start with `CLAUDE_START_HERE.txt`, then read `HANDOFF.md`, `GAME_DESIGN_VISION.md`, and `ASSET_CATALOG.md`. The vision document describes the intended final game; the handoff documents what currently exists. Keep all code changes in this project folder. Do not make a new project or search for another copy. Communicate with the user in Danish.

- This is an original first-person 2.5D survival game. Keep the low-resolution render, 3D interior, real depth and world-anchored sprites. The windshield, rear view and peephole use illustrated plates. The visitor is a separate, static sprite. Preserve these deliberate choices and keep the player's body, hands and arms out of the picture.
- Keep physical ownership clear. Food goes in the fridge, water in the 24 L jug, kitchen tools in the kitchen, equipment on the rear shelves, the radio on the worktop by the door and the bucket on the floor. Keep the left curtains fully opaque, the right kitchen wall solid and the rear window accessible.
- The three cupboards above the kitchen worktop are intentionally open display shelves with six sprites. Keep them open. The rear wall under the window has useful storage too.
- The sprite library now includes 16 survival props, 16 nature props and eight passengers. See ASSET_CATALOG.md for filenames and suggested use. Add sprites in world space with a collision hotspot that fits the visible silhouette.
- A new item should have a visible place, a correctly fitted hover target and a clear use. Keep the current camper loop playable. Use the actual camera, doors and props for sequences.
- Capture new images from the game engine. Compare the normal arrival view and the relevant close-up. The current peephole scene uses a new pixelated woodland plate and chooses among eight full-body visitor sprites. The review script does not move the desktop pointer. Keep generated caches and new review outputs out of the gameplay source.

## Asset pipeline (added 2026-12-20)

New 3D models, animations, renders and pixel sprites are made with the free CPU pipeline in `asset_pipeline/` (Sculta, Hullyeah, Jolteon, BoneDry, RootCause, Blender 5.3.1 bpy, Godot 4.7.2 import checks). Use the `still-here-asset-pipeline` skill in `.claude/skills/`, and read `asset_pipeline/README.md` for tool choice, validation and Godot export. The tools install to `/opt/assetpipe` with `bash asset_pipeline/install/install.sh`. `asset_pipeline/` has a `.gdignore`, so it is never part of the game. Generated assets are proposals: they enter `art/` or the game only when the user approves.
