## MODIFIED Requirements

### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md`, `SOURCES.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`, where the integer of a new name SHALL be one more than the largest integer of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` of the entries for that version already give, and 1 when there is neither, so that a missing number is not filled, a new name is never the name of a report that was already there, a name that a line `Read again in:` already gives is taken whether or not its report is in `readers/`, and no two lines `Read again in:` give the same name; a reading that answers a line `Read again in:` SHALL be saved under the name that line gives, and that is not a new name: the rule for a new name does not apply to it; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown, and the author's statement verbatim. Every heading of `DECISIONS.md` SHALL name one entry: when an entry with the same date, the same time of day when there is one, and the same version is already there, the heading of the new entry SHALL end with its count among them in brackets after the version, ` (2)` for the second and ` (3)` for the third, and a tag or a line that names an entry SHALL give its heading as written, the count included. An item of an entry SHALL be found by the heading of the entry and the position id, or the idea id and the word `point`, that it names, and the item of a position SHALL include the clause of `Read as:` that names that position, and the item of a point the clause of `Read as:` that names that point. An entry can hold more than one item for one position or point: a tag SHALL tell them apart by the description of each change before its heading, a changed point is shown by each of its items, and a finding of severity `HIGH` is answered by a change when any item found so names the report and quotes the question of that finding in its clause of `Read as:`; a finding whose question no such clause quotes is not answered by that change. In a tag, `and` SHALL join two changes only directly after the closing parenthesis of the heading of a change, and the description of a change SHALL hold no parenthesised heading. A reading SHALL be owed when a line `Read again in:` of an entry for the version gives its name, no line `Releases:` of a later entry names it, and its report is not in `readers/`. When a change ends the range of a reading that is owed, because an idea at an end of the range leaves the flow, the last end of the range now stands before the first, or the two ends of the range now stand in different parts of the flow, the main sections being one part and each appendix another, the entry that makes the change SHALL carry a line `Releases:` that names that report; the reading it names is no longer owed, the ideas of that range still in the flow count among the changed ideas of that entry, and the released name stays taken.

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
