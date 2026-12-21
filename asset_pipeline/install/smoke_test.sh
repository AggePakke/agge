#!/usr/bin/env bash
# 20-second health check of every installed engine. Prints PASS/FAIL per tool.
ASSETPIPE=${ASSETPIPE:-/opt/assetpipe}; export PATH="$ASSETPIPE/bin:$PATH"
T=$(mktemp -d); cd "$T"
ok(){ echo "PASS $1"; }; bad(){ echo "FAIL $1"; }
echo 'c = box(1,1,1) | bevel(vertical, 0.1)' > c.sculta
sculta eval --strict --out c.glb c.sculta >/dev/null 2>&1 && [ -s c.glb ] && ok sculta || bad sculta
hullyeah eval -e 'load("c.glb") | weld() | uv_pack() | decompose(max_hulls=1)' --glb h.glb >/dev/null 2>&1 && [ -s h.glb ] && ok hullyeah || bad hullyeah
printf 'hero = import("c.glb", as="hero")\nrig = env("studio_soft")\ncam = camera(fov=40) | frame(hero, fill=0.7, az=30, el=20)\nrender(engine="fast", res=(128,128))\n' > s.jolt
jolteon eval s.jolt --no-strict --out j.png >/dev/null 2>&1 && [ -s j.png ] && ok jolteon || bad jolteon
bonedry eval -e 'rig = quadruped_rig("wolf")
clip = rig | animate(name="trot", duration=1.0, fps=12, loop=true) | quadruped_gait("trot", speed=2.0)' --out b.glb >/dev/null 2>&1 && [ -s b.glb ] && ok bonedry || bad bonedry
rootcause eval -e 'units("m"); seed(1); r = rock(preset="granite", size_m=1.0, res=16)' --out glb --out-dir rc >/dev/null 2>&1 && ls rc/*.glb >/dev/null 2>&1 && ok rootcause || bad rootcause
blender --python-expr 'import bpy; bpy.ops.mesh.primitive_monkey_add(); bpy.ops.export_scene.gltf(filepath="m.glb")' >/dev/null 2>&1 && [ -s m.glb ] && ok "blender (bpy $(blender --version | head -1 | cut -d' ' -f2))" || bad blender
[ -x "$ASSETPIPE/mcpvenv/bin/claude-blender-mcp" ] && ok claude-blender-mcp || bad claude-blender-mcp
godot --version >/dev/null 2>&1 && ok "godot $(godot --version 2>/dev/null)" || bad godot
rm -rf "$T"
