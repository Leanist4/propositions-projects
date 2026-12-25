# Proposal: what a complete run of the flow skills left without a rule

## Why

The `flow` plugin had been read many times and never run from beginning to end (#178, point 8). A run on a made-up article
shows what readers of the texts do not see: what one skill hands on that the next one cannot use.

## The run

- The article is invented: how a small workshop fires its kiln, four sections and two appendices, one with a proof, with a
  ledger of 42 propositions. It is in no file of this repository.
- One agent did the eight steps in order: `flow-draft`, `flow-status`, the readings of `prop-proofread`, `flow-revise`,
  `flow-approve`, `flow-write`, `flow-sync` after the text was edited, and `flow-status` again.
- At the end `propositions flow check` reports version 2, 38 positions and no problem.
- What was shorter than a real use: the same agent wrote the readers' reports, which fresh readers write in use; version 2
  had no sentence check; the author's replies were written beforehand; the agreement check covered three ideas.

## What Changes

Each point was looked up in the texts before it was changed.

- `docs/FLOW.md`: an abstract is outside the flow; the role of an assumption, a method, an environment and a figure; a
  finding answered by a change at another place; a range follows the order of the file; who records a changed environment.
- `flow-draft` lists a claim that only the abstract makes.
- `flow-revise` proposes the notes for paragraphs and destinations, takes the comments of one message one by one, carries
  sources along with their content, and gives a reason only where the flow or the base text holds it.
- `flow-approve` says that a bare "yes" is not recorded, and which ideas have no paragraph note.
- `flow-write` keeps a locator in text that is kept.
- `flow-sync` lists the other positions that still say what a changed one said, asks about each environment by name, and
  records its change in `WRITING.md`.
- The sentence check does not ask the body of an environment for one proposition.

## Choices made here

- No role is added: the nine words stay, and a table says which one is taken.
- A bare "yes" stays no approval, as the five exclusions have it. What changes is that the author is told before replying.
- `flow-sync` proposes nothing for the other positions it lists: its proposals come from the agreement report only.
- An abstract stays outside, as the section on markers has had it. The author writes it; no skill checks it against the flow.

## Not in this change

- A run on a real article, and readings by fresh readers.

## Impact

- Affected specs: `flow-file`, `flow-skills`. Text only: no code and no version changes.
