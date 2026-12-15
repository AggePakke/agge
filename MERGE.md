AggePakke/agge. Target claude/project-thread-3gk3wc, observed v69 G e31d5e39b8b20b2125ba183347ddcf7c16d36ddf. Preserve newer work too.
This is the cumulative Wick patch against v68. Do not apply it directly to v69. Use a throwaway worktree and a separate integration branch. Keep current project name, art, gameplay, saves, music, rain/engine audio, raid cues and NIGHT_THIRST. Reconcile light hooks and avoid duplicate weather audio. No force pushes.
From a clean checkout of Claude's latest version, with the patch extracted outside the repository:
git worktree add -b wick-source ../wick-source 847690f6f0c34ec340df3dc6c8c5d5e115ca131e
git -C ../wick-source apply --check /absolute/path/Claude_to_Wick.patch
git -C ../wick-source apply --index /absolute/path/Claude_to_Wick.patch
git -C ../wick-source commit -m "Import cumulative v68 Wick visual changes"
git worktree add -b wick-integration ../wick-integration HEAD
git -C ../wick-integration merge --no-commit --no-ff wick-source
Stop on error. Resolve conflicts in wick-integration only. Review main, survival, save_game, outdoor_stop, night_fx, spatial_stage and interaction_visuals. Keep nightfall.tick before dusk.tick before hollow.tick. Preserve new save keys alongside optional Hollow history. Check all nightfall.subject calls pass world position.
Test in Godot 4.7 with separate APPDATA and STILL_HERE_REVIEW_DIR, NF_EVENT=banken. Import first. Run review/lantern_check.gd, review/nightfall_check.gd, review/hollow_check.gd, review/v68.gd and current v69 tests. Check night to morning, lantern and hover, storm audio and daylight. Save tests delete their test save. Patch verified against v68 only. Report conflicts and test results before merging back.
