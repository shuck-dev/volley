# Audio tech pipeline

How the bible's sound lives inside Godot: how the score plays in the game, at high level. The specifics get argued through with whoever wires it; the pipeline holds the position, not the spec.

## How the score plays

The score is composed, not procedurally generated. The composer sets the deliverables and the mix targets. The composer's piano reduction is the working track, and the full score replaces it when it lands (see the [bible's](bible.md) Form section).

Stems by family, when the full version arrives, so the mix can branch by venue or by half without re-rendering. The exact stem layout, the bus graph, the import format, the file conventions: all of these get settled when the wiring work is picked up.

## What we are not building

No middleware (Wwise, FMOD). Godot's native audio is enough for the surface area. No procedural generation. No adaptive layering driven by gameplay state. The score is composed; the engine plays it.
