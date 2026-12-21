# v79 cast: 15 rigged passengers (proposal, not in the game)

`python build_cast.py OUT [names]` builds `OUT/<name>.glb` from the T-pose
sheets in `../v78_cast/sheets` (about 10 s for all 15). Use
`/opt/assetpipe/venv/bin/python`. The .glb files are not in the repository;
they are in the project files under `still-here/v77-3d-forslag/cast3/glb`.

- `figures.py`: hand-read measurements for each figure.
- `build_cast.py`: rings of vertices for head, torso, arms, hands and legs, plus
  separate shells for hair, caps, hoods, collars, glasses, braids and backpack.
- `rig_anim.py`: Idle-loop, Wave, WarmHands-loop and Sit-loop.
- `render.py`: turnaround pictures. `BACK=1` paints inside-out faces magenta.
- `review/v79_cast.gd`: plays all of them in the engine.

Replaces the voxel method (`../v77_ps1/build_tpose.py`) for the cast. That
method caused the humps, spiky shoulders and short arms: the side drawing of a
T-pose shows the raised hand in front of the shoulder, and it was carved into
the back.

Lessons
- Set arm length from the body: fingertips at 0.61-0.67 of the height.
- Straight back line from neck to seat; ignore the side drawing at arm height.
- Faces: broad colour blends over a wide angle and detail over a narrow one. Pair
  eye, mouth and chin rows in front and side drawings. Check 45-75 degrees for a
  double eye; a boxy head needs `reach`.
- Blender's Cycles hides inside-out faces. Always run `BACK=1` and look in Godot.
- Normals are smooth with sharp edges over 62 degrees, not flat shaded: flat
  shading made the unwanted edges.
