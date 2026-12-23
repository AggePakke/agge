# v0.99: furniture, camps, camper and houses

Everything is built in code with Blender's bpy and exported as .glb.

- `build_furniture.py`: what stands in the houses. `outdoors.py`: the camper from outside (with a hood that opens), the engine and what lies about in the camps. `houses.py`: farm, shed, cottage, your own front with porch and shutters, mailbox, street light.
- `kit.py` has the shapes, `paint.py` the textures (siding, shingle, brick, boards and so on).
- Run: `/opt/assetpipe/venv/bin/python houses.py /tmp/furn [names]`, then copy the .glb files to `models/furniture`.
- The game colours them itself: `furniture.gd`, PAINT. Look at one with `review/v99_look.gd` (`ONLY=name,name@angle`).
- Origin is the middle of the footprint on the ground. The front faces +z.
