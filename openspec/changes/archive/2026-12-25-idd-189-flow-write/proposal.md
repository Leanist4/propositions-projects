# Proposal: flow:flow-write writes the sentences of an article from its flow

## Why

An approved flow had no skill that turns it into text (#189). The first time it was done, on an article of about a
thousand positions, eight things were decided on the spot. The records of that time say what goes wrong: 182 positions of
1,054 differed in substance from the flow after the first writing, and instructions to the writer did not prevent it.

## What Changes

- A sixth skill, `flow:flow-write`. A manuscript that exists and an article without text take one procedure.
- `WRITING.md` beside the flow: what the text was written from, the style rules, the environments, the changes of them
  since, the open places, and the positions the author has read.
- `docs/FLOW.md`: which side a change begins on once there is text; a paragraph with its topic sentence and a destination
  as section notes; when a locator is printed; and that a statement stands once.
- `flow:flow-revise` records a change of an environment beside the table, and writes the two notes on the author's word.
- `flow:flow-status` names `flow:flow-write` for a flow that stands as approved.
- The agreement check and `flow:flow-sync` take a placeholder and a topic sentence for no difference, and `flow:flow-sync`
  brings the paragraph notes of an idea into line with the positions it adds, moves or drops.

## Choices the author made by accepting the recommendations

- One procedure for rewriting and for writing from nothing.
- The table of environments is made once, before the first sentence; after that only changes are recorded.
- Claims, conditions, sources and order follow the flow; the wording of a sentence follows the manuscript.

## Choices made here

- It is a skill of the `flow` plugin, since the format of a flow is written there and `propositions:prop-write` reads none.
- The paragraphs are section notes of `SOURCES.md` and not a new level of `FLOW.md`. The author asked for a level of
  paragraphs with topic sentences; a new kind of line would change the format, the commands and every flow there is, and
  the reader of a flow would be given two sentences for one idea. The notes hold the same content.
- The writer does not judge its own text. The agreement check of `propositions:prop-proofread` does, by another reader.
- The style rules are a list the author gives. The skill reads no list from another plugin by itself.
- A flow that is not approved can be written from as a working draft, when the author says so; nothing is approved by it.
- A manuscript is rewritten in place, so its present revision or a copy is named first. The plugin runs no version control.

## Not in this change

- A command that compares the bodies of environments, checks the citations or finds identifiers left in the text. The
  markers are checked by `propositions flow markers` (#191), which is not released.
- A trial on a real article.

## Impact

- Affected specs: `flow-file`, `flow-skills`, `flow-renumber`. No code and no version changes.
