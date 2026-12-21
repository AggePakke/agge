# Still Here: latest saved version

**v0.73, 2026-12-20.** This is the version everyone builds on (Agge, Claude and Codex).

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
