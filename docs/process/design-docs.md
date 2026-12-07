# Design Docs

A design doc gets an idea far enough to prototype it. It is not a spec. Most designs change on the first playable build, so a doc that pins every detail before then describes a game that never ships.

We work prototype first: sketch the idea, build the smallest version that can be played, then let play decide what the design becomes.

## The sections

Every new spike uses the same sections, in this order, so a reader always knows where to look:

| Section | Holds |
|---|---|
| TL;DR | A short paragraph of short sentences: why the spike exists, then its main conclusions. |
| Problem | A short paragraph on what prompted the spike. |
| Answer | The design, decision or finding, stated as rules and grouped under a few topic headings. Reasons go in Why. |
| Why | Short paragraphs, one reason each, under the Answer's topic headings in the same order. |
| Alternatives | Optional. What was weighed and dropped. |
| Open Questions | Optional, the last section of the argument. What play or a later spike must settle. |
| Terms | Optional appendix, at the very end. The formal definition of each term. |

The sections run from least to most detail. Each term gets a casual definition in the sentence where it first appears, and its formal definition in Terms.

Write in prose. A table holds things that compare, such as upgrades, options or metrics; a list holds only items that are truly parallel. Reasoning goes in paragraphs, not bullets.

Settle what can be settled before writing, in the ticket thread or with the maintainer, and keep Open Questions for what only play or a later spike can answer.

Spikes written before this format keep their own shape, as records of their date.

## What it leaves out

- Settled numbers, costs, and tuning. Play sets these; a spike may give starting points, marked as tuning.
- Class names, save fields, and code structure. The build decides these.
- Edge cases the design does not depend on. The prototype finds the ones that matter; the ones the design depends on are If rules in the Answer.
- Reasoning beyond the short paragraphs of Why. The rest belongs in the ticket thread.

A page or less is the right length. If it runs longer, part of it is a spec.

## Where it lives

In [Spikes](../spikes/INDEX.md), linked from the `spec` or `spike` ticket. Spikes are working notes. The main wiki, pages like [Ball](../ball/INDEX.md) or [Shop](../shop/INDEX.md), describes the game that exists, so a feature's page there is written once it is built. The spike stays as the record of how it started.

## The loop

1. Settle the open calls, then write the spike in its sections.
2. File build tickets for the smallest version that can be played.
3. Build it and play it.
4. Change the design to match what play showed.
5. Repeat until the feature feels right, then write its page in the main wiki.
6. Point the spike's links at the new page. A spike keeps its text as written. Its links are the exception: a link that went to an issue or another spike moves to the wiki page once one exists.

A design that changes on first play has done its job. The doc is a starting point, and the prototype has the final say.
