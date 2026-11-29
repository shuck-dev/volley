# Design Docs

A design doc gets an idea far enough to prototype it. It is not a spec. Most designs change on the first playable build, so a doc that pins every detail before then describes a game that never ships.

We work prototype first: sketch the idea, build the smallest version that can be played, then let play decide what the design becomes.

## What a design doc holds

- **The idea.** What the player gets, in a sentence or two.
- **The shape.** The rough pieces and how they connect: a short list, a table, a sketch.
- **The first slice.** The smallest version that can be played.

Open questions do not go in the doc. Raise them in the ticket thread or with the maintainer, settle them, and write down the answer.

## What it leaves out

- Exact numbers, costs, and tuning. Play sets these.
- Class names, save fields, and code structure. The build decides these.
- Every edge case. The prototype finds the ones that matter.
- Reasoning written out at length. It belongs in the ticket thread.

A page or less is the right length. If it runs longer, part of it is a spec.

## Where it lives

In [Spikes](../spikes/INDEX.md), linked from the `spec` or `spike` ticket. Spikes are working notes. The main wiki, pages like [Ball](../ball/INDEX.md) or [Shop](../shop/INDEX.md), describes the game that exists, so a feature's page there is written once it is built. The spike stays as the record of how it started.

## The loop

1. Settle the open calls, then write the idea, the shape, and the first slice.
2. File build tickets for the first slice only.
3. Build it and play it.
4. Change the design to match what play showed.
5. Repeat until the feature feels right, then write its page in the main wiki.

A design that changes on first play has done its job. The doc is a starting point, and the prototype has the final say.
