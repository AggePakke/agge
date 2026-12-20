#!/usr/bin/env bash
# Reproduce the Still Here asset pipeline on Linux x86_64 (tested: Ubuntu 24.04, 4 CPU, 15 GB RAM, no GPU).
# Everything lives in $ASSETPIPE (default /opt/assetpipe), outside the Godot project.
# Needs network to: github.com, pypi.org/files.pythonhosted.org, registry.npmjs.org, *.ubuntu.com.
# Optional hosts: api.polyhaven.com + dl.polyhaven.org (CC0 textures/HDRIs), download.blender.org (full Blender app).
# Usage: bash install.sh            (idempotent; re-run to repair)
set -euo pipefail
ASSETPIPE=${ASSETPIPE:-/opt/assetpipe}
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$ASSETPIPE"/{src,bin,godot,work}

# --- pinned sources (reviewed: no build.rs, zero crates.io deps for the five Rust engines) ---
declare -A PIN=(
  [wrong-nebula/sculta]=bdf85539a2b458ba50e2acd92ec8a15d3bbc048b
  [wrong-nebula/bonedry]=d9e347466d24891163e0ead9c23fe6a5d262b4a3
  [wrong-nebula/jolteon]=211fdc43be42782a6597f5432a77b14f6e5b5b29
  [wrong-nebula/hullyeah]=da43dee73d5c20b9f2c15b2b71158d02223973be
  [wrong-nebula/rootcause]=3c993c50bb1ac86576d937660b1fc7a65131b9a1
  [ifBars/blender-agent-studio]=3f4fc0a26825806beee455b7831ca56b3b70f045
  [rotembab/claude-blender-integration]=67b1ddb75d1a1acdcb3b809450c25e417002b3f0
)
for repo in "${!PIN[@]}"; do
  d="$ASSETPIPE/src/$(basename "$repo")"
  [ -d "$d/.git" ] || git clone -q "https://github.com/$repo" "$d"
  git -C "$d" fetch -q --depth 1 origin "${PIN[$repo]}" 2>/dev/null || git -C "$d" fetch -q origin
  git -C "$d" checkout -q "${PIN[$repo]}"
done

# --- Rust engines (CPU only; ~3 min total on 4 cores) ---
command -v cargo >/dev/null || { curl -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal; . "$HOME/.cargo/env"; }
( cd "$ASSETPIPE/src/sculta"    && cargo build -q --release -p sculta-cli -p sculta-mcp )
( cd "$ASSETPIPE/src/hullyeah"  && cargo build -q --release )
( cd "$ASSETPIPE/src/jolteon"   && cargo build -q --release --bin jolteon --bin jolteon-mcp )
( cd "$ASSETPIPE/src/bonedry"   && cargo build -q --release -p bonedry-cli )
( cd "$ASSETPIPE/src/rootcause" && cargo build -q --release -p rootcause-cli )
for b in sculta/target/release/sculta sculta/target/release/sculta-mcp hullyeah/target/release/hullyeah \
         hullyeah/target/release/hullyeah-mcp jolteon/target/release/jolteon jolteon/target/release/jolteon-mcp \
         bonedry/target/release/bonedry rootcause/target/release/rootcause; do
  ln -sf "$ASSETPIPE/src/$b" "$ASSETPIPE/bin/"
done

# --- Blender 5.3.1 as a Python module (official bpy wheel, GPL-3) + Mesa for headless EEVEE/Cycles ---
if command -v apt-get >/dev/null; then
  sudo_cmd=$( [ "$(id -u)" = 0 ] && echo "" || echo sudo )
  DEBIAN_FRONTEND=noninteractive $sudo_cmd apt-get install -y -qq libegl1 libegl-mesa0 libgl1-mesa-dri libglx-mesa0 \
    libxkbcommon0 libsm6 libxi6 libxrender1 libxxf86vm1 libxfixes3 mesa-vulkan-drivers xvfb >/dev/null
fi
command -v uv >/dev/null || pip install -q uv
[ -x "$ASSETPIPE/venv/bin/python" ] || uv venv -q --python 3.13 "$ASSETPIPE/venv"
VIRTUAL_ENV="$ASSETPIPE/venv" uv pip install -q bpy==5.3.1 numpy pillow
install -m 755 "$HERE/blender_shim.py" "$ASSETPIPE/bin/blender"
sed -i "1s|.*|#!$ASSETPIPE/venv/bin/python|" "$ASSETPIPE/bin/blender"

# --- Blender Agent Studio (MIT): Bun + plugin deps + runtime; uses the shim as BLENDER_EXECUTABLE ---
command -v bun >/dev/null || npm i -g bun@1.3.5 >/dev/null
( cd "$ASSETPIPE/src/blender-agent-studio/plugins/blender-agent-studio" && bun install --frozen-lockfile >/dev/null \
  && cargo build -q --release --locked --manifest-path runtime/Cargo.toml )

# --- claude-blender-integration (MIT): MCP server venv; addon runs headless via cbi_headless_host.py ---
[ -x "$ASSETPIPE/mcpvenv/bin/python" ] || uv venv -q --python 3.13 "$ASSETPIPE/mcpvenv"
VIRTUAL_ENV="$ASSETPIPE/mcpvenv" uv pip install -q -e "$ASSETPIPE/src/claude-blender-integration/server"
install -m 644 "$HERE/cbi_headless_host.py" "$ASSETPIPE/bin/cbi_headless_host.py"

# --- Godot 4.7.2 (same version as the game) for import checks ---
G="$ASSETPIPE/godot/Godot_v4.7.2-stable_linux.x86_64"
if [ ! -x "$G" ]; then
  curl -sL -o /tmp/godot.zip https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
  unzip -qo /tmp/godot.zip -d "$ASSETPIPE/godot"
fi
ln -sf "$G" "$ASSETPIPE/bin/godot"

# --- agent skills of the engines (read by Claude Code) ---
mkdir -p "$HOME/.claude/skills"
for t in sculta bonedry jolteon hullyeah; do
  mkdir -p "$HOME/.claude/skills/$t" && cp "$ASSETPIPE/src/$t/SKILL.md" "$HOME/.claude/skills/$t/SKILL.md"
done
mkdir -p "$HOME/.claude/skills/blender-agent-studio" && cp "$ASSETPIPE/src/blender-agent-studio/SKILL.md" "$HOME/.claude/skills/blender-agent-studio/"

grep -q 'assetpipe/bin' "$HOME/.bashrc" 2>/dev/null || echo "export PATH=$ASSETPIPE/bin:\$PATH BLENDER_EXECUTABLE=$ASSETPIPE/bin/blender" >> "$HOME/.bashrc"
export PATH="$ASSETPIPE/bin:$PATH"
bash "$HERE/smoke_test.sh"
