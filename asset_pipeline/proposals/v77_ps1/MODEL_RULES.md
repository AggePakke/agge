# Rules for rigged PS1 character models (from Agge, 2026-12-21)

Read this before building the next passenger or figure model.

1. Use the angular PS1 style of Don't Sleep With The Fishes: low poly, flat shaded, with the detail in the texture.
2. The face must read: clear eyes, brows, nose and mouth, plus glasses, teeth and so on.
3. Build one connected mesh with smooth weights. No rigid parts. Elbows, shoulders, hips and knees must not open gaps, notches or bulges when they move.
4. The side and back profiles come from real side and back drawings. Never guess or mirror them. No bulges at the feet, hips, neck or torso.
5. Source art is a T-pose sheet with front, side and back views. All three views share the same height and foot line. Codex draws these sheets.
6. Spread legs in the drawing must not carry into the model. Build the legs straight and nearly closed, so the crotch, inner thighs, hips and feet stay clean. build_tpose.py carves each leg as a tube along its own axis, then turns it upright about the hip.
7. Every figure needs a real neck that can turn. Hair below the chin is not part of the head or the neck. The head must not look oversized. Use the landmarks chin, head_w, head_d, neck_w, neck_d, neck_y and jaw.
8. When a figure sits, the knees point forward, not out to the side.
9. Every model gets a skeleton and short animations that use the limbs: Idle, Wave, WarmHands and Sit.
10. Extra parts such as a tail are separate pieces of mesh, each weighted to its own bone.
11. Models are proposals. They only go into the game once Agge approves them.
