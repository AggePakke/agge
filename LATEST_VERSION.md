# Still Here: latest saved version

**v0.82, 2026-12-21.** Claude's newest version (v74 to v81) and Codex' newest version (`codex/timber-ember`, "Ember") in one game. This is the version to build on once Agge has said yes to it.

- Git: branch `claude/project-thread-puag8y`. It contains everything in `codex/timber-ember`, so Codex can start from it. `main` is still v0.73 until Agge merges.
- Godot 4.7.2, open `project.godot` in this folder. Start with `START.bat` on Windows.
- Read `CLAUDE_START_HERE.txt`, `HANDOFF.md` and `CLAUDE.md` first. All in-game text is English.

## What came from where
From Codex: the drive (bridge, guard rails, bends, signs, shaped cars, live side window and mirror, turning wheel, speedometer, swinging charm), the turn-in with the painted place sign, camp skies with clouds, camp variants, the farmhouse with the figure in the window, dock, animals that stand on the ground, wipers, stove and camper details, small costume details on the passengers, Tess in 3D, steam and gas flames.

From Claude: road blocks and turning back, storms you prepare for, night cutscenes, injuries, quiet days, the man walking north, conflicts and warnings, winter, radio, sound by place, access options, safe saves, the 42 held items in 3D (`models/items`, `item_anims.gd`).

Changed to fit together: road blocks sit on Codex' road (`north_drive.road_d` must match the distance in `tick`). One set of wipers: `dusk.gd` turns the blades and `ambience.gd` clears its drops with the same sweep. The soft tire and the three-point turn work with Codex' steering.

New in v0.82: Asha, Mira, Earl, Dale and Kenzie sit on the bench as 3D figures (`cast_3d.gd`, `models/cast`). A wounded passenger is still the sprite, because the wound is painted on it.

## Tests
`review/v81_use.gd` and `v70b.gd` (held items), `v82.gd` (who sits on the bench), `trail.gd`, `rain_run.gd`, `facets.gd`, `timber_places.gd`, `signs.gd` (Codex' road and camps), `v74*.gd` to `v76*.gd` (Claude's events). Set `STILL_HERE_BLOCK=none` for tests that time the drive.

---

# Earlier: v0.73

**v0.73, 2026-12-20.** The shared start of both versions.

- Git: branch `claude/project-thread-mry7pm` (commit 8b3ebf4 and later). Once the pull request into `main` is merged, `main` holds the same version. Start new work from there.
- Godot 4.7.2, open `project.godot` in this folder. Start with `START.bat` on Windows.
- Read `CLAUDE_START_HERE.txt`, `HANDOFF.md` and `CLAUDE.md` first. All in-game text is English.

## What v0.73 added on top of v0.72
- The passenger sits further down the bench and is never hidden by the water jug (`spatial_stage.build_actors`).
- Driving (`north_drive.gd`): asphalt with white edge lines, a yellow centre line, gravel shoulders and ditches, rolling hills (`hill()` in the shader and in GDScript must match), young spruce at the ditch, light that follows the time of day. The drive starts in the lane and lasts 20 s.
- Turn-in (`approach_road.gd`): a longer run-up (8 s), a mailbox, orange reflector posts and a gravel mouth at the track, and a turn signal on the dashboard (`main` meta `blinker`).
- Passengers (`company.gd`): a tied bedroll on the table when trust is low, a keepsake when they mean to stay (`sync_things`), and a reaction to the day before you sleep (`evening_line`, used in `evening.gd`).
- Title (`title_scene.gd`, `title_screen.gd`): dusk, fog, rain with sound, a lit window, the menu written on a note.
- 3D model proposals, **not in the game yet**: `asset_pipeline/proposals/v73/` (axe, crowbar, pot, 24 L jug, camper).

## Tests
`review/v73a.gd` (passenger and table), `review/v73b.gd` (drive and turn-in), plus the older `review/v71.gd`, `v72.gd`, `v69.gd`, `v69t.gd`, `sprite_audit.gd`, `first20.gd`, `menu.gd`, `save.gd`. Run with
`godot --path . --script res://review/<name>.gd` (screenshots go to `STILL_HERE_REVIEW_DIR`).
