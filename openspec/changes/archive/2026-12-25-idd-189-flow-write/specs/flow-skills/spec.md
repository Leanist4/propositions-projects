## ADDED Requirements

### Requirement: The article is written from its flow by one procedure

`flow:flow-write` SHALL write the sentences of an article from its flow, and SHALL rewrite a manuscript that exists to follow its flow by the same procedure; the two differ only in what the table of environments holds before the first sentence is written. What is claimed, under which conditions, from which sources and in which order SHALL follow the flow; how a sentence is worded follows the manuscript. It SHALL write only LaTeX files, SHALL write a marker before the text of each position, each position once and in the order of the flow, and SHALL change no file of the flow: what the flow does not hold yet, a paragraph, a destination or a statement that stands twice, it SHALL propose for `flow:flow-revise`.

Before the first sentence it SHALL ask, once, for the style rules as a closed list, and SHALL say in its report when none was given; and it SHALL make the table of environments in `WRITING.md` once. When the table is there it SHALL NOT make it again: later changes are recorded beside it, by `flow:flow-revise` or by this skill. When a manuscript exists, it SHALL write nothing before the author has named its present revision or a copy of it that holds every edit made so far, and a main file to make that is there already SHALL be taken as a manuscript that exists. For an article without text, what the main file needs around the sections SHALL be taken from the author and shown with the first section before it is written. When the flow does not stand as approved, it SHALL say so, SHALL write only when the author says to go on, and SHALL record the text as a working draft.

It SHALL write one section as a trial before the others, SHALL show each section before writing it, and SHALL write a section only after the author agrees to that section in the current message; a yes given for all sections before they were shown agrees to none. The text of a position that a marker of the manuscript already names, and of one that the author has read, SHALL be shown as old and new before it is changed, also when only the wording changes, and the wording of a position whose content did not change SHALL be kept. Directly before writing it SHALL read the files again, SHALL write nothing where the text is not the one the section was prepared from, and SHALL change nothing outside the section. What the source line marks `author to decide` SHALL be printed as `{PENDING: <what is to be supplied>}` and listed. It SHALL check by reading the markers, the environments, the topic sentences, the connections between sentences and paragraphs, the style rules and that nothing is stated twice, and SHALL NOT judge whether its text says what the flow says: for that it SHALL name the agreement check of `propositions:prop-proofread`. It SHALL run no command but the one that computes the two SHA-256 values.

When the flow changed after text was written, it SHALL take, for each section `WRITING.md` lists, every position that an entry of `DECISIONS.md` after the one recorded for the section names under `Applied:`, whatever its version, every placeholder that has been settled since, and every change the author declined for the text at an earlier update, and SHALL rewrite no other position. A declined change SHALL be listed under `## Placeholders and open places` with its position, the heading of its entry and the date. When a recorded SHA-256 differs and neither gives a position, it SHALL say so and name the agreement check before anything is rewritten. When the manuscript has a ledger, its report SHALL say that the ledger was not changed and name `propositions:prop-sync`.

#### Scenario: A manuscript that exists is rewritten

- **WHEN** the author asks for a manuscript of three sections to follow its flow, and names its present revision
- **THEN** the table of environments lists every environment of the manuscript, one section is shown and written after the author agrees, and the other two wait for it

#### Scenario: The table of environments is made once

- **WHEN** `flow:flow-revise` moves the position that holds a theorem after the table was made, and `flow:flow-write` is asked again
- **THEN** a line under `## Changes of environments` records the move, and the table is not made again

##### Example: before the first sentence

| What the author has | The table of environments | Written |
| ------------------- | ------------------------- | ------- |
| a manuscript with 43 environments and a flow | 43 rows, and a row for each environment only the flow has | one section, after the author agrees |
| a flow and no text | a row `new` for each environment of the flow | one section, after the author agrees |
| a manuscript whose revision is not named | none | nothing: the revision is asked for |
| a manuscript in a file `main.docx` | none | nothing: only the LaTeX form of a marker is defined |
| a flow that does not stand as approved, and the author says to go on | made | one section, recorded as a working draft |

#### Scenario: One yes for all sections

- **WHEN** the author says after the trial that all other sections can be written
- **THEN** the next section is prepared and shown, and it is written only after the author agrees to it

#### Scenario: The manuscript was edited while a section was waiting

- **WHEN** the author agrees to a section, and its place in the file no longer reads as it did when the section was prepared
- **THEN** nothing is written, and the section is prepared again from the text as it is now and shown

##### Example: what an update takes

| Since the section was written from version 3 | Taken |
| -------------------------------------------- | ----- |
| an entry of version 4 rewords `K3.4` | `K3.4` |
| an entry of version 3 corrects a number in `K3.2` | `K3.2` |
| `flow:flow-sync` reworded `K4.1` to what the text says | `K4.1`, whose text is read and stays |
| the author gave the length of the crossing, and `K5.4` no longer says `author to decide` | `K5.4`, whose placeholder is replaced |
| nothing, and both SHA-256 values are the same | none |

#### Scenario: A position the author has read

- **WHEN** `WRITING.md` lists `K3.1` to `K4.6` under `## Read by the author`, and a later correction changes the wording of `K3.4`
- **THEN** the old and the new text of `K3.4` are shown side by side, and nothing is written before the author agrees to that change

##### Example: elements of the flow in the text

| In the flow | In the text |
| ----------- | ----------- |
| the point of `K3` | no sentence of its own |
| `K3.2`, a scope | beside the claim it limits |
| `K5.4`, whose source line holds `author to decide` | `{PENDING: the length of the crossing}` |
| the page of a cited work, for a claim about the whole work | not printed |
| the page of a direct quotation | printed |

## MODIFIED Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these six skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |
| `flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-write` | write the sentences of an article from its flow | the text of the manuscript, and `WRITING.md` |

Each description SHALL state the request, and SHALL name `propositions:prop-proofread` for the request to have a flow judged. The plugin SHALL ship no skill that judges a flow.

#### Scenario: The skills directory holds the six names

- **WHEN** `plugins/flow/skills/` is listed
- **THEN** it holds the directories `flow-approve`, `flow-draft`, `flow-revise`, `flow-status`, `flow-sync` and `flow-write` and no other, and each `SKILL.md` declares the name of its directory

##### Example: which skill a request goes to

| Request | Skill |
| ------- | ----- |
| lay out the flow of the Introduction | `flow:flow-draft` |
| get someone who has not seen it to read this flow from the top | `propositions:prop-proofread` |
| check every sentence of Section 2 of the flow | `propositions:prop-proofread` |
| apply my comments and give me the next version | `flow:flow-revise` |
| I approve this flow | `flow:flow-approve` |
| which version is this, and what is still missing | `flow:flow-status` |
| I edited the manuscript; bring the flow into line with it | `flow:flow-sync` |
| does the manuscript still say what the flow says | `propositions:prop-proofread` |
| write the article from this flow; the flow changed, update the manuscript | `flow:flow-write` |

### Requirement: The flow plugin depends on propositions and changes none of its files

The manifest `plugins/flow/.claude-plugin/plugin.json` SHALL declare the dependency `propositions`. The skills of `flow` SHALL NOT write a ledger, a structure sidecar, an outline file or a verification record, and no skill of `flow` but `flow:flow-write` SHALL write the manuscript. A skill of `flow` that needs something done to one of these SHALL name the skill of `propositions` that does it: `propositions:prop-onboard` and `propositions:prop-extract` for a manuscript without a ledger, `propositions:prop-validate` for checking the ledger.

#### Scenario: A manuscript without a ledger

- **WHEN** `flow:flow-draft` is asked to lay out the flow of a manuscript that has no ledger
- **THEN** it says that sources cannot cite ledger propositions, names `propositions:prop-onboard` and `propositions:prop-extract`, and writes no ledger file

### Requirement: Reporting the state runs nothing and writes nothing

`flow:flow-status` SHALL report the version, which of the four conditions of the version hold and which do not, each condition given in the words of the last section of `plugins/flow/docs/FLOW.md`, the text of its numbered item up to the first colon, followed by the first sentence after the colon, including that a flow with no idea before its first appendix line needs no reading of main sections and that an appendix with no idea needs no reading, the positions whose source line holds `author to decide`, for version 1 the claims with no support given that no later entry settles, whether the flow stands as approved, and the one skill that does the next thing. When more than one thing is missing, it SHALL name the skill for the first of them in this order: a change or an item the version owes, content of version 1 that is not yet settled while version 1 has had no reading, a sequential reading of the whole flow, a reading of the corrections, a format problem, the author's approval. When the directory holds no file of a flow, it SHALL say so and name `flow:flow-draft`; when it holds a file of a flow but no `FLOW.md`, it SHALL say which files it holds and name no skill; in both cases it SHALL read nothing more and report no condition. When the directory holds `FLOW.md` and no `SOURCES.md`, or a `SOURCES.md` whose first line is not its version line, it SHALL say which of the two is lacking, name no skill, read nothing more and report no condition. A report that a line `Read again in:` names and that a line `Releases:` of a later entry names SHALL NOT be reported as missing. The one command it runs SHALL be the one that computes the two SHA-256 values; it lists files with the Glob tool and counts by reading. It SHALL invoke no skill and no agent and SHALL write no file.

#### Scenario: The next skill is named, not run

- **WHEN** `flow:flow-status` finds that the version owes no change and no item and has had no sequential reading
- **THEN** its report names `propositions:prop-proofread` as the next step and no agent has been started

##### Example: a version with no sequential reading

| Version 3 has had no sequential reading, and | Next |
| -------------------------------------------- | ---- |
| owes no change and no item | `propositions:prop-proofread` |
| still owes an item | `flow:flow-revise` |

##### Example: the last line of a report of flow:flow-status

| The next step | Last line of the report |
| ------------- | ----------------------- |
| a sequential reading | `Next: propositions:prop-proofread; this skill started no skill and no agent.` |
| the author's approval | `Next: flow:flow-approve; this skill started no skill and no agent.` |

#### Scenario: A directory without a flow is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds no `FLOW.md`
- **THEN** it reports no condition, says which files of a flow the directory holds, and names `flow:flow-draft` only when it holds none

##### Example: directories without a flow

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| no file of a flow | there is no flow to report on | `flow:flow-draft` |
| `SOURCES.md` and `readers/` only | there is no flow to report on; it holds `SOURCES.md` and `readers/` | no skill |

#### Scenario: The first missing thing names the next skill

- **WHEN** version 3 still owes an item and has had no sequential reading
- **THEN** the report names `flow:flow-revise` as the next step

##### Example: what is missing and the skill named

| What is missing in version 3 | Next |
| ---------------------------- | ---- |
| an item owed, and the sequential reading | `flow:flow-revise` |
| the sequential reading, and the reading of the corrections | `propositions:prop-proofread` |
| the reading of the corrections, and a format problem is listed | `propositions:prop-proofread` |
| only a format problem is listed | `flow:flow-revise` |
| nothing; the flow does not stand as approved | `flow:flow-approve` |
| nothing; the flow stands as approved | `flow:flow-write`, when the author wants the sentences written |

#### Scenario: Version 1 holds content that is not yet settled

- **WHEN** version 1 has had no reading, owes no change and no item, and the source line of `K5.4` holds `author to decide`
- **THEN** the report lists `K5.4` and names `flow:flow-revise` as the next step

##### Example: version 1 and the skill named

| Version 1 | Next |
| --------- | ---- |
| a source line holds `author to decide`; no reading | `flow:flow-revise`, within version 1 |
| `K5.1` is listed as a claim with no support given, and no later entry names it; no reading | `flow:flow-revise`, within version 1 |
| `K5.1` was listed so, and a later entry records the author's word that it stays as it is; no reading | `propositions:prop-proofread` |
| a source line holds `author to decide`; a reading of the whole flow is in `readers/` | `flow:flow-approve`: the content is listed, and is not one of the four conditions |

#### Scenario: A flow with main sections needs a reading of the main sections

- **WHEN** an idea of `FLOW.md` of version 3 stands in its main sections, the flow has one appendix, Appendix A, which holds an idea, and `readers/` holds `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding when `readers/` also holds `v3-read-main-1.md`, and otherwise as not holding, because there is no reading of the main sections

##### Example: the sequential reading of a flow with main sections

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| main sections and Appendix A | `v3-read-main-1.md`, `v3-read-appendix-A-1.md` | holds |
| main sections and Appendix A | `v3-read-appendix-A-1.md` | does not hold: no reading of the main sections |

#### Scenario: A flow of appendices only needs no reading of main sections

- **WHEN** the first idea of `FLOW.md` of version 3 stands after its first appendix line, the flow has one appendix, and `readers/` holds `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding

##### Example: the sequential reading of version 3

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| Appendix A only, with no idea before it | `v3-read-appendix-A-1.md` | holds |

#### Scenario: An appendix with no idea needs no reading

- **WHEN** an idea of `FLOW.md` of version 3 stands before its first appendix line, the flow has two appendices, Appendix A, which holds an idea, and Appendix B, which holds none, and `readers/` holds `v3-read-main-1.md` and `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding, and no reading of Appendix B as missing

##### Example: the sequential reading of a flow with an appendix that holds no idea

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| main sections, Appendix A, and Appendix B with no idea | `v3-read-main-1.md`, `v3-read-appendix-A-1.md` | holds |

#### Scenario: A version that cannot be read is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds `FLOW.md` and a `SOURCES.md` whose first line is `# Section 1. Introduction`
- **THEN** it reports no condition, says that the first line of `SOURCES.md` is not a version line, and names no skill

##### Example: a first line that is not a version line

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| `FLOW.md`, and a `SOURCES.md` whose first line is not a version line | the version cannot be read; the first line of `SOURCES.md` is not a version line | no skill |

#### Scenario: A flow file without a sources file is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds `FLOW.md` and no `SOURCES.md`
- **THEN** it reports no condition, says that `SOURCES.md` is lacking, points to the section "A flow in an earlier format" of the format document, and names no skill

##### Example: directories whose version cannot be read

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| `FLOW.md` and no `SOURCES.md` | the version cannot be read; it holds `FLOW.md` and no `SOURCES.md` | no skill |

### Requirement: The agreement of a manuscript with its flow is judged by prop-proofread

Besides its two procedures for a flow, `propositions:prop-proofread` SHALL offer the agreement check of a manuscript with its flow, judged by the agent `propositions:flow-agreement-checker`, which has Read as its only tool, a fresh agent for every check. The task message SHALL hold the path of `FLOW.md`, the paths of the files of the manuscript in the order they are read, and the range of ideas to examine by its first and last idea id, and nothing else; the agent SHALL NOT be given `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`, `APPROVALS.md`, the conversation or an earlier report. The agent SHALL find the text of each position by its marker, as the format document defines markers, and SHALL give every position of the range one line `<position id> | <result> | <file>:<line of its marker, or none> | <note>` with one of these seven results and no other:

| Result | When |
| ------ | ---- |
| `same` | the text says what the position says, in the same words or in other words |
| `deliberate` | the text says what the position says and differs from its content only by one or both of the two deliberate differences of the format document; the note names which |
| `content` | the text does not say what the position says: it says something else, says it more or less strongly or under other conditions, or leaves part of it out; the note says what. When the text also holds a sentence of the kind `added` describes, the result is `content` and the note names that sentence too |
| `added` | the text says what its positions say and also, in one or more sentences, a proposition that no position of the flow says; the note gives the first words of each such sentence. A sentence split into two whose second sentence carries a proposition of its own is of this kind; a topic sentence that only says together what positions or the point of its idea say is not |
| `removed` | no marker names the position, or its marker has no text, and no text of the manuscript, inside or outside the markers, says what the position says; the note says which of the two |
| `merged` | no marker names the position, or its marker has no text, and the text of the marker of another position says what it says; the note names that position |
| `cannot-tell` | the agent cannot decide between `same` and another result; the note names the results it cannot decide between, or the placeholder `{PENDING: …}` that stands in the text and leaves it open |

When part or all of what a position says stands in text that lies in the text of no marker, as when a heading was put between a marker and its sentence, the position SHALL be judged against that text too, its line SHALL give the place of that text when the position has no marker, and a line `marker` SHALL say that the text of the position stands outside its marker. A position that two markers name SHALL be judged against the texts of both. The report SHALL also give one line `order | <position id> | <file>:<line> | follows <position id>`, `follows none` for the first marker, for each position of the range whose marker stands out of the order of `FLOW.md`, these being the fewest positions whose markers, set aside, leave the others in that order, and, when more than one choice is fewest, the positions that come later in `FLOW.md`, the markers of a file that another includes standing at the line that includes it; one line `marker | <file>:<line> | <problem>` for each marker problem of these four kinds and no other: a line of neither form, as the format document says, a marker that names an id `FLOW.md` lacks, an id that a second marker names, and a position whose text stands outside its marker; and one line `outside | <file>:<first line>-<last line> | <first words>` for each run of lines of text that lies in the text of no marker. A report SHALL end with its line `Checked:`. When no file of the manuscript holds a marker or a line of neither form, or a file is not a LaTeX file, the agent SHALL return only one line `not examined | <the reason>`, and nothing SHALL be saved. A finished report SHALL be saved, unchanged, under `readers/` as `v<version>-agreement-<first idea>-<last idea>-<integer>.md`. The check SHALL change neither the files of the flow nor the manuscript.

#### Scenario: The checker is given the flow file and the manuscript only

- **WHEN** the author asks whether the manuscript still says what ideas `K1` to `K9` of the flow say
- **THEN** one `propositions:flow-agreement-checker` is dispatched with the path of `FLOW.md`, the paths of the manuscript files and the range `K1` to `K9`, and is given nothing else

##### Example: lines of an agreement report

| Line | What it says |
| ---- | ------------ |
| `K3.4 \| content \| main.tex:41 \| the text says April where the position says March` | the content of `K3.4` changed |
| `K3.5 \| same \| main.tex:44 \| ` | the text says what `K3.5` says |
| `K3.6 \| deliberate \| main.tex:47 \| the page of the cited work is not printed` | a locator kept for checking |
| `K3.7 \| merged \| main.tex:50 \| said in the text of K3.8` | `K3.7` and `K3.8` are now one sentence |
| `order \| K4.2 \| main.tex:66 \| follows K4.4` | the marker of `K4.2` stands after that of `K4.4` |
| `outside \| main.tex:1-12 \| \begin{abstract} Ferries link` | the abstract is outside the flow |
| `Checked: K1-K9; 48 positions; main.tex` | the last line |

#### Scenario: A manuscript without markers is not examined

- **WHEN** no file of the manuscript holds a marker or a line of neither form
- **THEN** the agent returns only `not examined | the manuscript holds no marker`, nothing is saved under `readers/`, and the author is told the reason

### Requirement: Syncing brings the flow into line with its manuscript after the author agrees

`flow:flow-sync` SHALL bring the flow into line with its manuscript after the text of the manuscript was edited, from an agreement report of the current version that `propositions:prop-proofread` saved under `readers/`, and SHALL judge no agreement itself. When no file of the manuscript holds a marker or a line of neither form, it SHALL change no file and say that the manuscript holds no marker linking its text to the positions of the flow and that it does not guess which text carries which position; when a file of the manuscript is not a LaTeX file, it SHALL change no file and say that only the LaTeX form of a marker is defined. When `readers/` holds no agreement report of the current version that covers the positions the author edited, it SHALL change no file and name `propositions:prop-proofread` for the agreement check. It SHALL sort every line of the report into one of these kinds and no other, and propose for it the change of the flow the table gives:

| Line of the report | Kind | Proposed change of the flow |
| ------------------ | ---- | --------------------------- |
| `content` | content changed | reword the position so that it says what the text says; a sentence the note names as added is taken as `added` |
| `same` | wording changed, content the same | none |
| `deliberate` | a deliberate difference | none; for a typesetting choice that no section note records, a note `> note: typeset: …` in its section of `SOURCES.md` |
| `removed` | sentence removed | move the position to `REMOVED.md`; when no marker names the position, none unless the author says its sentence was removed, since its text may never have been written |
| `added` | sentence added with no position | a new position after the last position the marker holding the sentence names, and the marker line the author is to write before that sentence |
| `merged` | positions merged | none, and the author writes one marker naming the positions; or, when the author chooses it, move the merged positions to `REMOVED.md` and reword the position that carries them |
| `order` | position moved | move the position after the position it follows in the manuscript, or, for `follows none`, before the first position |
| `cannot-tell` | cannot be told | none unless the author says the content changed; then as `content`; none while its text holds a placeholder `{PENDING: …}` |
| `marker` | a marker problem | none; listed for the author |
| `outside` | text outside the flow | none; listed as a part of the manuscript the flow does not cover |

No change SHALL be proposed because of a placeholder. One added sentence SHALL be proposed as one new position, also when the lines of two positions name it, and not at all when a position of the flow already says it. Nothing SHALL be proposed for a position that a line `marker` concerns until the author has corrected the marker and the check has been made again. Before it proposes a change, it SHALL read the text of each position it would change, and the position as the flow has it now; a position whose text is not the text the report describes, or whose content the note no longer describes, SHALL be listed as changed after the report, and SHALL NOT be changed. It SHALL show every proposed change, numbered, with the kind the report gave it, and every line of the kinds `marker` and `outside`, and SHALL write only after the author agrees in the current message, and only the changes the author agrees to; when the author gives a position another kind, the proposal for it SHALL follow the author's kind and be shown again before anything is written for it. When the field line says that analogy is not accepted, it SHALL mark a position it writes or rewords that is supported only by analogy, as `flow:flow-revise` does. It SHALL record the changes in `DECISIONS.md` before changing the flow, as a change of the current version recorded as a comment the author says to apply at once, as the format document says; it SHALL keep the identifier rules and the tags of the format, SHALL bring the paragraph notes of an idea into line when it adds, moves or drops a position of it, SHALL leave every other position unchanged byte for byte, SHALL NOT change the body of a theorem-like environment without the author's word naming that environment, and SHALL NOT write the manuscript. After writing, its report SHALL say which of `FLOW.md` and `SOURCES.md` changed and that the flow therefore does not stand as approved, and SHALL name the skill that does the next thing: `propositions:prop-proofread` for each reading the version owes, and otherwise `flow:flow-approve`.

#### Scenario: A manuscript without markers is refused

- **WHEN** the author asks to bring the flow into line with a manuscript none of whose files holds a marker or a line of neither form
- **THEN** `flow:flow-sync` changes no file, says that the manuscript holds no marker linking its text to the positions of the flow and that it does not guess, and asks for no agreement

#### Scenario: Nothing is written before the author agrees

- **WHEN** the report gives `K3.4` the result `content` and the author has not yet answered the proposal
- **THEN** no file of the flow has changed

##### Example: what the author's answer allows

| The author's answer to the proposal | What is written |
| ----------------------------------- | --------------- |
| `Yes, update the flow.` | every proposed change |
| `Only K3.4.` | the change of `K3.4` |
| `K3.4 only changed its wording; do the others.` | every proposed change but that of `K3.4`, whose kind is now `same` |
| `Not now.` | nothing |
| no answer yet | nothing |

#### Scenario: After a sync the flow does not stand as approved

- **WHEN** `flow:flow-sync` rewords `K3.4` after the version's sequential reading
- **THEN** its entry in `DECISIONS.md` carries a line `Read again in:`, and its report says that the flow does not stand as approved and names `propositions:prop-proofread` for that reading

##### Example: the next skill after a sync

| After the sync | Next |
| -------------- | ---- |
| a reading named by a line `Read again in:` is owed | `propositions:prop-proofread` |
| no reading is owed | `flow:flow-approve` |
| nothing was written | none; the files of the flow are unchanged |
