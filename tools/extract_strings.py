#!/usr/bin/env python3
"""Still Here v69 (I): collect the English text in the game for translation.

Writes a Godot translation CSV (keys,en) with every player-facing string
literal found in the .gd files: sentences and labels, not ids or paths.
The game does not call tr() on them yet; this is the list a translator
starts from, and the file Godot imports once tr() is wired in.
Usage: python3 tools/extract_strings.py [out.csv]
"""
import csv, glob, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "localization", "strings.csv")
LIT = re.compile(r'"((?:[^"\\]|\\.)*)"')
SKIP_LINE = re.compile(r'^\s*#|preload\(|load\(|get_node|has_meta|set_meta|get_meta|res://|user://|add_theme_|connect\(|emit_signal|play_fx|sfx\(|log_text\(')

def player_text(s: str) -> bool:
    if len(s) < 3 or " " not in s and not s[:1].isupper(): return False
    if re.fullmatch(r"[a-z0-9_./%:-]+", s): return False   # ids, keys, paths
    if s.startswith(("res:", "user:", "%s", "#")) and " " not in s: return False
    return any(c.isalpha() for c in s)

def main():
    seen, rows = set(), []
    for path in sorted(glob.glob(os.path.join(ROOT, "*.gd"))):
        name = os.path.basename(path)
        for n, line in enumerate(open(path, encoding="utf-8"), 1):
            if SKIP_LINE.search(line): continue
            for m in LIT.finditer(line):
                s = m.group(1)
                if not player_text(s) or s in seen: continue
                seen.add(s)
                rows.append((f"{name[:-3]}_{n}_{len(rows)}", s))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["keys", "en"])
        w.writerows(rows)
    print(f"{len(rows)} strings -> {OUT}")

if __name__ == "__main__":
    main()
