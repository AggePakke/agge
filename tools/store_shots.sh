#!/bin/bash
# Still Here v69 (I): store screenshots at 1920x1080 from the real game.
# Runs the review scenes (camper, peephole, house raid, road fork, journal)
# at full HD and copies the best frames to $OUT (default ./store_shots).
# Usage: GODOT=/path/to/godot tools/store_shots.sh [out_dir]
cd "$(dirname "$0")/.."
G=${GODOT:-godot}
OUT=${1:-store_shots}
TMP=$(mktemp -d)
mkdir -p "$OUT"
run() { # script dir
  mkdir -p "$TMP/$2"
  STILL_HERE_REVIEW_DIR="$TMP/$2" timeout 400 xvfb-run -a -s "-screen 0 1920x1080x24" \
    "$G" --path . --resolution 1920x1080 --script "res://review/$1.gd" > "$TMP/$2.log" 2>&1
}
run v69 raid
run v69f door
run journal journal
run capture camper
for f in raid/v69_05_raid_inside.png raid/v69_06_zombie_close.png raid/v69_09_fork.png raid/v69_02_packed.png \
         door/f01_need.png journal/d01_dagbog.png; do
  [ -f "$TMP/$f" ] && cp "$TMP/$f" "$OUT/$(echo "$f" | tr '/' '_')"
done
cp "$TMP"/camper/*.png "$OUT/" 2>/dev/null
echo "Store screenshots in $OUT:"; ls "$OUT"
