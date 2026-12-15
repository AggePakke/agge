# FINAL CODEX DELIVERY | Still Here v68 Wick
Target observed on GitHub: Claude v69 G, e31d5e39b8b20b2125ba183347ddcf7c16d36ddf. Keep that work and anything newer. Wick is the final Codex donor. Do not stack earlier versions or replace the game directory.
One cumulative patch against Claude v68 (see MERGE.md). The reference folder contains the exact final 30 files touched by that patch for selective comparison. Do not copy it over v69. The patch is authoritative for line-level additions and removals. No art, scene, audio asset or project.godot replacement.
## Decisions for Claude
- Preserve v69 gameplay, NIGHT_THIRST, raid cues, music and loops. Review survival.gd manually. Wick computes stove, fire and meal warmth against the preceding evening because the calendar already advanced. Only retain that if the same ordering still applies. Retest winter and balance.
- Warm Dusk daylight, normal quiet nights, darker wake events. Preserve the lamp lens and halo metadata, HUD separation, and update order nightfall, dusk, hollow. Do not reapply Hollow's grey interior colour correction. Sprite lighting samples one point without occlusion. Hover must restore dusk_base.
- Review Hollow's positional sounds against v69 audio, especially rain and driving. Check for duplicate scares and respect existing event/cinematic guards. Keep saved history optional for old saves. Preserve existing player progress.
- Check opening, six daylight segments in winter, stove, bottle filling, forest at dusk, dark pickups, peephole, night event, flashlight, hover, curtain cleanup and morning. Run v69 regression tests and review scripts with isolated saves. Hollow save test deletes test data. Dummy audio only so far. Shutdown resource warnings remain. No actual v69 merge performed.
## File index
Counts are added and removed lines relative to Claude v68.
- backdrops.gd (+9 / -3) Mountain ridge shading, snow line and ground variation
- dusk.gd (+167 / -0) Cabin weather panes, animated curtains, wear, ambient colour and actor/item tint
- dusk_woods.gd (+100 / -0) Understory, stop variants and forest watcher
- grove.gd (+127 / -0) Tree palettes, exposure, lake and flock movement
- hearth.gd (+40 / -0) Shared pixel fire animation frames
- hollow.gd (+405 / -0) Atmosphere, event scheduler, audio cues, visitor memory, overlays and scare timing
- hollow_wild.gd (+153 / -0) Additional vegetation, mist, tracks, ripples, moving leaves and window light
- horde.gd (+1 / -0) Night tint for the horde
- house_phase.gd (+9 / -7) Opening yard vegetation and lighting
- interaction_visuals.gd (+26 / -20) Hover tint refresh, dimmer nighttime halo and shimmer baseline
- item_anims.gd (+40 / -2) Bottle state and pouring animations
- jumpscares.gd (+20 / -0) Alternate glass impact
- main.gd (+39 / -8) Setup, frame order, lamp, stove and gameplay hooks
- night_fx.gd (+57 / -10) Night effects, eye overlays, curtain shadow cleanup
- nightfall.gd (+81 / -0) Event-only darkness, adaptation and local sprite lighting
- outdoor_stop.gd (+179 / -22) Camp lighting, fire, pickup tint, boat, farmhouse and scenery
- places.gd (+39 / -16) Windshield scenery and water reflections
- review/astra.gd (+80 / -0) QA only
- review/dusk_check.gd (+91 / -0) QA only
- review/grove_check.gd (+58 / -0) QA only
- review/hollow_check.gd (+84 / -0) QA only
- review/hollow_save.gd (+62 / -0) QA only
- review/lantern_check.gd (+97 / -0) QA only
- review/nightfall_check.gd (+61 / -0) QA only
- review/visual68.gd (+85 / -0) QA only
- review/winter_check.gd (+36 / -0) QA only
- save_game.gd (+4 / -0) Optional Hollow history and last scare day
- spatial_stage.gd (+24 / -3) Camper exterior tree exposure and scene lighting
- survival.gd (+22 / -11) Overnight warmth timing, daylight mapping and integration hooks
- ui.gd (+3 / -2) Six-step sunlight and visibility during event focus
