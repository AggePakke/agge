# v88: six animals (dog, cat, fox, wolf, moose, crow)

Built from the painted sheets in `raw/` (Agge, 2026-12-22). Proposals: not in the game yet.

    cd asset_pipeline/proposals/v88_animals
    /opt/assetpipe/venv/bin/python build_animals.py <out_dir> [names]
    /opt/assetpipe/venv/bin/python check.py <out_dir>/*.glb        # does anything sink through the floor, per clip
    /opt/assetpipe/venv/bin/python render.py out.png 35 90 180 60@Sit:20 -- <out_dir>/dog.glb

- `animals.py`: measurements per animal, read off the sheets. `extras.py`: antlers, whiskers, spread crow wings.
- `build_animals.py`: body parts are melted into one skin (distance field), painted from the sheet's side, front and back, given fur tips and rigged to the standing animal, never a T-pose.
- `animal_anim.py`: every pose is solved from where the feet stand, so paws don't slide or sink.
- 7,000 to 10,000 triangles, 26 to 32 bones, 1.2 to 1.4 MB each, real-world size in metres.

Clips: Idle, Walk, Run, Eat, Sit, SitDown, Lie, LieDown (moose has no Sit). Also Prowl (cat, fox, wolf), Howl (wolf), Alert (dog), Threat (moose). Crow: Idle, Caw, Peck, Walk, Hop, Rest, Fly, Glide.
Ground speed in m/s that fits Walk and Run is `PACE` in `review/v88_animals.gd`. Prowl is 0.57 of Walk.

## Learned
- The crow has folded and spread wings in the same file and the clips hide one pair. With no clip playing you see both, so always start one.
- Compute the tail against the floor from its thickest fur, not the bone, or it sinks when the animal sits.
- Two feather layers in the same plane flicker. Offset the back one.
