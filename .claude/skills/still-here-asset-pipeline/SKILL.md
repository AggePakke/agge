---
name: still-here-asset-pipeline
description: Make 3D models, rigs, animations, renders and pixel-art sprites or sprite sheets for Still Here with the free CPU pipeline (Sculta, Hullyeah, Jolteon, BoneDry, RootCause, Blender bpy, Godot). Use for any new prop, creature, camper part, environment piece, lighting plate or sprite.
---

# Still Here asset pipeline

The full reference is `asset_pipeline/README.md`. Read sections 2 (tool choice), 5 (validation and known bugs) and 6 (Godot) before starting.

## 0. Make sure the tools exist (the cloud container is wiped between sessions)
```bash
export PATH=/opt/assetpipe/bin:$PATH BLENDER_EXECUTABLE=/opt/assetpipe/bin/blender
bash asset_pipeline/install/smoke_test.sh || bash asset_pipeline/install/install.sh   # ~5 min, CPU only
```
On the user's Windows PC nothing is installed. Run the pipeline in the cloud container and deliver the files.

## 1. Pick the route
- Hard-surface prop, camper part or furniture: **Sculta** script (`sculta spec` first, ~500 tokens) → **Hullyeah** `weld | fix_normals | uv_pack | lod(0.5,0.25) | decompose` → sprite or glb.
- Organic animal or person: **Blender** `bl_util.creature()` joint graph → `armature_from_graph` → `bind` → `key_loop` → `bake_basecolor` → `export_glb`. Template: `asset_pipeline/demo/dog/build_dog.py`.
- Rocks, terrain, trees: **RootCause** (`rootcause spec`) → Hullyeah `decimate | uv_pack | bake_maps(res=512)`. For dense forests use `bl_util.stylized_conifer()`.
- Hinged or moving mechanics (doors, lids, hatch): Sculta multi-part `--scene` → **BoneDry** `rig_from_parts | joint(type="hinge") | animate | actuate` → `.godot.glb`.
- Lookdev still: **Jolteon** (`--no-strict`). Full lit scene: Blender Cycles (template `demo/campsite/build_campsite.py`).
- Sculpting, remeshing, UV reports, reference images, humanoid rig template: claude-blender MCP via `cbi_headless_host.py` (README section 3).

## 2. Make it look like Still Here
```bash
PY=/opt/assetpipe/venv/bin/python; S=asset_pipeline/scripts
$PY $S/render_sprite.py -- --in x.glb --out x.png --size 128 --light cabin            # one sprite
$PY $S/render_sprite.py -- --in x.glb --out x_turn.png --size 64 --angles 8           # turnaround sheet
$PY $S/render_sprite.py -- --in dog.glb --out walk.png --size 96 --frames 8 --az 0    # animation sheet + .atlas.json
python3 $S/pixelize.py render.png plate.png --scale 0.5 --extra '#ffd27a,#ff9a3c'      # backgrounds
```
Palettes come from the game's own art (`asset_pipeline/palettes`). Light presets: `cabin`, `day`, `dusk`, `night`, `moon`.

## 3. Check before delivering (always)
1. Geometry: `WT=ok NM=0`, Hullyeah `uv: overlap=0`; read the quad PNG.
2. Look: upscale the sprite ×3 (nearest) next to a neighbouring sprite from `art/`. Fix proportions, colour and readability.
3. Motion: 8-frame sheet shows real limb swing. The clip is one exact cycle named `*-loop`.
4. Godot: copy into `asset_pipeline/demo/godot_import_test/assets/`, then run
   `godot --headless --path <test> --import` and `xvfb-run -a godot --path <test> --rendering-driver opengl3 --script verify.gd`. Read `verify_shot.png`.
5. Check the bug table in README section 5 again (bone shapes in bounds, sRGB colours, bone roll, white procedural materials, Sculta rotated-part transform).

## 4. Rules
- Keep tool installs in `/opt/assetpipe`. Work files go outside the game. Only finished, approved assets go into `art/` or `res://`.
- Do not replace existing art or change gameplay unless the user asks. Every new object needs a home and a use (CLAUDE.md).
- Never show player hands, arms or a body.
- Licences: outputs from all installed tools are free for commercial use. Do not use Hunyuan3D (licence excludes the EU), and check nvdiffrast's non-commercial licence before using TRELLIS.2. Poly Haven assets are CC0.
- Prefer the CLI and scripts over long MCP sessions (fewer tokens). Batch a whole part into one Sculta script.
