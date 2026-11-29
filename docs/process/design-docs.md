# Design Docs

A design doc gets an idea far enough to prototype it. It is not a spec. Most designs change on the first playable build, so a doc that pins every detail before then describes a game that never ships.

We work prototype first: sketch the idea, build the smallest version that can be played, then let play decide what the design becomes.

## What a design doc holds

- **The idea.** What the player gets, in a sentence or two.
- **The shape.** The rough pieces and how they connect: a short list, a table, a sketch.
- **The questions.** What the prototype has to answer. These are the point of the doc.
- **The first slice.** The smallest playable version that can answer them.

## What it leaves out

- Exact numbers, costs, and tuning. Play sets these.
- Class names, save fields, and code structure. The build decides these.
- Every edge case. The prototype finds the ones that matter.
- Reasoning written out at length. It belongs in the ticket thread.

A page or less is the right length. If it runs longer, part of it is a spec.

## Where it lives

The design doc belongs to the `spec` or `spike` ticket that asks the question, as a linked document. It does not get a wiki page. [The wiki describes the game that exists](../INDEX.md), so the page for a feature is written once the feature is built, and it describes what was built rather than what was planned.

A choice worth remembering after the build becomes a decision record in [Spikes](../spikes/INDEX.md).

## The loop

1. Write the idea, the shape, the questions, and the first slice.
2. File build tickets for the first slice only.
3. Build it and play it.
4. Answer the questions from play. Change the design to match what the build showed.
5. Repeat until the feature feels right, then write its wiki page.

A design that changes on first play has done its job. The doc is a starting point, and the prototype has the final say.
