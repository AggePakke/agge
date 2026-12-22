# v87: the fourteen undead and four new passengers

Built from the painted sheets in `raw/` with the ring builder of `../v79_cast` (same body, texture bake and separate hair/hat/bag parts).

    cd asset_pipeline/proposals/v87_undead
    /opt/assetpipe/venv/bin/python build.py <out_dir> [names]

- `figures.py`: measurements per figure, read off the sheets.
- `undead_anim.py`: the clips Idle, Walk, Chase, Reach, Bang, Press, Attack, Fall. The four passengers get the clips of the living instead.
- In the game: `models/undead/*.glb` through `undead.gd`, `models/cast/{duck,mask,drowned,grin}.glb` through `cast_3d.gd`.

## Learned
- A figure at a window needs its own clip (`Press`): with `Bang` the arms cover the face.
- Put eyes by height, not feet: `at_pane` moves the figure until the face is in the pane.
- Behind the windshield the figure is flattened in depth, or the nose comes through the glass.
- Light a face from the camera. Side light alone leaves the peephole black.
- `undead.gd` deals from a shuffled bag, so two neighbours are never the same person.
