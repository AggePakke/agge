# v81 held items

42 low-poly models of the things the player uses, painted with the pixels of
their own sprites. They are in the game: `models/items/*.glb`.

    /opt/assetpipe/venv/bin/python build_items.py <game_root> <out_dir> [names]

- `kit.py`: mesh helpers and the GLB writer (one atlas per item, materials
  `std`, `metal`, `glow`). `build_items.py`: one function per item.
- Tools stand on their grip with the striking edge facing -Z. Labelled things
  face +Z. Moving parts are named nodes; `item_anims.gd` animates them.
- `weapon_models.gd` loads by name (`First aid` -> `first_aid.glb`). Pose and
  size are in `item_anims.gd` (`POSE`, `SIZE`).
- Import settings: embedded textures uncompressed, no LODs, no mesh compression.
- Look at them with `review/v81_items.gd` (turnaround), `review/v70b.gd`
  (every motion in the camper) and `review/v81_use.gd` (real use).
