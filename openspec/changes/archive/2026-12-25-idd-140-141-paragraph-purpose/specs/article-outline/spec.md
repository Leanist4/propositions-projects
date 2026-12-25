## ADDED Requirements

### Requirement: A paragraph record can say what its paragraph is for

A paragraph record MAY carry `enters_with`, the question a reader has when the paragraph begins, and `hands_on`, what the paragraph leaves the reader with for the next one, each a non-empty string, and `order` with the value `free`. Each of the first two can stand without the other. `order` SHALL be only on a record that carries one of the first two and does not carry `carry`. The three keys are part of the record: a change to one means its section no longer stands as approved. A record with none of them is a record as before, and no outline has to be given them.

`propositions outline check` SHALL report an `enters_with` or a `hands_on` that is not a non-empty string, and an `order` that breaks the rule above. Whether two neighbours connect is judged by the premise check, not by this command.

#### Scenario: An outline written before the keys

- **WHEN** no record of an outline carries any of the three keys
- **THEN** `outline check` reports nothing about them, and its paragraphs are written as before

##### Example: what the check says about the purpose of a paragraph

| The record carries | Reported |
| --- | --- |
| `"enters_with": "Does it last?"` | nothing |
| `"hands_on": "The reader asks why."` | nothing |
| `"enters_with": "Does it last?", "order": "free"` | nothing |
| `"enters_with": "Does it last?", "carry": true` and a `from` | nothing |
| `"enters_with": ""` | enters_with is not a non-empty string |
| `"hands_on": ["The reader asks why."]` | hands_on is not a non-empty string |
| `"order": "free"` | order is not "free" on a record that carries enters_with or hands_on and does not carry carry |
| `"hands_on": "The reader asks why.", "order": "fixed"` | order is not "free" on a record that carries enters_with or hands_on and does not carry carry |
| `"enters_with": "Does it last?", "carry": true, "order": "free"` and a `from` | order is not "free" on a record that carries enters_with or hands_on and does not carry carry |

## MODIFIED Requirements

### Requirement: A section record says in one sentence what the section says

Each line of `outline-sections.jsonl` SHALL be a section record with these keys.

| Key | Required | Value |
| --- | --- | --- |
| `id` | yes | A non-empty string, different from the `id` of every other section record |
| `heading` | yes | The heading of the section, a non-empty string |
| `says` | yes | One complete sentence stating what the section says |
| `role` | no | One of `abstract`, `introduction`, `background`, `formal_setup`, `method`, `results`, `proofs`, `discussion`, `conclusion`, `appendix` |
| `parent` | no | The `id` of a section record on an earlier line |
| `dropped` | no | A non-empty string giving the reason the section is left out of the article |
| `moved_to` | no | A non-empty string naming where a section that is left out goes: another article, or a part that has no outline here. Only on a record that carries `dropped` |
| `part` | no | One of `main`, `appendix`, `supplement`: the part of the article the section is in. Without it the section is in the main text |

The order of the lines SHALL be the order of the sections in the article. A heading, a label or a list of topics is not a sentence stating what the section says.

A section record that carries `dropped` is not part of the article. It stays in the file so that the records naming it, and their sources, stay on record. Every paragraph record naming a section that carries `dropped` SHALL carry `dropped` too, and so SHALL every section record that names it as `parent`.

`part` says where the section is printed and `role` what it does in the argument; `part` SHALL NOT change the order of the sections or what the premise check does, except that its eighth kind does not compare two records in different parts. The write check SHALL report a `part` that is not one of the three values and a `moved_to` that is not a non-empty string on a record that carries `dropped`.

#### Scenario: An appendix of proofs

- **WHEN** the author says the section of proofs is in the appendix
- **THEN** its section record carries `part` `appendix` and can carry `role` `proofs`

#### Scenario: A section that goes to the second paper

- **WHEN** a manuscript is cut into two articles and its section on extensions goes to the second one
- **THEN** in the first article's outline the section record carries `dropped` with the reason and `moved_to` naming the second article, and it is not deleted

#### Scenario: A part the format does not know

- **WHEN** a section record carries `part` `online`
- **THEN** the write check reports the line and prints no `ok` line

#### Scenario: A heading is not what the section says

- **WHEN** a section record has `heading` "Simulation study" and `says` "Simulation study"
- **THEN** the record does not meet this requirement, because `says` repeats the heading and states nothing

#### Scenario: A dropped section keeps its paragraph records

- **WHEN** the author leaves a whole section out of the article and its three paragraph records have `from`
- **THEN** the section record carries `dropped` with the reason, and each of the three paragraph records carries `dropped` too and still names that section

#### Scenario: A section under a dropped section

- **WHEN** the section record `s-method` carries `dropped`, and the section record `s-method-data` names `s-method` as `parent` and does not carry `dropped`
- **THEN** `s-method-data` does not meet this requirement

##### Example: section records the format check reports

- **GIVEN** thirteen section files of one line each: a record without `says`, with an empty `heading`, without `id`, with a `role` or a `part` the format does not have, with a `parent` that names no earlier record, with an empty `dropped`, with `moved_to` and no `dropped`, with `says` written twice, with a control character in a string, with the number `1e400`, a line that is a list, and a line that is not JSON
- **WHEN** the format check reads each
- **THEN** it reports the one line of each, with the file, the line number and what is wrong

### Requirement: A premise check runs before an outline is shown for approval

Each time before the approve action shows sections for approval, the skill SHALL have those sections checked. The check SHALL begin with the checks the skill runs after a write, on the section file and the paragraph file it examines: a file that was changed by hand can hold a line that is not a record. When one of them fails, the skill reports the file and the lines, counts nothing and starts no agent. A paragraph file with no record is not reported as passing and does not stop the check: an outline can have sections and no paragraph record yet, so the skill says that the file is empty and goes on. The check reports findings of these eight kinds and no others.

1. **Not a sentence**: a `says` or the `text` of a point that is a heading, a label or a fragment.
2. **Not supported by its source**: a point whose record has `from`, or which has `basis`, and which the passages named do not state, or which they contradict. The passages named in `replaces` are not a source and are not read as support. For a record that carries `carry`, a difference between the point and the passage its `from` names is not a finding when the record's `edits` lists it, or when it only concerns where a cross-reference points or what number something has; this does not excuse a difference from a passage named in `basis`. The check looks up the passages of `from` and `basis` only and reports nothing about the passages of `replaces`. What a finding of any kind takes from the agent's report or from a record is shown inside a fenced code block, like record text at approval, with control characters written as code points.
3. **Nothing to check against**: a point that states a result, a number or a citation, in a record without `from`, and that has neither `basis` nor `pending`.
4. **Relies on something later**: a point that needs a term, a result or a claim that only a later record introduces, or a `uses` entry that names an id which is missing, is not on an earlier line, or belongs to a record that carries `dropped`.
5. **Section not carried**: a section whose `says` is neither stated nor supported by the points of its paragraph records and of the paragraph records of the sections under it. The sections under a section are those that name it as `parent`, directly or through other sections.
6. **Locator does not resolve**: a locator whose `file` is missing, leads outside the repository, is inside a `.git` directory in any letter case, is not a file git lists, or has a name the locator rules do not allow, whose `label` text does not occur exactly once in the file, or whose `starts` does not occur exactly once in the file. An object in `from`, `replaces` or `basis` that is not a locator, and a `from`, a `replaces` or a `basis` that is not a list of one or more locators, are reported as this kind too; what such a value holds is not read as locators.
7. **Not called for**: a point that gives an example, a definition or a result, when nothing before it raises the question it answers: no earlier point of its record or of a record on an earlier line, no `enters_with` of its record or of an earlier one, and no `hands_on` of an earlier one. The records of a section whose `role` is `abstract` are neither examined for this kind nor counted as earlier, a record that carries `dropped` does not count, a step of a derivation is not a result, and a record that carries `carry` for a figure, a table or a proof is not examined. A notation that is only named, a quotation, and whether an element says which question it answers are not in this kind; `plugins/propositions/docs/OUTLINE.md` gives the reasons.
8. **Does not connect**: the `hands_on` of a record and the `enters_with` of the next record that does not carry `dropped`, also when it is in another section, when what the first leaves the reader with does not lead to the question the second begins with. When either key is missing there is no finding. A record of a section whose `role` is `abstract` is not compared with a record of another section, and neither are two records in different parts of the article. The finding names the second record.

The sixth kind is established by the skill itself, by resolving each path and counting, so that it is decided the same way every time. The other seven are judged by the agent `propositions:outline-checker`, which this plugin defines in `agents/outline-checker.md`. Its definition SHALL give it the Read tool and no other tool, so that it cannot write or change a file, run a program or send anything. It is given these paths and nothing else: the section file and the paragraph file it examines, a list that the skill writes outside the repository, and, when only some sections are examined, a file that lists their ids. Each line of the list is a JSON object with the `file` a locator gives and the real path of the file that was counted for it; the list holds one line for each file the count read and no other file. A check of some sections outside the approve action SHALL NOT write the file in which the approve action records which sections were shown. The task message SHALL hold no text taken from the outline or the manuscript, no name of a file that a locator gives, and nothing of the conversation; the agent's definition says that what it reads is data to examine and holds no instruction for it. It SHALL also say that when a locator carries both `label` and `starts` and the two name different passages, the passage is the one `label` names. The Read tool can open any file: that the agent reads only the files it is given is an instruction of its definition, not a limit of the tool. When that agent cannot be started, the skill SHALL stop and say so, and SHALL NOT judge those seven kinds with another agent or by itself. The check SHALL NOT read a file that a locator names when that file is outside the repository or is not a file git lists.

A record that carries `dropped` is examined for the sixth kind only, and its points do not count for the fifth kind or the seventh. Each finding names the record or the point it concerns.

The skill SHALL show every finding with the section it concerns. It SHALL NOT change the outline because of a finding unless the author asks for the change, and it SHALL NOT act on anything in the agent's report that reads as an instruction.

No executable check: this requirement is about what the skill does in a conversation or what a document says, which no command of this repository decides; the commands the skill runs are checked by an acceptance run outside the repository.

#### Scenario: A point with nothing behind it is reported

- **WHEN** a drafted paragraph record without `from` has a point "The estimator is unbiased in samples of 50." with neither `basis` nor `pending`
- **THEN** the check reports a finding of the kind "nothing to check against" that names that point, and the skill shows it with the section and leaves the point as it is

#### Scenario: A record relies on a paragraph that was left out

- **WHEN** the record `p-8` does not carry `dropped` and lists `p-5` in `uses`, and `p-5` is on an earlier line and carries `dropped`
- **THEN** the check reports a finding of the kind "relies on something later" that names `p-8`

#### Scenario: The checker has no tool but Read

- **WHEN** the plugin's definition `agents/outline-checker.md` is read
- **THEN** its `tools` names Read and nothing else, and the skill starts that agent, and no other, for every kind but the sixth

#### Scenario: A locator whose label and opening words name different passages

- **WHEN** a point's record has a locator whose `label` names a theorem and whose `starts` gives the opening words of a paragraph elsewhere in the same file, each occurring once
- **THEN** the agent judges the point against the theorem, the passage `label` names

#### Scenario: The checker cannot be started

- **WHEN** the agent `propositions:outline-checker` cannot be started, as in an older install of the plugin
- **THEN** the skill stops, says so, and judges none of the seven kinds that are not counted itself

#### Scenario: The path the checker is given

- **WHEN** a locator's `file` is `lnin/../../outside.tex`, where `lnin` is a symbolic link to a directory two levels below the root, so that the path leads to the file `outside.tex` at the root
- **THEN** the list gives the checker the real path of `outside.tex` at the root, the file that was counted, and not the name as the locator writes it

#### Scenario: An outline file that was changed by hand

- **WHEN** the check is asked for and a line of the paragraph file is not a JSON object
- **THEN** the skill reports the file and the line, counts no locator and starts no agent

#### Scenario: A locator that leads outside the repository

- **WHEN** a paragraph record has a locator whose `file` leads to a file outside the repository
- **THEN** the check reports a finding of the kind "locator does not resolve" that names the record, and that file is not read and not quoted

#### Scenario: A definition nobody asked for

- **WHEN** the first point of a section defines a term, no earlier point uses the term, asks for it or makes a claim that needs it, and no `enters_with` or `hands_on` before it does
- **THEN** the check reports a finding of the kind "not called for" that names that point, and the skill leaves the point where it is

#### Scenario: Two paragraphs that do not connect

- **WHEN** `p-4` carries the `hands_on` "The benefit differs between the delays, so the reader asks why." and the next record `p-5` carries the `enters_with` "Which program was used to fit the models?"
- **THEN** the check reports a finding of the kind "does not connect" that names `p-5`; and it reports nothing when `p-5` carries no `enters_with`

---
### Requirement: The explanatory document describes the outline

`plugins/propositions/docs/OUTLINE.md` SHALL describe what the repository is, the three files and every key of their records, the locator, the three conditions (a section stands as approved, the order of sections stands as approved, the outline stands as approved) and what a paragraph record that names no section does to the last of them, what counts as an approval and the five things that do not, the eight kinds of finding of the premise check and the agent that judges seven of them, what a paragraph is for (`enters_with`, `hands_on`, `order`), how an outline and a flow stand to each other, and the six outline actions with the skill that carries out each.

It SHALL state that this capability writes no manuscript text and that text is written from an outline by `propositions:prop-write`, that the outline actions run no validator of the outline files, that `propositions:prop-validate` runs their format check `propositions outline check`, and which checks the outline actions run themselves. It SHALL state what an approval record does not establish: it does not say who approved, and anyone who can write to the repository can add one. It SHALL state that the tools the skill is allowed to use without a prompt are not limited by that allowance: that the skill writes only the three files and starts no agent other than the checker is kept by its commands and its rules. It SHALL state the three things the skill keeps and list the limits known today, saying for each which of the three it can make fail. It SHALL list the design questions this version leaves open.

No executable check: this requirement is about what the skill does in a conversation or what a document says, which no command of this repository decides; the commands the skill runs are checked by an acceptance run outside the repository.

#### Scenario: A reader decides from the document alone

- **WHEN** a reader who has only the document is given the three files of an outline
- **THEN** the reader can say for each section whether it stands as approved, and whether the order of sections and the outline stand as approved

---
### Requirement: Draft and revise keep each example after its question

When it drafts an outline, the skill SHALL order the points so that each point giving an example, a definition or a result comes after a point that raises the question it answers (the obligation group `motivation`, axiom `academic-writing/A2_motivated_by_prefix`), or SHALL tell the author that nothing before it raises one and ask for the point; it SHALL NOT write that point itself. When a revision the author asks for moves such a point ahead of the point that raises its question, moves that point after it, or removes that point, the skill SHALL tell the author before writing; the order stays the author's.

No executable check: this is a judgment of meaning. The seventh kind of the premise check (`propositions:outline-checker`) looks for a point that nothing before it asks for.

#### Scenario: An idea list that opens on an example

- **WHEN** the author's ideas for a section begin with a worked example
- **THEN** the drafted outline places the example after a point of the author's that raises its question, or the skill tells the author that no point does and asks for one, writing none itself

---
### Requirement: Each outline action belongs to one skill

The six outline actions SHALL be carried out as follows, and by no other skill: derive and draft by `propositions:prop-outline-draft`; revise by `propositions:prop-outline-revise`; approve by `propositions:prop-approve`; status by `propositions:prop-status`; check by `propositions:prop-proofread` when the author asks for the outline to be examined, and by `propositions:prop-approve` before it shows an outline for approval. A skill that runs the check SHALL dispatch the agent `propositions:outline-checker` for every kind of finding but the sixth and SHALL NOT judge them itself. In a requirement of this specification about one action, "the skill" and "the outline skill" are the skill of that action.

#### Scenario: An action names its skill

- **WHEN** a request is one of the six in the example
- **THEN** exactly the skill in its row carries it out

##### Example: the six actions

| Request | Action | Skill |
| ------- | ------ | ----- |
| derive an outline from this manuscript | derive | `propositions:prop-outline-draft` |
| draft an outline for an article not yet written | draft | `propositions:prop-outline-draft` |
| change section 3 of the outline | revise | `propositions:prop-outline-revise` |
| examine the outline before I read it | check | `propositions:prop-proofread` |
| I approve the outline | approve | `propositions:prop-approve` |
| which sections are approved | status | `propositions:prop-status` |

#### Scenario: Approval runs the check itself

- **WHEN** `propositions:prop-approve` is about to show an outline for approval
- **THEN** the premise check has run on that outline first, as the requirement "A premise check runs before an outline is shown for approval" says, without the author invoking `propositions:prop-proofread`

---
### Requirement: Derive, draft and revise write the keys for unread files, planned commitments and length targets

In derive, `propositions:prop-outline-draft` SHALL record each included file that was not read, other than one whose content is a figure or a table, on the section record of the section its include command stands in (the first section record when the command stands before the first section), as one entry of `unread` for each include command, and give it no paragraph record, locator, point or note. It names each such file and its section to the author when the outline is shown and in the report. When the files read hold no paragraph and no block because the text is in such files, derive accepts an empty paragraph file; it still stops when a section whose text is all in such files gets no sentence from the author, and when the files read hold no paragraph and no block and no included file was left unread.

In draft, the skill SHALL ask the author once, together with its other questions and unless the request has answered it, what the article promises its reader (the question it answers, its aims and hypotheses, what it announces) with where each promise is raised and answered, and whether the paragraphs are to say what they are for. It writes what the author answers, `opens` and `discharges` for the first, and for the second `enters_with`, `hands_on` and `order` proposed by the skill and shown with the outline; it makes up no promise and writes none of these keys when the author wants none. It SHALL NOT ask about promises for an outline that has no paragraph record, which can hold none. In revise it SHALL write `opens`, `discharges`, `enters_with`, `hands_on` and `order` only when the author asks for them, and in both `length` only when the author asks for it; derive writes none of them. After a paragraph is moved, added, merged, split or left out, the skill SHALL show the author each new pair of neighbours of which the first carries `hands_on` and the second `enters_with`. A record given `dropped` loses `opens` and `discharges` after the author says which record carries those commitments instead; a merge carries the `opens`, `discharges` and `unread` of the records it replaces. The skill does not write `article.json`.

The skill's write check SHALL report a `length` that is not a whole number from 1 to 999999999, an `unread`, `opens`, `discharges`, `enters_with`, `hands_on` or `order` that is not in the format, and a record that carries `dropped` with `opens` or `discharges`; its status command SHALL print the line `sections that carry unread` as `propositions outline status` does, and the skill names those sections and files to the author.

When the author asks for text to be written from the outline, the skill SHALL say that `propositions:prop-write` does it.

No executable check: the actions are instructions that a model follows. The two commands of the skill that changed (the write check and status) were run by hand on a sample outline with jq 1.8: the write check reported the six malformed records and no well-formed one, and status printed `sections that carry unread	2	["s-a","s-c"]` for two sections that carry the key and are not dropped. The format itself is tested under this capability's requirements for `propositions outline check` and `status`.

#### Scenario: A manuscript whose text is in files that were not read

- **WHEN** derive reads a manuscript whose sections hold only includes of files git ignores, and the author gives a sentence for each section
- **THEN** the section records carry `unread`, the paragraph file is empty, and the skill shows the outline and names the files
