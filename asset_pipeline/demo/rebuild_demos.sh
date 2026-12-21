#!/usr/bin/env bash
# Rebuild all six demo assets from source into $OUT (default /opt/assetpipe/work/demos). ~2 minutes on 4 CPU.
set -euo pipefail
export PATH=/opt/assetpipe/bin:$PATH
PY=/opt/assetpipe/venv/bin/python
HERE="$(cd "$(dirname "$0")" && pwd)"; S="$HERE/../scripts"
OUT=${OUT:-/opt/assetpipe/work/demos}; mkdir -p "$OUT"; cd "$OUT"

# 1. mechanical: lantern (Sculta -> Hullyeah -> Jolteon still -> Blender pixel sprite + 8-angle sheet)
sculta eval --strict --critique --scene --out lantern.glb --render lantern_quad.png "$HERE/lantern/lantern.sculta"
hullyeah eval -e 'load("lantern.glb") | weld(preserve_parts=true) | fix_normals() | uv_pack(angle=45, margin=0.01) | lod(0.5, 0.25) | decompose(max_hulls=4)' \
  --glb lantern_game.glb --tscn lantern_col.tscn --png lantern_cond.png
sed 's#lantern_game.glb#'"$OUT"'/lantern_game.glb#' "$HERE/lantern/lantern.jolt" > lantern.jolt
jolteon eval lantern.jolt --no-strict --out lantern_pt.png
$PY "$S/render_sprite.py" -- --in lantern_game.glb --out lantern_sprite.png --size 128 --light cabin
$PY "$S/render_sprite.py" -- --in lantern_game.glb --out lantern_turn.png --size 64 --angles 8 --el 15 --light night

# 2+4+6. organic rigged dog with looping trot (Blender) -> pixel sprite sheet
$PY "$HERE/dog/build_dog.py" "$OUT"
$PY "$S/render_sprite.py" -- --in dog.glb --out dog_trot_sheet.png --size 96 --az 0 --el 10 --frames 8 --light cabin

# 3. textured environment object: RootCause boulder -> Hullyeah decimate + bake high->low
rootcause eval -e 'units("m"); seed(7); target("godot4"); boulder = rock(preset="granite", size_m=1.4, joints=2, moss=0.55, burial=0.2, res=48, seed=7)' --out glb,quad_png --out-dir .
hullyeah eval -e 'load("boulder.glb") | decimate(tris=1500) | uv_pack(angle=45, margin=0.01) | bake_maps(res=512, samples=16) | lod(0.5, 0.25) | decompose(max_hulls=1)' --glb boulder_game.glb
$PY "$S/render_sprite.py" -- --in boulder_game.glb --out boulder_sprite.png --size 96 --az 20 --el 15 --light day --weather 0

# 5. campsite at dusk: Sculta camper + fire, RootCause spruce, everything above -> Blender Cycles + pixel plate
sculta eval --scene --out camper.glb --render camper_quad.png "$HERE/camper/camper.sculta"
sculta eval --scene --out fire.glb "$HERE/campsite/fire.sculta"
rootcause eval -e 'units("m"); seed(3); target("godot4"); spruce = tree("white_spruce", age=0.8, height=11.0, seed=3)' --out glb --out-dir .
$PY "$HERE/campsite/build_campsite.py" "$OUT" "$OUT"
echo "demos in $OUT"
