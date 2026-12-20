# Still Here asset pipeline

Free, CPU-only, agent-driven pipeline for making 3D models, animations, renders and pixel-art sprites for
Still Here. The tools live outside the game in `/opt/assetpipe`. This folder holds the reproducible part:
install scripts, our own glue scripts, palettes, the Godot import script and six demo assets.
It has a `.gdignore` file, so Godot never imports anything from it.

Nothing in the game itself was changed. The demos are tests, not replacements for existing art.

## 1. What is installed (verified 2026-12-20, Ubuntu 24.04 cloud container, 4 CPU, 15 GB RAM, no GPU)

| Tool | Version / commit | How it runs here | License | Use it for |
|---|---|---|---|---|
| Sculta | 0.4.8-dev `bdf8553` | `sculta` CLI, `sculta-mcp` | GPL-3.0 (tool only, output is yours) | Precise hard-surface parts: props, camper body, furniture, tools, booleans, bevels |
| Hullyeah | 0.4.0 `da43dee` | `hullyeah` CLI, `hullyeah-mcp` | MIT / Apache-2.0 | Repair, decimate, UV pack, bake high→low, LODs, convex collision hulls, Godot `.tscn` collision |
| Jolteon | 0.1.0 `211fdc4` | `jolteon` CLI, `jolteon-mcp` | MIT | Fast CPU path-traced or realtime lookdev stills of any `.glb` |
| BoneDry | 0.2.0 `d9e3474` | `bonedry` CLI (`bonedry mcp`) | MIT | Mechanical rigs (hinges, gears, doors, lids), procedural gaits, 2D rigs, Godot `.godot.glb` |
| RootCause | `3c993c5` | `rootcause` CLI | MIT (bundled materials CC0) | Rocks, terrain, botanical trees, biomes, sky |
| Blender | 5.3.1 (official `bpy` wheel) | `/opt/assetpipe/venv/bin/python`, plus a `blender` CLI shim | GPL-3.0 (output is yours) | Organic modelling, rigging, skinning, keyframes, baking, Cycles/EEVEE renders, sprite rendering |
| Blender Agent Studio | `3f4fc0a` | Bun 1.3.5 + `BLENDER_EXECUTABLE=/opt/assetpipe/bin/blender` | MIT | 12 specialist workflow skills plus setup doctor. The doctor passes; it warns that 5.3.1 is newer than the tested 5.2 |
| Claude Blender Integration | `67b1ddb` | `cbi_headless_host.py` (addon bridge in headless bpy) + `claude-blender-mcp` | MIT | 69 MCP tools: sculpt strokes, quad remesh, UV report, bake, reference matching, rig templates, checkpoints |
| Godot | 4.7.2-stable | `godot` (`xvfb-run … --rendering-driver opengl3`) | MIT | Import checks and in-engine screenshots |
| Our glue | this folder | see below | project | Pixel sprites, palette lock, sheets, Godot post-import |

Not installed, with reasons, in section 8.

### Our glue scripts (`asset_pipeline/scripts`)
- `render_sprite.py`: any `.glb/.obj/.fbx/.blend` → Still Here style pixel sprite, turnaround sheet (`--angles 8`) or animation sheet (`--frames 8`), with an `.atlas.json`. Cycles CPU, palette lock, 1 px dark rim, weathering, light presets `cabin|day|dusk|night|moon`.
- `pixelize.py`: any render or capture → pixel plate. Box downsample, 4×4 Bayer dither and CIELAB palette snap. Ordered dither stays stable between animation frames.
- `extract_palette.py`: builds palettes from the game's own art. `palettes/still_here_props.json` (48 colours from 600+ sprites) and `palettes/still_here_plates.json` (40 colours from the road/lake/woods/dusk/night plates).
- `bl_util.py`: Blender helpers: `creature()` (organic body from a joint graph), `armature_from_graph()`, `bind()`, `key_loop()`, `procedural_mat()`, `bake_basecolor()`, `prepare_for_gltf()`, `stylized_conifer()`, `decimate()`, `export_glb()`.
- `polyhaven_fetch.py`: CC0 textures, HDRIs and models from Poly Haven. It is untested because the hosts are blocked here.
- `../godot/pipeline_post_import.gd`: Godot post-import script. It turns `UCX_*` hulls into a `StaticBody3D` with convex shapes, `*_LODn` into visibility ranges, and `*-loop` or walk/trot/idle clips into looping animations.

## 2. Which tool for which job

| Task | First choice | Then |
|---|---|---|
| Hard-surface prop (lantern, jerrycan, radio, stove, crate, tools) | Sculta script | Hullyeah (`weld | uv_pack | lod | decompose`) → `render_sprite.py` |
| Camper exterior, furniture, cupboards with doors | Sculta (parts per material) | BoneDry `rig_from_parts` + `joint(type="hinge")` for doors/lids |
| Organic animal or person | Blender `bl_util.creature()` (skin modifier from joint graph) | Sculpt detail with claude-blender `sculpt_stroke`; `quad_remesh`; `bake_basecolor` |
| Reference-image modelling | claude-blender `set_reference` → `silhouette_mesh` → `compare_to_reference` | refine in Blender |
| Skeleton, skinning | `bl_util.armature_from_graph` + `bind()` (heat weights) or claude-blender `rig_template` (humanoid) | BoneDry `bind_skin(mode="cor")` for rigid/mechanical meshes |
| Walk, trot, idle loops | `bl_util.key_loop` (procedural, seamless) | BoneDry `quadruped_gait`/`walk_cycle` for reference timing |
| Cloth, hair | Blender cloth/hair sims (bake from Python); BoneDry `cloth_cape/cloth_panel` for simple cloth | |
| Rocks, terrain, trees | RootCause `rock()`, `uplift_ridge`, `tree()` | Hullyeah `decimate | uv_pack | bake_maps` to game budget |
| Dense northern forest at sprite scale | `bl_util.stylized_conifer()` instanced | RootCause trees look sparse at that size |
| PBR materials | Sculta `mat()` / Blender Principled; CC0 maps from Poly Haven once allowed | Bake procedural colour before glTF export |
| UVs and retopology | Hullyeah `uv_pack`, `quadrify`, `remesh`; Blender `smart_uv` | claude-blender `uv_report` to check stretch and overlap |
| LODs and collision | Hullyeah `lod(0.5,0.25)` and `decompose()`; `--tscn` for a Godot collision scene | `pipeline_post_import.gd` in Godot |
| Lookdev still | Jolteon `pt` | Blender Cycles for full scenes with sky, DOF and many lights |
| Cinematic scene, day/night lighting | Blender (see `demo/campsite/build_campsite.py`) | `pixelize.py` for the game's plate look |
| Pixel sprites and sheets | `render_sprite.py` | Check against neighbouring sprites in `art/` |

## 3. Commands

```bash
export PATH=/opt/assetpipe/bin:$PATH BLENDER_EXECUTABLE=/opt/assetpipe/bin/blender
PY=/opt/assetpipe/venv/bin/python; S=asset_pipeline/scripts

sculta spec                     # ~500-token language card; `sculta spec --topic uv|deform|curves|scene`
sculta eval --strict --critique --scene --out part.glb --render quad.png part.sculta
hullyeah eval -e 'load("part.glb") | weld(preserve_parts=true) | fix_normals() | uv_pack() | lod(0.5,0.25) | decompose(max_hulls=4)' \
         --glb part_game.glb --tscn part_col.tscn --png check.png
jolteon eval scene.jolt --no-strict --out still.png          # see demo/lantern/lantern.jolt
bonedry spec --gamedev; bonedry eval -e '...' --out clip_8f.png --out rig.godot.glb
rootcause spec; rootcause eval -e 'units("m"); seed(7); target("godot4"); r = rock(preset="granite", size_m=1.4, moss=0.5)' --out glb,quad_png --out-dir out
$PY my_blender_build.py out/                                  # bpy scripts, import bl_util
$PY $S/render_sprite.py -- --in part_game.glb --out sprite.png --size 128 --light cabin
$PY $S/render_sprite.py -- --in dog.glb --out walk.png --size 96 --frames 8 --az 0 --el 10
python3 $S/pixelize.py render.png plate.png --scale 0.5 --extra '#ffd27a,#ff9a3c'
```

MCP use (optional; CLI is cheaper in tokens):
```bash
$PY asset_pipeline/install/cbi_headless_host.py &           # addon bridge on 127.0.0.1:9877
claude mcp add blender -- /opt/assetpipe/mcpvenv/bin/claude-blender-mcp
claude mcp add sculta -- /opt/assetpipe/bin/sculta-mcp      # hullyeah-mcp, jolteon-mcp, `bonedry mcp` likewise
```
Notes for claude-blender: `create_primitive` takes `kind=`. Pick sculpt points with `surface_points` first, because raw points that miss the surface move 0 vertices. `sculpt_prepare` voxel-remeshes to about 300k faces, so finish with `quad_remesh(target_faces=…)`.

## 4. Combining engines (verified chains)

1. **Prop**: Sculta → Hullyeah → (Jolteon still) → Blender sprite → Godot. Demo: `demo/lantern`.
2. **Rigged animal**: Blender creature + armature + heat weights + `key_loop` → glTF with `-loop` clip → Blender sprite sheet → Godot `AnimationPlayer` or `AnimatedSprite3D`. Demo: `demo/dog`.
3. **Environment object**: RootCause → Hullyeah `decimate | uv_pack | bake_maps` (keeps the high-poly look at 1,500 tris) → sprite or Godot. Demo: `demo/boulder`.
4. **Scene**: Sculta + RootCause + Hullyeah outputs placed in Blender, snapped to the terrain with a BVH ray cast, lit, rendered, pixelized, and exported as one glTF. Demo: `demo/campsite`.
5. **Mechanical motion**: Sculta multi-part `--scene` glb → BoneDry `rig_from_parts | joint(hinge)` → `animate | actuate` → `.godot.glb`. Use this for cupboard doors, the fridge door, the roof hatch and the camper door.

Rebuild every demo with `bash asset_pipeline/demo/rebuild_demos.sh` (about 2 minutes).

## 5. Validate and repair: the loop that found real bugs

Always check these before something goes near the game:
- **Geometry**: Sculta `WT=ok NM=0` and `--critique` lint. Hullyeah `assert watertight`, `uv: overlap=0`, `texel_cv`. Read the quad PNG.
- **Look**: render the actual sprite at game size with `render_sprite.py` and compare it with a neighbouring sprite from `art/`. Upscale ×3 with nearest neighbour when inspecting.
- **Motion**: render an 8-frame sheet. Legs must visibly swing. The clip must be one exact cycle (last key = first key) and load in Godot as `loop`.
- **Godot**: import into `demo/godot_import_test` (a copy of the game's renderer settings) and run `verify.gd`. It reports meshes, tris, textured surfaces, bones, collision shapes and animations, then saves a screenshot.

Problems found and fixed while building the demos (look for these again):

| Symptom | Cause | Fix now in the scripts |
|---|---|---|
| Sprite framed tiny | The glTF importer adds bone display shapes (`Icosphere`) | `render_sprite.py` and the campsite script skip pose-bone custom shapes |
| Colours too pale, dark saddle missing | Shader colours given as sRGB but used as linear | `bl_util.lin()` converts every colour |
| Legs did not move in the trot | Bone roll made X rotations swing sideways | `armature_from_graph` aligns roll (local Z = creature's left); pitch = `rotation_euler.z` |
| Godot clip not looping, or 1 extra frame | glTF has no loop flag; keys started at frame 1 | clip named `*-loop`, keys from frame 0 to N; post-import script sets loop |
| Hulls and LODs rendered as visible meshes in Godot | Hullyeah uses Unreal names (`UCX_`, `_LOD1`) | `pipeline_post_import.gd` |
| Ground and needles white in Godot | Procedural Blender materials do not survive glTF | `bake_basecolor()` / `prepare_for_gltf()` before export |
| Decimated boulder lost its texture | Decimation without re-baking | Hullyeah `bake_maps(res=512)` after `decimate` |
| Windshield exported at x = 7.6 m | Sculta GLB writes a wrong node transform for `box | rot | move` | append `| intersect(box(10,10,10,z0=0))` to bake the transform, then check node translations |
| Windshield invisible | Glossy glass mirrored the bright sky | glass roughness 0.35 |
| Pixel plate banded, fire turned blue | Nearest-colour snap with no light colours | Bayer dither + `--extra` warm light colours |
| Jolteon writes nothing | `--strict` noise gate fails | `--no-strict` or more `spp` |
| RootCause conifers bare, birch bark dark | Generator is botanical, not stylized | `stylized_conifer()` for forests; repaint bark or use existing sprites |

## 6. Godot export rules

- Export glTF binary (`.glb`), Y-up (every tool here does this), metres. Godot 4.7.2 imports these directly.
- Put the asset in `res://`, then set the import script in its `.import` file: `import_script/path="res://<path>/pipeline_post_import.gd"`. Copy the script into the game first, for example `res://tools/pipeline_post_import.gd`. It is not in the game yet.
- Sprites: import as `Texture2D` with nearest filter (the game's default). Build `SpriteFrames` from `.atlas.json` (`frame_w`, `frame_h`, `cols`, `fps`). `verify.gd` shows the code. For world sprites use `Sprite3D`/`AnimatedSprite3D` with a `pixel_size` that matches the neighbouring props, and a hover hotspot that fits the silhouette (CLAUDE.md rule).
- Hullyeah `--tscn` gives a ready `StaticBody3D` with convex shapes when only collision is needed.
- Budgets that worked: hand props 300 to 1,500 tris, animal 2,300 tris (LOD1 900), boulder 1,500 tris with a 512 px bake, camper exterior 1,400 tris.

## 7. Still Here art rules for generated assets

- Match the existing art: muted, weathered, warm wood and lamp light inside, colder forest outside. Lock sprites to `still_here_props.json` and plates to `still_here_plates.json`.
- A 1 px dark rim, light from the upper left at the default `az 30, el 12`, and the `cabin` light preset for interior items.
- Never draw hands, arms or a body for the player. Held items float.
- New objects need a physical home and an interaction purpose (project rules). Generating an asset is not permission to add it to the game.
- Do not replace existing sprites without the user's approval.

## 8. Not installed, and why

| Tool | Status | Reason | Free alternative in use |
|---|---|---|---|
| TRELLIS.2 (image → 3D) | Cloned and read, not installed | Needs an NVIDIA GPU with at least 24 GB, CUDA 12.4 and flash-attn. This container has no GPU. Hugging Face (weights) is blocked here. Licence check: code and weights are MIT, but it depends on DINOv3 (gated, Meta licence) and **nvdiffrast (NVIDIA licence, non-commercial)**. Check this before any commercial use | Reference-image workflow in claude-blender plus Blender creature building |
| UniRig (auto-rig) | Cloned and read, not installed | Needs a CUDA GPU with at least 8 GB (spconv, torch_scatter). Weights are on Hugging Face (blocked). The weights licence page could not be read from here, and training data comes from Objaverse-XL (mixed licences) | Blender heat weights, claude-blender `rig_template`, BoneDry `bind_skin` |
| blender-mcp (ahujasid) | Not installed (on purpose) | Needs a running GUI Blender. It overlaps with claude-blender, and its own terms describe telemetry and premium and cloud features (Hyper3D Rodin is paid). Its Hunyuan3D bridge uses a model whose licence **excludes the EU** | `polyhaven_fetch.py` for its only unique free feature |
| Blender desktop app | Replaced by the official `bpy` 5.3.1 wheel | download.blender.org is blocked here. The wheel is the same Blender build without a GUI. The `blender` shim covers the headless flags tools use | |
| Poly Haven | Script written, not run | api.polyhaven.com and dl.polyhaven.org are blocked | RootCause's bundled CC0 materials and procedural Blender materials |
| claude-blender `image_to_3d` | Not used | Needs a local Hunyuan3D server: GPU, and its licence excludes the EU | |

GPU-only tools can run later on a PC with a suitable NVIDIA card, but first check the licence notes above.

## 9. Hardware and limits

- Everything above runs on CPU. A Cycles still at 640×360 with 96 spp takes about 20 s. A 128 px sprite takes 1 to 5 s. Sculta, Hullyeah, BoneDry and RootCause run in milliseconds. EEVEE works through Mesa llvmpipe but is slow (about 25 s for the first frame).
- Organic models from the skin-modifier approach are stylized and blocky up close. At sprite size and the game's low internal resolution they read well. Hero characters need sculpt passes (claude-blender) and more iterations.
- The cloud container is wiped when the session ends. `bash asset_pipeline/install/install.sh` rebuilds everything in about 5 minutes. All engines also build on Windows (Rust + Blender app + Bun), but that has not been tested.

## 10. Reproduce

```bash
bash asset_pipeline/install/install.sh        # installs to /opt/assetpipe, then runs smoke_test.sh
bash asset_pipeline/install/smoke_test.sh     # PASS/FAIL for every engine
bash asset_pipeline/demo/rebuild_demos.sh     # rebuild all demo assets
```

## 11. Costs

The installation costs nothing: no subscriptions, paid APIs or cloud GPU. Possible future costs only if chosen: a cloud GPU to run TRELLIS.2 or UniRig (not set up), or an Adobe account for Agent Studio's Mixamo helper (free account, Adobe terms). Agent tokens are the main running cost. Prefer the CLI and the scripts here over long MCP sessions.
