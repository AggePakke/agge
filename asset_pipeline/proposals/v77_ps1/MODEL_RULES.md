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
12. Hair and other accessories (caps, hoods, tails, bags) are separate pieces. Each one is carved from where it appears in the back and side drawings and rides on its own bone, for example hair on `head`. Its texture comes from the same drawings, so it looks attached, but the head itself stays a skull shape and does not become a block of hair and face. A good head shape (like Lenny in v77d) must stay unchanged when hair is added.
13. Arm and torso must meet without holes or gaps, including when the arms hang down. The rest pose is relaxed: arms about 50 degrees down and legs nearly straight. Animations then only need small turns.
14. Keep the hips at a natural width, with no gap at the crotch or between the inner thighs. Feet must have a natural size (foot_w).
15. Animations must look acted, not primitive. Use several keys, breathing, weight shifts, head turns, a wind-up before a wave, and the arms trailing the body.
16. Before delivering, render the new and the previous version side by side from all sides (sammenligning_udgaver.png) and look for anything unnatural.
17. The width from armpit to armpit must be at least the hip width. build_tpose.py moves the thighs in until their outer edges are inside the torso half width.
18. Front, side and back must blend smoothly when the model is seen at an angle. The texture is baked per texel from all three drawings and weighted by the smoothed surface normal (bake_texture). Never assign a face to just one drawing: that gives double glasses and a snout or teeth that break apart at 30-60 degrees.
19. Hands must have a natural length and thickness. Cut long, thin drawn fingers (hand_len) and give the hand a minimum thickness.
20. Arms hang close to the body with no gap at the side. Bake the rest pose about 65 degrees down, and keep the torso width (the ramp starts at the torso edge).

## Most common mistakes (check these first)
- The hips come out too wide, or there is a gap at the crotch or between the inner thighs, when the drawing has spread legs.
- Holes, gaps or fins at the armpit and shoulder from rigid parts, cleaned weights, or large rotations away from the rest pose.
- A seam at the switch from front to side texture (double glasses, a snout or teeth that break apart).
- Hair or accessories merged into the head, which becomes a block. Make them separate pieces.
- A costume or mascot head forced into a "skull with a neck" so the ears merge. Keep its own outline (head_merge only for people with long hair).
- Feet and hands too big, too long or too thin, taken straight from a drawing in perspective or in T-pose.
- Animations with too few keys. Add breathing, weight shift, head turns, wind-up and overlap.
- Not comparing with the previous version from all sides before delivering.

## v77g (Agge 15:53Z)
20. Hips clearly narrower than the shoulders (hip_k 0.80, pelvis_k about 0.85); shoulders not too broad (shoulder_in).
21. Hair lies on the skull (part "hug"): no rim standing off the crown.
22. Tails and accessories lie against the body seen from the side, never a free-hanging stick.
23. Glasses and snouts: sharp texture seam (exponent 7) and the front drawing reaching further round the head (face_reach), so nothing is seen twice.
24. Check the size in the camper. A costume is a person plus the mascot head (Billy 1.98 m).
25. Narrow hips by moving the hip joints, but overlapping thighs hide half of each thigh: widen the legs about their own axis (leg_k) so they stay natural.
26. Narrow shoulders on the clothing too (shoulder_in on the shoulder band), not only the arm joints (arm_in), or the figure gets a broad "triangle" top over thin legs.
27. The hip is the sides of the lower torso and pelvis where the hanging arms rest: bring that in (hip_in, a few cm a side, fading out down the upper thigh), never the whole leg spacing or the leg thickness.

## v79 (2026-12-21)
The 15 passengers are now built by `../v79_cast` (rings, not voxels). See its README
for the lessons on arm length, back line, face blending and inside-out faces.

v80 (20:34Z): intet hak øverst på brystet eller bag på nakken (især store figurer); hænder må aldrig gå gennem kroppen, når figuren sidder; højden skal passe til camperen (1,22 x naturlig størrelse); alle skal kunne sidde på sofaen uden at gå igennem den; Lenny og Billy skal have samme præcision som resten.
