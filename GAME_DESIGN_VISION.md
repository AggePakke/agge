# STILL HERE: Game Vision and Intended Final Experience

## Purpose of this document

This is the creative and gameplay target for the finished game. It describes what the game should become, including systems that are not in the current prototype. `HANDOFF.md` describes what is playable now. When something in this vision is not implemented yet, treat it as future design work rather than an existing feature.

## The game in one paragraph

**Still Here** is a quiet, tense survival game about keeping a small group alive inside an aging camper while the world outside becomes less safe. The player makes practical decisions about food, water, energy, health, trust, and risk. Most play happens from a seated first-person view inside the camper. The familiar interior is the player's shelter, inventory, and social space; short illustrated views through the windshield, door peephole, and rear window make the outside world feel close without turning the game into an open-world action game. A day is a string of choices, and each night tests whether those choices were enough.

The emotional center is not killing zombies or collecting everything. It is the uneasy relief of closing the door, counting what remains, deciding who to trust, and hearing a sound outside after dark.

## Player experience goals

1. **Make every resource decision understandable.** The player can see what they have, where it belongs, what an action costs, and what it might change.
2. **Make the camper feel like a real, small home.** Objects have fixed, sensible places and readable silhouettes. The space feels cramped and layered, but the useful things remain visible and reachable.
3. **Make danger come through anticipation and choice.** Most threats are heard, seen at a distance, or introduced through a short event. The player chooses how much risk to accept.
4. **Make people uncertain without making them arbitrary.** Character traits and clues should let the player form a judgment, while leaving room for mistakes and surprises.
5. **Let small comforts matter.** The cat, dog, a working radio, a hot meal, a lamp, and a dry night should provide real emotional and gameplay value.
6. **Reward care and planning, not fast clicking.** Quick preparation can help, but no essential item should be permanently lost because the player failed a reflex test.

## View, scenes, and visual identity

The main view is a fixed first-person position inside the camper. The player does not see their body, hands, or arms at any time. Looking around can inspect the interior, and interaction uses the mouse and clear hover highlighting. The camper interior is a small 3D space with depth, but people, animals, roadside scenes, and selected objects use carefully composed 2D sprites or illustrated plates. This hybrid approach keeps people legible and lets the game deliver atmosphere without requiring a fully modelled open world.

The core authored views are:

- **Camper interior:** the persistent home view, with the kitchen, fridge, water, door, bucket, companions, and storage visible in context.
- **Kitchen close-up:** a usable work area for cooking and inspecting kitchen equipment. Food still belongs in the refrigerator, not loose on the counter.
- **Rear storage:** general equipment such as first aid, tape, batteries, and tools, visibly arranged on shelves.
- **Peephole:** a pixel-art exterior background plate with one static, full-body visitor sprite layered in front. The visitor is framed so the player can read their clothing, posture, and condition. No animation is required for the initial version.
- **Rear window:** a framed, interactive view outside, with its own illustrated scenery.
- **Windshield and driving:** a distinct illustrated road view that conveys movement, weather, passing landmarks, and possible stops.
- **Outside camp and locations:** a small number of composed scenes for stopping, searching, or handling a night event. Keep these contained and economical to build.

Use a restrained low-resolution pixel-art look with a muted, weathered palette. The camper can have warm wood and lamp light, while the outside uses colder forest, road, and dusk colours. Keep the contrast between shelter and exposure strong. Use silhouette, colour, and a small number of readable details so objects remain identifiable at the normal camera distance. New sprites should match the existing sprite sheets and work against the existing backgrounds.

## The survival loop

The intended campaign should support surviving for 60 days or more when the player plans well. Sixty days is a balance and content target, not a compulsory countdown. The loop should make a single day meaningful and allow a run to end through accumulated consequences, while leaving room for a later authored resolution such as reaching a safe destination.

### Morning and preparation

At the beginning of a day, show the player's condition, remaining food and water, and available energy. The player checks the camper, decides what to consume, and chooses whether to stay, travel, or take an optional risk. The opening can include a brief initial scramble to gather supplies, but it should reward awareness rather than punish slow input with an unavoidable failure.

### Daytime choices

A day has a small, deliberately limited energy budget, represented by **stones**. Most consequential actions spend one or more stones. Typical actions include driving onward, camping outside, searching a location, hunting, talking or trading, checking someone for a bite, repairing equipment, or sending a passenger on an expedition. The energy display must make the cost clear before the player commits. Do not make routine observation consume energy unless the action has a meaningful risk or benefit.

Driving advances the journey and can reveal a stop or event. Stopping allows the player to choose where to search and how long to spend. Searching should produce a specific mix of possible useful supplies, wasted time, noise, injury, or encounters. Better rewards should usually require more time, more noise, or a more dangerous location. The player should be able to leave without searching everything.

### Evening and night

At evening, the player prepares food, checks water, treats injuries, decides who sleeps where, and chooses whether to use the lantern or radio. Nights can bring weather, noises, an attempted entry, an animal encounter, a visitor, a medical problem, or a consequence from an earlier choice. The dog can warn of nearby danger. A bucket can catch rain when the weather and placement allow. A lantern improves visibility but consumes batteries according to the final resource model.

Night events should normally offer a readable choice with stakes. For example, investigate a noise, stay quiet, use an item, wake a passenger, or do nothing. Outcomes can be uncertain, but the player should understand the type of risk being taken. Avoid frequent instant, unavoidable damage.

### Daily needs and condition

Track at least **food, water, health, mood or sanity, and energy**. Food and water are consumed on a day cadence that is shown to the player. A shortage should cause gradual, understandable harm before it becomes fatal. Health changes through injury, illness, bites, exhaustion, and treatment. Mood or sanity responds to isolation, danger, sleep, arguments, companionship, and small comforts. It should affect choices or resilience in a legible way, not become a hidden punishment meter.

A death or loss should follow from a chain the player could understand: poor preparation, a risky choice, a neglected condition, or an unlucky but foreshadowed event. Keep enough uncertainty for tension, but do not disguise basic rules.

## Inventory and physical placement

The camper itself is the inventory interface. Keep important resources in one clear physical home:

| Resource | Home in the camper |
|---|---|
| Food | Refrigerator |
| Water | Water jug with a 24 litre maximum capacity |
| Pot, bowl, and kitchen tools | Kitchen and worktop |
| First aid, tape, batteries, tools, and general supplies | Rear shelves |
| Radio | Worktop nearest the door |
| Bucket | Floor in front of the door |
| Cat and man | Their current readable positions |
| Dog | A slightly larger, natural resting or alert position |

Show a consistent visual response when the pointer is over an interactive object. Click targets should match the visible object's size and position. The player should be able to see what is stored without digging through a generic grid menu. Small dedicated detail views are acceptable when they make an object easier to read or use.

Item placement can vary between new runs, but the category and destination rules remain stable. Randomness should change what the player finds, not make the same item appear in several contradictory places. Keep food in the refrigerator and water in the jug. General supplies can vary across the rear shelves. The six small kitchen shelf positions can hold plausible kitchen supplies, not medical gear or general loot.

## Passengers, trust, and infection

The player may have at most **one recruited passenger at a time**. Each potential passenger should have a distinct appearance, short history, useful trait, weakness, and temperament. A passenger may help with searching, repairs, night watch, morale, negotiation, or another clear task. Show the player what the trait does through observed results rather than a dense character-stat screen.

Trust is earned through decisions and the handling of scarce supplies. A passenger may leave if they feel unsafe, mistreated, or certain that they can survive without the player. A well-equipped passenger may also become harder to retain. These outcomes need clues and a chance for the player to respond; loyalty should not flip randomly without warning.

A bite can be hidden. Asking about it, watching behaviour, or spending energy to inspect a passenger can reveal evidence. A missed bite can lead to illness later, so inspection is a real trade-off rather than a free button. Give the player observable signs and enough time to make a decision. A bitten passenger can be isolated, treated if treatment exists, confronted, or turned away, with consequences for trust and safety.

At the peephole, an unknown visitor is a separate static sprite layered over the generated background plate. The player can ask who they are, assess their condition, refuse entry, or invite them in when the rules allow. The figure must be visible enough to judge, and the exterior background must read as the world outside the door rather than as an unrelated picture.

## Companions

The **dog** provides a stronger warning against night threats and can improve hunting or tracking. Dog food is useful but competes with the group's supplies. The dog should have a larger, clear sprite and a believable resting, alert, or looking-toward-the-door pose. It should feel like an animal sharing the limited cabin space.

The **cat** provides comfort and improves morale. It can occasionally find or bring back a small animal, with outcomes kept modest and plausible. The cat should remain a small personal presence rather than a reliable food machine.

Neither animal should need constant repetitive clicking. Their actions should arise from the passage of time, weather, selected care, or relevant events.

## Expeditions and risk beyond the camper

A passenger can be sent away for one to three days. Longer expeditions should offer better possible rewards and more serious danger, including injury, failure to return, or death. The player can only take part in an outing for one day. If an expedition runs longer, the player must decide whether to wait or continue travelling and risk leaving the passenger behind. State the expected duration and uncertainty before the decision.

Expeditions should be a way to turn trust and supplies into opportunity, not a separate tactical game. Use a short report or event when the passenger returns. Connect the result to the passenger's traits, the destination, the duration, and preparation. A request such as searching for a water jug or medicine should create a clear purpose.

## Encounters and event writing

Use a reusable event structure: establish what the player sees or hears, present a small number of understandable choices, resolve the choice with visible consequences, and update the world or relationships. Events can include rain and lightning, a body near the road, a threatening animal, a visitor at the door, water nearby, a possible fish, a damaged vehicle, an argument, a suspicious passenger, or evidence of infection.

Events should be compact and specific to the camper's point of view. Avoid long blocks of exposition and repetitive generic choices. Let earlier decisions change later events. A radio can deliver distant warnings or fragments of information, but should not explain the whole world.

## Interface and accessibility

Keep persistent needs and day information visible without covering the scene. Before a costly action, state its energy cost and likely category of outcome. Use short labels and direct descriptions. Hover lighting, readable text, consistent button placement, and a clear way to back out of a view are essential. Never hide an interaction solely behind an obscure camera angle or an unlabelled pixel.

The game is about deliberate choices, so time pressure should be rare and clearly signposted. A short preparation sequence can create urgency, but it should not require fast mouse movement or pixel-perfect clicks. Prefer consequence and opportunity cost over reflex challenges.

## Sound and atmosphere

Sound should make the confined space and the unseen exterior feel alive: a soft engine, wind against the camper, rain on the roof, a cupboard rattle, the radio fading, animal movement, and distinct night sounds. Use silence deliberately. A sound can signal a possible event, but avoid using audio alone for essential information. Keep music sparse and restrained so the camper ambience remains central.

## What the finished game should avoid

- An open-world map that requires large volumes of scenery and movement content.
- Combat as the default answer to danger.
- A large generic inventory grid that ignores the camper's physical layout.
- Many passengers at once, which would weaken the close social pressure.
- Random punishment without clues, counterplay, or a comprehensible rule.
- Tiny, muddy sprites that cannot be identified at the normal camera distance.
- Visible player hands, arms, or body parts in the first-person view.
- New objects with no physical home, interaction purpose, or readable feedback.

## Definition of a successful final experience

A new player can understand the camper and its resource layout without reading a manual. Over several days, they learn that travel, searching, care, and trust all compete for limited energy and supplies. They remember the person they let in, the item they saved, the sound they ignored, or the night the dog warned them in time. The cabin looks and feels consistent, the outside world is compelling through a few carefully made views, and every new resource or event belongs to a coherent survival rule. The game can sustain a thoughtful player for 60 days or more while still making one bad evening feel consequential.
