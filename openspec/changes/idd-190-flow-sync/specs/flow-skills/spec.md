## MODIFIED Requirements

### Requirement: The flow plugin ships one skill for each request

The plugin `flow` SHALL ship exactly these five skills, each in `plugins/flow/skills/<name>/SKILL.md` declaring that name, and no other skill:

| Skill | The request it answers | What it writes |
| --- | --- | --- |
| `flow-draft` | lay out the flow of an article, a section or one idea | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-revise` | make the next version of a flow from the author's comments | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |
| `flow-approve` | record that the author approves a flow | one entry appended to `APPROVALS.md` |
| `flow-status` | say which version a flow is at and what is missing | nothing |
| `flow-sync` | bring the flow into line with its manuscript after the text of the manuscript was edited | `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` |

Each description SHALL state the request, and SHALL name `propositions:prop-proofread` for the request to have a flow judged. The plugin SHALL ship no skill that judges a flow.

#### Scenario: The skills directory holds the five names

- **WHEN** `plugins/flow/skills/` is listed
- **THEN** it holds the directories `flow-approve`, `flow-draft`, `flow-revise`, `flow-status` and `flow-sync` and no other, and each `SKILL.md` declares the name of its directory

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

## ADDED Requirements

### Requirement: The agreement of a manuscript with its flow is judged by prop-proofread

Besides its two procedures for a flow, `propositions:prop-proofread` SHALL offer the agreement check of a manuscript with its flow, judged by the agent `propositions:flow-agreement-checker`, which has Read as its only tool, a fresh agent for every check. The task message SHALL hold the path of `FLOW.md`, the paths of the files of the manuscript in the order they are read, and the range of ideas to examine by its first and last idea id, and nothing else; the agent SHALL NOT be given `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`, `APPROVALS.md`, the conversation or an earlier report. The agent SHALL find the text of each position by its marker, as the format document defines markers, and SHALL give every position of the range one line `<position id> | <result> | <file>:<line of its marker, or none> | <note>` with one of these seven results and no other:

| Result | When |
| ------ | ---- |
| `same` | the text says what the position says, in the same words or in other words |
| `deliberate` | the text says what the position says and differs from its content only by one or both of the two deliberate differences of the format document; the note names which |
| `content` | the text does not say what the position says: it says something else, says it more or less strongly or under other conditions, or leaves part of it out; the note says what. When the text also holds a sentence of the kind `added` describes, the result is `content` and the note names that sentence too |
| `added` | the text says what its positions say and also, in one or more sentences, a proposition that none of its positions says; the note gives the first words of each such sentence. A sentence split into two whose second sentence carries a proposition of its own is of this kind |
| `removed` | no marker names the position, or its marker has no text, and no text of the manuscript says what the position says; the note says which of the two |
| `merged` | no marker names the position, or its marker has no text, and the text of the marker of another position says what it says; the note names that position |
| `cannot-tell` | the agent cannot decide between `same` and another result; the note names the results it cannot decide between |

The report SHALL also give one line `order | <position id> | <file>:<line> | follows <position id>` for each position of the range whose marker stands out of the order of `FLOW.md`, these being the fewest positions whose markers, set aside, leave the others in that order, and, when more than one choice is fewest, the positions that come later in `FLOW.md`; one line `marker | <file>:<line> | <problem>` for each marker problem of these three kinds and no other: a line that begins `% flow:` and is of neither form, a marker that names an id `FLOW.md` lacks, and an id that a second marker names; and one line `outside | <file>:<first line>-<last line> | <first words>` for each run of lines of text that lies in the text of no marker. A report SHALL end with its line `Checked:`. When no file of the manuscript holds a marker, or a file is not a LaTeX file, the agent SHALL return only one line `not examined | <the reason>`, and nothing SHALL be saved. A finished report SHALL be saved, unchanged, under `readers/` as `v<version>-agreement-<first idea>-<last idea>-<integer>.md`. The check SHALL change neither the files of the flow nor the manuscript.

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

- **WHEN** no file of the manuscript holds a line that begins `% flow:`
- **THEN** the agent returns only `not examined | the manuscript holds no marker`, nothing is saved under `readers/`, and the author is told the reason

---
### Requirement: Syncing brings the flow into line with its manuscript after the author agrees

`flow:flow-sync` SHALL bring the flow into line with its manuscript after the text of the manuscript was edited, from an agreement report of the current version that `propositions:prop-proofread` saved under `readers/`, and SHALL judge no agreement itself. When no file of the manuscript holds a marker, it SHALL change no file and say that the manuscript holds no marker linking its text to the positions of the flow and that it does not guess which text carries which position; when a file of the manuscript is not a LaTeX file, it SHALL change no file and say that only the LaTeX form of a marker is defined. When `readers/` holds no agreement report of the current version that covers the positions the author edited, it SHALL change no file and name `propositions:prop-proofread` for the agreement check. It SHALL sort every line of the report into one of these kinds and no other, and propose for it the change of the flow the table gives:

| Line of the report | Kind | Proposed change of the flow |
| ------------------ | ---- | --------------------------- |
| `content` | content changed | reword the position so that it says what the text says |
| `same` | wording changed, content the same | none |
| `deliberate` | a deliberate difference | none; for a typesetting choice that no section note records, a note `> note: typeset: …` in its section of `SOURCES.md` |
| `removed` | sentence removed | move the position to `REMOVED.md`; when no marker names the position, none unless the author says its sentence was removed, since its text may never have been written |
| `added` | sentence added with no position | a new position after the last position the marker holding the sentence names, and the marker line the author is to write before that sentence |
| `merged` | positions merged | none, and the author writes one marker naming the positions; or, when the author chooses it, move the merged positions to `REMOVED.md` and reword the position that carries them |
| `order` | position moved | move the position after the position it follows in the manuscript |
| `cannot-tell` | cannot be told | none unless the author says the content changed; then as `content` |
| `marker` | a marker problem | none; listed for the author |
| `outside` | text outside the flow | none; listed as a part of the manuscript the flow does not cover |

Before it proposes a change, it SHALL read the text of each position it would change; a position whose text is not the text the report describes SHALL be listed as changed after the report, and SHALL NOT be changed. It SHALL show every proposed change and every line of the kinds `marker` and `outside`, and SHALL write only after the author agrees in the current message, and only the changes the author agrees to. It SHALL record the changes in `DECISIONS.md` before changing the flow, as a change of the current version recorded as a comment the author says to apply at once, as the format document says; it SHALL keep the identifier rules and the tags of the format, SHALL leave every other position unchanged byte for byte, SHALL NOT change the body of a theorem-like environment without the author's word naming that environment, and SHALL NOT write the manuscript. After writing, its report SHALL say that `FLOW.md` and `SOURCES.md` changed and that the flow therefore does not stand as approved, and SHALL name the skill that does the next thing: `propositions:prop-proofread` for each reading the version owes, and otherwise `flow:flow-approve`.

#### Scenario: A manuscript without markers is refused

- **WHEN** the author asks to bring the flow into line with a manuscript none of whose files holds a line that begins `% flow:`
- **THEN** `flow:flow-sync` changes no file, says that the manuscript holds no marker linking its text to the positions of the flow and that it does not guess, and asks for no agreement

#### Scenario: Nothing is written before the author agrees

- **WHEN** the report gives `K3.4` the result `content` and the author has not yet answered the proposal
- **THEN** no file of the flow has changed

##### Example: what the author's answer allows

| The author's answer to the proposal | What is written |
| ----------------------------------- | --------------- |
| `Yes, update the flow.` | every proposed change |
| `Only K3.4.` | the change of `K3.4` |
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
