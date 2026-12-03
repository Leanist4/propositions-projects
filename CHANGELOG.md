# Changelog

All notable changes to this repository are recorded here. The format follows
[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/). Versions are those of the
`propositions` plugin (`plugins/propositions/.claude-plugin/plugin.json`); earlier versions are
recorded in the git history and the issues they name.

## [Unreleased]

## [0.24.2] - 2026-12-03

The `flow` plugin (`plugins/flow/`) is 0.1.2 with this release; the two plugins change together,
as the entries below say. No skill is added or removed, and the command-line binary is the one
0.24.0 pins.

Pinned entry-point contract unchanged: no file under the root `scripts/`,
`plugins/propositions/scripts/`, `plugins/propositions/hooks/` or `Sources/` differs from 0.24.1.

### Changed

Issue 170, the items left open after 0.24.1. Shown the list of them on 2026-12-03, the maintainer
answered 「沒問題，照著你的方式改就好」: change them in the way proposed. Every rule below was written
by the coordinator under that answer. None of them is a choice the maintainer made among options,
and each can be changed. They touch `flow:flow-draft`, `flow:flow-revise`, `flow:flow-status`,
`flow:flow-approve` and `propositions:prop-proofread`, with the agent
`propositions:flow-sentence-checker`, `propositions:prop-annotate`, and the state table that
`propositions:prop-status` and `propositions:prop-all` share.

## [0.24.1] - 2026-12-03

The `flow` plugin (`plugins/flow/`) is 0.1.1 with this release; the two plugins change together,
as the entries below say. No skill is added or removed, and the command-line binary is the one
0.24.0 pins.

### Changed

Issue 170. Three kinds of change are kept apart below: the choices the maintainer made, what
answers the findings of the readers, and readings that the records did not settle.

The maintainer's nine choices of 2026-12-03:

- `propositions:prop-annotate` annotates in batches a ledger of 100 propositions or more, or one
  not in reading order; it no longer says "about 100". The state table of `prop-status` and
  `prop-all` says the same.
- `flow:flow-status` gives each of the four conditions of a version in full, in the words of the
  last section of `plugins/flow/docs/FLOW.md`; a flow with no idea before its first appendix line
  needs no reading of main sections, there and in `propositions:prop-proofread`.
- The integer of a new report under `readers/` is one more than the largest integer of the reports
  of that kind, scope and version, not one more than their count, in the format document,
  `flow:flow-revise` and `propositions:prop-proofread`. Names that lines `Read again in:` already
  give count as well, as the third group below says.
- `propositions:prop-proofread` says in its general rule that nothing is saved in the cases its
  procedures list.
- When a finding of severity `HIGH` counts as answered is written in the format document, as
  `flow:flow-approve` already read it; `flow:flow-approve` and `flow:flow-status` refer to it.
- Adding a missing unit and removing a clause no source supports are corrections within a version,
  read again like any other change made after the version's sequential reading.
- `propositions:prop-proofread` dispatches each reader in the foreground and waits for it.
- Approval stated in the message that asks for `flow:flow-approve` is not recorded, as before; it
  is a row of the skill's table, and the reply says why the author is asked again.

The maintainer's two further choices of 2026-12-03, each among options the coordinator wrote (the
label of the option chosen, then the coordinator's description of it):

- Item 5 of the sentence check, when a sentence is named by the lines `Applied:` of more than one
  entry: 「每一則都要符合」, every entry whose `Applied:` names the sentence must be met; when they
  conflict, the checker reports `cannot-tell` and it goes to the author. Not chosen: 「照最後一則」,
  the last entry alone governs, and 「先不定」. `propositions:flow-sentence-checker` and the
  specification judge the sentence against those entries together: it meets item 5 when it does
  what each of them asks and nothing that none of them asks, and when they cannot all be met the
  author decides, the line giving `cannot-tell 5` if no item fails. The summary of item 5 in
  `propositions:prop-proofread` says the same in short, and that entries that cannot all be met
  give `cannot-tell 5` unless another item fails.
- The order in which `flow:flow-status` names the next skill: 「維持：先點名 flow-revise」, the order
  as it stands, a change or an item the version owes, the sequential reading, the reading of the
  corrections, a format problem, then the author's approval. Nothing changes in the skill.

What answers the findings of the readers (a second reading of the `flow` plugin and of judging a
flow, and two readers of the change made for it):

- `flow:flow-status` asks for the directory after reading the format document and before reading
  any file of the flow, stops at a directory without `FLOW.md` with a report of its own, and names
  one skill when more than one thing is missing; a complete version that is not approved names
  `flow:flow-approve` alone. Its specification no longer names `propositions:prop-proofread` for a
  version that still owes an item.
- `flow:flow-draft` keeps the agreement when the author's next reply gives only the date, names a
  skill from all the files that appeared before writing, and reports a stop in a form of its own.
- The format document: the prefix of a position id is fixed when the position is created, and the
  id table says where a position was created; one tag of a version names every change with its
  entry; a correction is of an error of fact, of mathematics or of citation, as the specification
  says.
- `flow:flow-revise` states once which entry a tag names, and stops without a flow file or a
  version, saying which of the two it lacks.
- `propositions:prop-proofread` says what it reads of a flow to route its work, gives its
  disclosure in every reply about a flow, the question it asks included, takes the request to
  read the corrected ideas again without asking for a part, and dispatches nothing when the
  directory has no `FLOW.md`. A reading that answers a line `Read again in:` is saved under the
  name that line gives; that is not a new name.
- The sentence checker's example of `cannot-tell 5` is a point that a line `Applied:` names, with
  no entry giving the author's words for the change.
- `flow:flow-approve` says that the last row of its table shows the first of the five exclusions.
- The template decisions file holds the entry that applied version 2, and its test reads every
  entry.

Readings that the records did not settle. They are readings, not decisions:

- a name that a line `Read again in:` already gives is taken whether or not its report is in
  `readers/`, so no two lines give the same name, and a name `propositions:prop-proofread`
  computed for a report of its own is computed again when it is taken at saving (the coordinator's
  reading);
- a change of a point is an item of its own under `Applied:` that says what was changed and names
  the entry of an owed item; `<idea id> point` alone does not show a change;
- item 5 of the sentence check applies only to a sentence that a line `Applied:` names;
- two rules of item 5 are the coordinator's, not the maintainer's choice: when the entries whose
  `Applied:` names a sentence cannot all be met and another item fails, the line is the finding of
  that item and its note names the entries; when one of several entries has no words of the
  author, item 5 does not hold if the sentence fails what another of them asks and otherwise cannot
  be told. How an author's decision on a conflict, or a withdrawn entry, reaches the next check is
  not written.

### Fixed

- `flow:flow-draft` no longer names `flow:flow-revise` for a directory that holds files of a flow
  but no `FLOW.md`. It writes nothing, says which files it found and names no skill, as
  `flow:flow-status` already does for the same directory; `flow:flow-revise` has no rule for a
  directory without `FLOW.md` (issue 142).

## [0.24.0] - 2026-12-02

The marketplace publishes a third plugin, `flow` 0.1.0 (`plugins/flow/`), for the flow of an
article: its plan written as the sequence of steps a reader takes (issue 142). Its four skills lay
out a flow (`flow:flow-draft`), make its next version from the author's comments
(`flow:flow-revise`), record the author's approval (`flow:flow-approve`) and say which version a
flow is at and what it still lacks (`flow:flow-status`). It depends on `propositions` and changes
none of its files. It ships no executable code: its skills check the files of a flow by reading them
and say in their output that no command checked them. Two of the four conditions of a complete
version concern readings: the main sections and each appendix of the flow have been read from the
top by readers who had read no earlier version, and every change made to `FLOW.md` after that
reading has been read again by another reader, one reading for each part of the flow that holds a
changed idea; the entry of `DECISIONS.md` that records such a change names, in one line
`Read again in:` for each part, the report that reading is saved as. An entry of `DECISIONS.md` is
headed by its date, the time of day with its UTC offset only when the conversation gives it, and
the version; no skill guesses a time or runs a command for one. Judging a flow is done by
`propositions:prop-proofread`, which this version of `propositions` extends.

### Added

- `propositions:prop-proofread` judges a flow with two more procedures, so that it hosts five: the
  sequential reading, in which a reader who has not seen the flow reads it from the top and reports
  findings of eight kinds, and the sentence check of every point and position of a range of ideas
  against five items. It saves their reports under `readers/` of the flow and changes no other
  file of the flow. A reading that answers a line `Read again in:` is saved under the name that line
  gives; when that name is already taken, the skill says that the reading has been made and saves
  a further one, under the next free integer, only when the author asks for one. A reply that is not
  a finished report, such as an empty one or a reading that does not end with its line `Read:`, is
  not saved: the author is shown what came back and told that it is to be run again.
- Two agents that only read, dispatched by those procedures: `propositions:flow-reader`, which
  reads the main sections, one appendix or a range of ideas, and
  `propositions:flow-sentence-checker`.
- `plugins/propositions/docs/SKILLS.md` has a row for a flow, and `plugins/flow/docs/SKILLS.md`
  gives the skill that answers each request about a flow.

Pinned entry-point contract unchanged: no root `scripts/` path, report format or exit code changed.

## [0.23.0] - 2026-12-02

The nine skills of the `propositions` plugin are divided into eighteen, one for each request a user
makes (issue 165). `plugins/propositions/docs/SKILLS.md` lists them by what they work on.

### Added

- `propositions:prop-validate` also runs the validator of verification records,
  `validate-verification.py`, when the ledger directory holds `verification.jsonl`.

### Changed

- `propositions:prop-proofread` no longer fixes anything after the walk over the ledger: it records
  its findings, and fixing the ones the author names is `propositions:prop-fix`.
- The readability sweep of a section, now a procedure of `propositions:prop-proofread`, lists where a
  reader stalls and rewrites nothing; rewriting the stalls the author names is
  `propositions:prop-fix`.
- Reporting how far a manuscript has got and running its next steps are two skills:
  `propositions:prop-status` reports the state and invokes no skill, and `propositions:prop-all` runs
  the next steps.

### Removed

- The skill names `prop-ledger`, `prop-construct`, `prop-construct-batch`, `prop-outline`,
  `prop-analyze`, `prop-clarity-audit` and `prop-manuscript-audit`, and the labels Operation A,
  Operation B, Operation C and Operation D of the ledger skill. Typing a removed name gives no
  skill; there is no redirect. The table below gives, for each removed name and each of its modes
  or operations, the skill that now does it, together with the two parts that left skills that
  keep their names.

| Old skill | Mode or operation | New skill |
|---|---|---|
| `prop-ledger` | Operation A: validate the ledger (R1-R13), with the citation-direction check (`cite-order`) | `propositions:prop-validate` |
| `prop-ledger` | Operation B: refresh the locations that drifted | `propositions:prop-sync` |
| `prop-ledger` | Operation C: extract (it already pointed to the extraction skill) | `propositions:prop-extract` |
| `prop-ledger` | Operation D: onboard a manuscript that has no ledger | `propositions:prop-onboard` |
| `prop-construct` | annotate mode | `propositions:prop-annotate` |
| `prop-construct` | explain mode | `propositions:prop-structure` |
| `prop-construct` | next mode | `propositions:prop-next` |
| `prop-construct` | write mode, including writing from an approved outline record | `propositions:prop-write` |
| `prop-construct` | reorganize mode | `propositions:prop-reorganize` |
| `prop-construct-batch` | the batched path (reading order, split, subagents, merge) | `propositions:prop-annotate` |
| `prop-construct-batch` | moves only | `propositions:prop-annotate` |
| `prop-outline` | derive | `propositions:prop-outline-draft` |
| `prop-outline` | draft | `propositions:prop-outline-draft` |
| `prop-outline` | revise | `propositions:prop-outline-revise` |
| `prop-outline` | check (the premise check) | `propositions:prop-proofread`, and `propositions:prop-approve` before it shows an outline for approval |
| `prop-outline` | approve | `propositions:prop-approve` |
| `prop-outline` | status | `propositions:prop-status` |
| `prop-analyze` | determine the state, and the read-out | `propositions:prop-status` |
| `prop-analyze` | act on the state | `propositions:prop-all` |
| `prop-clarity-audit` | reactive: the passage the author points at | `propositions:prop-clarify` |
| `prop-clarity-audit` | proactive: sweep a section for stumbles | `propositions:prop-proofread` (the readability sweep lists them), then `propositions:prop-fix` for the ones the author names |
| `prop-clarity-audit` | organize: tidy a long passage | `propositions:prop-clarify` |
| `prop-manuscript-audit` | the audit: run it, read the report, triage each item | `propositions:prop-audit` |
| `prop-extract` | revision mode: bring the ledger up to a revised manuscript | `propositions:prop-sync` |
| `prop-proofread` | Step 5: ship the fixes | `propositions:prop-fix` |
