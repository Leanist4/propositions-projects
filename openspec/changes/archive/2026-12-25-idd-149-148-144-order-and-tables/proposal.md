# Proposal: the order of a flow, and the tables beside it

## Why

A flow that had passed several readings still had cases that were not framed, one topic in three places, a simple case
before the general one, and no trace of a contribution the author counts first (#148, #149). None of these was a rule,
so no reading was asked to look for them. An analogy with Schenker's analysis was to be written down (#144).

## What Changes

- `docs/FLOW.md` gives six properties of the order, each decidable, and three operations that change the order without
  changing the argument.
- `flow-reader` reports them with the eight kinds it has.
- `CONTRIBUTIONS.md` and `DISPLAYS.md` can stand beside a flow. They are checked against it and are no part of it.
- What an appendix takes over is a note at the beginning of the appendix in `SOURCES.md`, and nowhere else.
- The README explains the analogy.

## Choices the author made by accepting the recommendations

- Announcing a complete example that comes later is a kind of road map, not a third exception.
- The three operations are a first list, written for the author to change.
- A discussion section that recalls a result is not a return.
- The contributions are a table beside the flow, not a level above it. The rules for displays are the format's own and
  name the APA manual as their source.
- The analogy changes no format. A check that turns finished sentences back into a flow is a separate issue.

## Choices made here

- The two tables are files of their own, so that a reader of the flow, an approval and the commands are not touched.
- The appendix mapping uses the existing kind `> note:`, so that no command has to learn a new line.
- Every property the reader can meet falls under a kind it already reports, so the form of a report is unchanged. The
  reader still lists the questions that are open at the end and not one for every position.
- The seventh rule of #149, one version at a time, was already the last section of the format document.

## Impact

- Affected specs: `flow-file`, `flow-skills`. No code and no version changes.
- The source of the rules for displays was checked on APA Style's public pages and in the guide of the Purdue OWL, not
  in the manual itself.
