## MODIFIED Requirements

### Requirement: The agreement of a manuscript with its flow is judged by prop-proofread

Besides its two procedures for a flow, `propositions:prop-proofread` SHALL offer the agreement check of a manuscript with its flow, judged by the agent `propositions:flow-agreement-checker`, which has Read as its only tool, a fresh agent for every check. The task message SHALL hold the path of `FLOW.md`, the paths of the files of the manuscript in the order they are read, and the range of ideas to examine by its first and last idea id, and nothing else; the agent SHALL NOT be given `SOURCES.md`, `REMOVED.md`, `DECISIONS.md`, `APPROVALS.md`, the conversation or an earlier report. The agent SHALL find the text of each position by its marker, as the format document defines markers, and SHALL give every position of the range one line `<position id> | <result> | <file>:<line of its marker, or none> | <note>` with one of these seven results and no other:

| Result | When |
| ------ | ---- |
| `same` | the text says what the position says, in the same words or in other words |
| `deliberate` | the text says what the position says and differs from its content only by one or both of the two deliberate differences of the format document; the note names which |
| `content` | the text does not say what the position says: it says something else, says it more or less strongly or under other conditions, or leaves part of it out; the note says what. When the text also holds a sentence of the kind `added` describes, the result is `content` and the note names that sentence too |
| `added` | the text says what its positions say and also, in one or more sentences, a proposition that no position of the flow says; the note gives the first words of each such sentence. A sentence split into two whose second sentence carries a proposition of its own is of this kind |
| `removed` | no marker names the position, or its marker has no text, and no text of the manuscript, inside or outside the markers, says what the position says; the note says which of the two |
| `merged` | no marker names the position, or its marker has no text, and the text of the marker of another position says what it says; the note names that position |
| `cannot-tell` | the agent cannot decide between `same` and another result; the note names the results it cannot decide between |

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
| `cannot-tell` | cannot be told | none unless the author says the content changed; then as `content` |
| `marker` | a marker problem | none; listed for the author |
| `outside` | text outside the flow | none; listed as a part of the manuscript the flow does not cover |

One added sentence SHALL be proposed as one new position, also when the lines of two positions name it, and not at all when a position of the flow already says it. Nothing SHALL be proposed for a position that a line `marker` concerns until the author has corrected the marker and the check has been made again. Before it proposes a change, it SHALL read the text of each position it would change, and the position as the flow has it now; a position whose text is not the text the report describes, or whose content the note no longer describes, SHALL be listed as changed after the report, and SHALL NOT be changed. It SHALL show every proposed change, numbered, with the kind the report gave it, and every line of the kinds `marker` and `outside`, and SHALL write only after the author agrees in the current message, and only the changes the author agrees to; when the author gives a position another kind, the proposal for it SHALL follow the author's kind and be shown again before anything is written for it. When the field line says that analogy is not accepted, it SHALL mark a position it writes or rewords that is supported only by analogy, as `flow:flow-revise` does. It SHALL record the changes in `DECISIONS.md` before changing the flow, as a change of the current version recorded as a comment the author says to apply at once, as the format document says; it SHALL keep the identifier rules and the tags of the format, SHALL leave every other position unchanged byte for byte, SHALL NOT change the body of a theorem-like environment without the author's word naming that environment, and SHALL NOT write the manuscript. After writing, its report SHALL say which of `FLOW.md` and `SOURCES.md` changed and that the flow therefore does not stand as approved, and SHALL name the skill that does the next thing: `propositions:prop-proofread` for each reading the version owes, and otherwise `flow:flow-approve`.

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
