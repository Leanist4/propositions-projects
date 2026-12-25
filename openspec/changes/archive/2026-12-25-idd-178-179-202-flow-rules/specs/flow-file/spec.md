## ADDED Requirements

### Requirement: A flow in an earlier format is a base text

No skill SHALL convert a flow written before this format, one whose `FLOW.md` holds the version, notes about sections or sources and which has no `SOURCES.md`. Such a flow SHALL be a base text for `flow:flow-draft`: the new flow has a directory of its own, begins at version 1, and has an empty `REMOVED.md`, no report and no approval; the earlier files are not changed. The four conditions SHALL be asked of the versions of the new flow and not of those of the earlier one, and no id of the earlier flow has to stand in the new files. A note SHALL go under the section it speaks of, judged by what it says; comment lines, separating rules, version tags and the marks `new` and `author to decide` SHALL NOT be carried over, and the new flow SHALL mark its own positions; a mention of an earlier id SHALL be changed to the id its content has in the new flow; and text that belongs to no section SHALL stay in the earlier file. The first entry of the new `DECISIONS.md` SHALL list the notes that were moved, the mentions that were changed or whose content is in no position, and the earlier file that holds the text not carried over.

#### Scenario: An earlier flow of seven versions is taken up

- **WHEN** `flow:flow-draft` lays out a flow from an earlier `FLOW.md` that holds `> version: 7` and no `SOURCES.md` stands beside it
- **THEN** the new flow, in another directory, is at version 1, no condition is asked about versions 2 to 7, and the earlier file is byte for byte what it was

##### Example: what is carried over from an earlier flow

| In the earlier flow | In the new flow |
| ------------------- | --------------- |
| `> version: 7` in `FLOW.md` | `> version: 1` in the new `SOURCES.md` |
| `> enters with: the two timetables.`, before the line `# Section 3. Results` and speaking of Section 3 | the same note under `# Section 3. Results`, listed in the first entry |
| `<!-- end of part 1 -->`, or a line `---` | nothing |
| a list of the changes made in versions 2 to 7 | nothing; the first entry names the earlier file that holds it |

## MODIFIED Requirements

### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md`, `SOURCES.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`, where the integer of a new name SHALL be one more than the largest integer of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` of the entries for that version already give, and 1 when there is neither, so that a missing number is not filled, a new name is never the name of a report that was already there, a name that a line `Read again in:` already gives is taken whether or not its report is in `readers/`, and no two lines `Read again in:` give the same name; a reading that answers a line `Read again in:` SHALL be saved under the name that line gives, and that is not a new name: the rule for a new name does not apply to it; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown, and the author's statement verbatim. Every heading of `DECISIONS.md` SHALL name one entry: when an entry with the same date, the same time of day when there is one, and the same version is already there, the heading of the new entry SHALL end with its count among them in brackets after the version, ` (2)` for the second and ` (3)` for the third, and a tag or a line that names an entry SHALL give its heading as written, the count included. An item of an entry SHALL be found by the heading of the entry and the position id, or the idea id and the word `point`, that it names, and the item of a position SHALL include the clause of `Read as:` that names that position, and the item of a point the clause of `Read as:` that names that point. An entry can hold more than one item for one position or point: a tag SHALL tell them apart by the description of each change before its heading, a changed point is shown by each of its items, and a finding of severity `HIGH` is answered by a change when any item found so names the report and quotes the question of that finding in its clause of `Read as:`; a finding whose question no such clause quotes is not answered by that change. In a tag, `and` SHALL join two changes only directly after the closing parenthesis of the heading of a change, and the description of a change SHALL hold no parenthesised heading. A reading SHALL be owed when a line `Read again in:` of an entry for the version gives its name, no line `Releases:` of a later entry names it, and its report is not in `readers/`. When a change ends the range of a reading that is owed, because an idea at an end of the range leaves the flow, the last end of the range now stands before the first, or the two ends of the range now stand in different parts of the flow, the main sections being one part and each appendix another, the entry that makes the change SHALL carry a line `Releases:` that names that report; the reading it names is no longer owed, the ideas of that range still in the flow count among the changed ideas of that entry, and the released name stays taken. Words of the author that settle a conflict or withdraw a request and also ask for a change SHALL be recorded as the section "Words that both settle and ask" of `plugins/flow/docs/FLOW.md` says: the settlement or the withdrawal always in an entry of the current version, the request only as an item of its own kind.

#### Scenario: An approval entry holds its five things

- **WHEN** an approval is recorded
- **THEN** the appended entry gives the time with its offset, the version, the two SHA-256 values and the author's words, and every earlier entry of `APPROVALS.md` is unchanged

##### Example: an approval entry

| Line of the entry | What it holds |
| ----------------- | ------------- |
| `## approval 2026-12-02 15:40 +08:00` | the time with its UTC offset |
| `- version: 4` | the version |
| `- FLOW.md: 9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5` | the SHA-256 of `FLOW.md` as shown |
| `- SOURCES.md: 4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | the SHA-256 of `SOURCES.md` as shown |
| `- Author's statement:` and, under it, `  > I approve this flow.` | the author's statement verbatim |

##### Example: report file names

| Reading | File name |
| ------- | --------- |
| first sequential reading of the main sections of version 3 | `v3-read-main-1.md` |
| second sequential reading of Appendix B of version 3 | `v3-read-appendix-B-2.md` |
| sentence check of ideas K1 to K9 of version 4 | `v4-sentences-K1-K9-1.md` |

#### Scenario: The next report of a scope is numbered after the largest

- **WHEN** `readers/` holds `v3-read-K3-K3-2.md` and no `v3-read-K3-K3-1.md`, no line `Read again in:` already gives a name of that kind, scope and version with a larger integer, and a reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, not `v3-read-K3-K3-2.md`

#### Scenario: A name that a line Read again in already gives is taken

- **WHEN** `readers/` holds `v3-read-K3-K3-1.md`, a line `Read again in:` of an entry for version 3 already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/`, and a new reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, and no second line `Read again in:` gives `v3-read-K3-K3-2.md`

##### Example: the integer of the next report

| Reports of the scope `K3-K3` of version 3 in `readers/`, and names that lines `Read again in:` already give | Name of the next report |
| ------------------------------------------------------- | ----------------------- |
| none | `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` |
| `v3-read-K3-K3-2.md` only | `v3-read-K3-K3-3.md` |
| `v3-read-K3-K3-1.md` and `v3-read-K3-K3-3.md` | `v3-read-K3-K3-4.md` |
| `v3-read-K3-K3-1.md`, and a line `Read again in:` already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/` | `v3-read-K3-K3-3.md` |

#### Scenario: A reading that answers a line Read again in is saved under the name the line gives

- **WHEN** a line `Read again in:` of an entry for version 3 gives `v3-read-K3-K3-1.md`, `readers/` holds `v3-read-K3-K3-2.md`, and the reading that answers the line is saved
- **THEN** it is saved as `v3-read-K3-K3-1.md`, not under a new name

##### Example: the name a reading is saved under

| The reading | `readers/` holds | Saved as |
| ----------- | ---------------- | -------- |
| the reading that answers a line `Read again in:` giving `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` | `v3-read-K3-K3-1.md` |
| a new reading of `K3` to `K3`, when no line `Read again in:` gives a name of that scope | `v3-read-K3-K3-2.md` | `v3-read-K3-K3-3.md` |

#### Scenario: Two entries of one minute and one version have different headings

- **WHEN** `DECISIONS.md` holds an entry headed `2026-11-30 10:15 +08:00, version 2` and a second entry of version 2 is written in the same minute
- **THEN** the second is headed `2026-11-30 10:15 +08:00, version 2 (2)`, and a tag that names it gives `(2026-11-30 10:15 +08:00, version 2 (2))`

##### Example: headings of entries of one minute and one version

| Entries already headed `2026-11-30 10:15 +08:00, version 2` | Heading of the new entry |
| ----------------------------------------------------------- | ------------------------ |
| none | `## 2026-11-30 10:15 +08:00, version 2` |
| one | `## 2026-11-30 10:15 +08:00, version 2 (2)` |
| two | `## 2026-11-30 10:15 +08:00, version 2 (3)` |

#### Scenario: A tag joins two changes only after a heading

- **WHEN** a source line holds `v3: reworded to add the date and the fare (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))`
- **THEN** the tag names two changes: `reworded to add the date and the fare`, whose `and` is part of its description, and `moved to K4`

##### Example: the changes a tag names

| Tag | Changes it names |
| --- | ---------------- |
| `v3: reworded (2026-12-02, version 3)` | one |
| `v3: reworded to add the date and the fare (2026-12-02, version 3)` | one: the `and` is inside the description |
| `v3: reworded (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))` | two |

#### Scenario: A reading whose range left the flow is released

- **WHEN** an entry of version 3 gives `Read again in: v3-read-K3-K3-1.md`, `readers/` does not hold that report, and a later entry of version 3 removes the positions of `K3`, so that idea `K3` leaves the flow
- **THEN** the later entry carries `- Releases: v3-read-K3-K3-1.md` and a line `Read again in:` for the ideas on either side of where `K3` stood, and no later line `Read again in:` gives `v3-read-K3-K3-1.md`

##### Example: readings released and readings still owed

| Line `Read again in:` of an earlier entry | What a later entry of version 3 did | Line `Releases:` of the later entry |
| ----------------------------------------- | ----------------------------------- | ----------------------------------- |
| `v3-read-K3-K3-1.md` | removed the positions of `K3`, so that `K3` left the flow | `- Releases: v3-read-K3-K3-1.md` |
| `v3-read-K3-K5-1.md` | moved idea `K5` before `K3` | `- Releases: v3-read-K3-K5-1.md` |
| `v3-read-K3-K5-1.md` | reworded `K4.2` | none |
| `v3-read-K3-K5-1.md` | moved idea `K5` into Appendix A, so that the two ends of the range stand in different parts | `- Releases: v3-read-K3-K5-1.md` |
| `v3-read-K3-K5-1.md`, which an entry before the later one already released | removed the positions of `K3`, so that `K3` left the flow | none |

### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the five kinds of line of the sources file, support by analogy and when it is marked, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, version 1 as `flow:flow-draft` writes it and the content of it that is not yet settled included, a flow in an earlier format, where the words of each condition end (the text of its numbered item up to the first colon), and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

#### Scenario: A skill of the flow plugin names the format document

- **WHEN** the `SKILL.md` of a skill of the `flow` plugin is read
- **THEN** it names `docs/FLOW.md` of the plugin as the format and holds no table of the kinds of line or of the roles

##### Example: what a skill of the flow plugin holds about the format

| Text in a `SKILL.md` of the `flow` plugin | Allowed |
| ----------------------------------------- | ------- |
| `First read ${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md, the format of a flow and of the files beside it.` | yes: it names the document |
| `Decide each from the records, as the last section of the format document says.` | yes: it refers to the document |
| a table whose rows give `title`, `section`, `idea`, `point` and `position` with their forms | no: it restates the kinds of line |
| a table of the nine roles with what each position does | no: it restates the roles |

#### Scenario: The agents state the line kinds as the document does

- **WHEN** the definitions of the agents that judge a flow are compared with `plugins/flow/docs/FLOW.md`
- **THEN** the five forms of line they state are, character for character, the five forms of the document

##### Example: forms of line in the document and in an agent

| Kind | Form in `plugins/flow/docs/FLOW.md` | Form in `propositions:flow-reader` |
| ---- | ----------------------------------- | ---------------------------------- |
| idea | `## <idea id> <name>` | `## <idea id> <name>` |
| point | `> point: <one proposition>` | `> point: <one proposition>` |
| position | `- <position id> \| <role> \| <content>` | `- <position id> \| <role> \| <content>` |

#### Scenario: Two skills name one place for an answered finding

- **WHEN** the `SKILL.md` of `flow:flow-approve` and of `flow:flow-status` are read
- **THEN** each refers to the last section of `docs/FLOW.md` for when a finding of severity `HIGH` counts as answered, and neither states the two cases itself

##### Example: how a skill refers to an answered finding

| Sentence in `flow-approve` or `flow-status` | Allowed |
| ------------------------------------------- | ------- |
| "the findings of severity HIGH that are not answered, as the last section of the format document defines it" | yes: it refers to the document |
| "a finding is answered when the position it names was changed after the reading in answer to it" | no: it states a case itself |

##### Example: when a finding of severity HIGH is answered

| What the records hold after `v3-read-main-1.md` found `HIGH` at `K3.4` | Answered |
| ---------------------------------------------------------------------- | -------- |
| the clause of `Read as:` for `K3.4` in the entry that records its rewording after the reading names `v3-read-main-1.md` and quotes the finding's question | yes |
| the report holds two `HIGH` findings at `K3.4`, and the clause quotes the question of one | only that one |
| an entry of `DECISIONS.md` records the author's word on that finding | yes |
| `K3.4` was reworded after the reading for another comment, and no entry names the report | no: the finding is listed with that change beside it |
| nothing about `K3.4` after the reading | no |
