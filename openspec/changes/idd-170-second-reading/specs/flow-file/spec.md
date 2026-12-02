## MODIFIED Requirements

### Requirement: Ideas and positions carry identifiers that are never reused

An idea id SHALL be one capital letter followed by an integer, optionally followed by one lower-case letter that marks an idea split off from, or inserted after, the idea with the same letter and integer. A position id SHALL be formed when the position is created, from the idea it is created in: the id of that idea without its lower-case letter, a period, and an integer. The prefix of a position id SHALL NOT change afterwards: a position that has moved to another idea stands under an idea whose id its own id need not begin with, and that SHALL NOT be reported as a format problem. Within one flow, every idea id SHALL be unique and every position id SHALL be unique. A position SHALL keep its id when it is reworded and when it moves to another idea. A new position SHALL take the next integer that has not been used for that letter and integer in the flow file or in the removed file. An id that has left the flow SHALL NOT be given to another position.

#### Scenario: A reworded position keeps its id

- **WHEN** the content of position `K3.4` is reworded in a revision
- **THEN** the line still begins `- K3.4 |`

#### Scenario: A new position takes an unused number

- **WHEN** a position is added to idea `K3b` and the ids `K3.1` to `K3.6` are in the flow file and `K3.7` is in the removed file
- **THEN** the new position is `K3.8`

##### Example: ids that are and are not well formed

| Id | Kind | Well formed | Notes |
| -- | ---- | ----------- | ----- |
| `K3` | idea | yes | |
| `K3b` | idea | yes | split off from K3 |
| `K03` | idea | yes | read as written; leading zeros are not removed |
| `k3` | idea | no | lower-case letter first |
| `K3.4` | position | yes | under K3 or K3b |
| `K3b.4` | position | no | a position id drops the lower-case letter |
| `K3.4a` | position | no | no letter after the number |

#### Scenario: A moved position keeps the prefix of the idea it was created in

- **WHEN** position `K3.6`, created under idea `K3`, is moved to idea `K4`
- **THEN** its line still begins `- K3.6 |`, now under `K4`, and the skill that reads the file reports no format problem for it

##### Example: positions and the ideas they stand under

| Position | Created under | Stands under | Format problem |
| -------- | ------------- | ------------ | -------------- |
| `K3.6` | `K3` | `K4` | none: the prefix stays that of the idea it was created in |
| `K3.9` | `K3b` | `K3b` | none: a position of `K3b` is written `K3.<integer>` |
| `K4.2` | `K4` | `K4` | none |

---
### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md`, `SOURCES.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`, where the integer of a new report SHALL be one more than the largest integer of the reports of that kind, scope and version already in `readers/`, and 1 when there is none, so that a missing number is not filled and a new name is never the name of a report that was already there; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown, and the author's statement verbatim.

#### Scenario: An approval entry holds its five things

- **WHEN** an approval is recorded
- **THEN** the appended entry gives the time with its offset, the version, the two SHA-256 values and the author's words, and every earlier entry of `APPROVALS.md` is unchanged

##### Example: report file names

| Reading | File name |
| ------- | --------- |
| first sequential reading of the main sections of version 3 | `v3-read-main-1.md` |
| second sequential reading of Appendix B of version 3 | `v3-read-appendix-B-2.md` |
| sentence check of ideas K1 to K9 of version 4 | `v4-sentences-K1-K9-1.md` |

#### Scenario: The next report of a scope is numbered after the largest

- **WHEN** `readers/` holds `v3-read-K3-K3-2.md` and no `v3-read-K3-K3-1.md`, and a reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, not `v3-read-K3-K3-2.md`

##### Example: the integer of the next report

| Reports of the scope `K3-K3` of version 3 in `readers/` | Name of the next report |
| ------------------------------------------------------- | ----------------------- |
| none | `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` |
| `v3-read-K3-K3-2.md` only | `v3-read-K3-K3-3.md` |
| `v3-read-K3-K3-1.md` and `v3-read-K3-K3-3.md` | `v3-read-K3-K3-4.md` |

---
### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the four kinds of line of the sources file, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

#### Scenario: A skill of the flow plugin names the format document

- **WHEN** the `SKILL.md` of a skill of the `flow` plugin is read
- **THEN** it names `docs/FLOW.md` of the plugin as the format and holds no table of the kinds of line or of the roles

#### Scenario: The agents state the line kinds as the document does

- **WHEN** the definitions of the agents that judge a flow are compared with `plugins/flow/docs/FLOW.md`
- **THEN** the five forms of line they state are, character for character, the five forms of the document

#### Scenario: Two skills name one place for an answered finding

- **WHEN** the `SKILL.md` of `flow:flow-approve` and of `flow:flow-status` are read
- **THEN** each refers to the last section of `docs/FLOW.md` for when a finding of severity `HIGH` counts as answered, and neither states the two cases itself

##### Example: when a finding of severity HIGH is answered

| What the records hold after `v3-read-main-1.md` found `HIGH` at `K3.4` | Answered |
| ---------------------------------------------------------------------- | -------- |
| the entry of `DECISIONS.md` that records the rewording of `K3.4` after the reading names `v3-read-main-1.md` | yes |
| an entry of `DECISIONS.md` records the author's word on that finding | yes |
| `K3.4` was reworded after the reading for another comment, and no entry names the report | no: the finding is listed with that change beside it |
| nothing about `K3.4` after the reading | no |
