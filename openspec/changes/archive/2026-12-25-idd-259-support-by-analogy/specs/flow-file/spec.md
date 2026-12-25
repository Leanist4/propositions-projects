## MODIFIED Requirements

### Requirement: The flow file holds only what a reader is given

`FLOW.md` SHALL hold nothing that a reader of the flow is not to see: no source of a position, no note about a section, no version, no field, no record of a decision. Those SHALL be kept in the file `SOURCES.md` beside it, which SHALL consist only of lines of these five kinds:

| Kind | Form |
| --- | --- |
| version | `> version: <integer>`, the first line, once |
| field | `> field: <text>`, the line after the version line, when there is one |
| section | the section line of `FLOW.md`, repeated as written |
| section note | `> enters with: <text>`, `> hands on: <text>`, `> note: <text>` or `> displays: <text>`, one line each, after a section line |
| source | `- <position id> \| <sources>` |

`SOURCES.md` SHALL hold exactly one source line for every position of `FLOW.md` and no source line for an id that `FLOW.md` lacks, in the order of `FLOW.md`. The sources of a position name where its content comes from (a ledger proposition id, a place in the manuscript, a cited work with its page), and hold the word `new` when the content is in no base text, the words `author to decide` when the author has a decision to make about it, a part `analogy: <the direct evidence that is missing>` when the step is marked as supported only by analogy, and one tag `v<integer>: <what changed>` for each version that changed it. A reader of the flow SHALL be given `FLOW.md` and SHALL NOT be given `SOURCES.md`; no command is needed to prepare what the reader is given.

#### Scenario: Every position has one source line

- **WHEN** `FLOW.md` holds the positions `K3.1`, `K3.2` and `K3.4`
- **THEN** `SOURCES.md` holds one source line for each of the three, in that order, and none for `K3.3`

##### Example: lines of the two files side by side

| Line of `FLOW.md` | Line of `SOURCES.md` |
| ----------------- | -------------------- |
| (none) | `> version: 3` |
| `# Section 2. Setting` | `# Section 2. Setting` |
| (none) | `> hands on: To Section 3: the withdrawal date.` |
| `## K3 Why the timetable changed` | (none) |
| `> point: The timetable changed because the second ferry was withdrawn.` | (none) |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | `- K3.4 \| ledger: 0198f3a2; v3: reworded (2026-12-02, version 3)` |
| `- K3.8 \| transition \| The next section asks what replaced it.` | `- K3.8 \| new; v3: added (2026-12-02, version 3)` |

#### Scenario: A position without a source line is reported

- **WHEN** a skill reads a flow whose `FLOW.md` holds `K3.8` and whose `SOURCES.md` has no line for `K3.8`
- **THEN** it reports `K3.8` as having no source line and says that no command checked the two files against each other

---
### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the five kinds of line of the sources file, support by analogy and when it is marked, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, version 1 as `flow:flow-draft` writes it included, where the words of each condition end (the text of its numbered item up to the first colon), and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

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

## ADDED Requirements

### Requirement: The field line records the field in the author's words

The second line of `SOURCES.md` MAY be a field line, `> field: <text>`, which gives the field of the manuscript or the conventions the author names for it, in the author's words and on one line. It SHALL stand directly after the version line and nowhere else, and SHALL NOT stand in `FLOW.md`. It SHALL be written, changed or taken out only on the author's word. A flow without a field line is in the format, and everything the skills do for it is what they do without this requirement. The field line decides one thing, whether steps supported only by analogy are marked.

#### Scenario: A flow without a field line

- **WHEN** the line after the version line of `SOURCES.md` is a section line
- **THEN** no format problem is reported for it and no step is marked as supported only by analogy

---
### Requirement: A step supported only by analogy is marked where the field does not accept it

A step is supported only by analogy when no position of the flow gives direct evidence for its claim and either the study the step cites is about another construct, population or outcome than the claim and the text gives no direct link between the two, or the step says that the reasoning is the same as elsewhere and does not give it. A position of role `example` that only illustrates a claim is not such a step. Steps SHALL be marked only when the field line says that analogy is not accepted, which it does in two cases: it names psychology or a field of psychology and does not say that analogy is accepted, or it says in its own words that analogy is not accepted as support. In every other case, and in a flow without a field line, no step SHALL be marked.

The mark SHALL be one part of the source line of the step, `analogy: <the direct evidence that is missing>`, without a semicolon, after the sources and before the tags, and the step SHALL also be listed with that evidence under `Left for the author:` of the entry of the run that marks it. A mark SHALL change no line of `FLOW.md`; it is not a change of the position, has no tag, is not an item under `Applied:` and calls for no line `Read again in:`. A step SHALL NOT be removed, moved or reworded because of its mark without the author's word.

A mark is open until the author settles it: the step is changed on the author's word so that it no longer rests only on analogy, and the same change takes the mark out; or an entry of `DECISIONS.md` records the author's words that the step stays as it is and names the position under `Read as:`, and the mark stays and is no longer open, until a later entry records a change of the position. When the field line is changed or taken out so that it no longer says that analogy is not accepted, every mark SHALL be taken out in the same run. An open mark is not one of the four conditions of a complete version and does not prevent an approval.

#### Scenario: A hypothesis in psychology rests on a study of something else

- **WHEN** the field line is `> field: psychology`, a claim says that passengers who choose their seat judge the crossing as shorter, and its one supporting position cites a study in which office workers chose their music
- **THEN** the source line of that position holds a part `analogy:` that names the direct evidence that is missing, and its line in `FLOW.md` is unchanged

##### Example: field lines and whether analogy is marked

| Second line of `SOURCES.md` | Steps supported only by analogy are marked |
| --------------------------- | ------------------------------------------ |
| `> field: psychology` | yes |
| `> field: social psychology, three experiments` | yes |
| `> field: transport studies; an analogy is not accepted as support for a hypothesis` | yes |
| `> field: psychology; this article may argue by analogy` | no |
| `> field: mathematics` | no |
| `# Section 1. Setting`, there being no field line | no |

##### Example: steps with a mark

The field line is `> field: psychology`.

| Line of `FLOW.md` | Line of `SOURCES.md` |
| ----------------- | -------------------- |
| `- P3.1 \| claim \| Passengers who choose their seat judge the crossing as shorter.` | `- P3.1 \| manuscript: Section 2, fourth paragraph` |
| `- P3.2 \| support \| Office workers who chose their music judged a task as shorter.` | `- P3.2 \| manuscript: Section 2, fourth paragraph; analogy: a study in which passengers choose their seat and judge the length of the crossing` |
| `- P4.2 \| support \| The reasoning is the same as for the first hypothesis.` | `- P4.2 \| manuscript: Section 2, fifth paragraph; analogy: the reasoning for this hypothesis, written out, and a study of the fare` |

#### Scenario: The author keeps a marked step

- **WHEN** the source line of `P3.2` holds a mark and the author says that the step stays as it is
- **THEN** an entry of `DECISIONS.md` records those words and names `P3.2` under `Read as:`, the mark stays in the source line, and the mark is no longer listed as open
