## ADDED Requirements

### Requirement: What the text needs from the flow is recorded in section notes and in WRITING.md

`SOURCES.md` MAY hold, after a section line, one note `> note: paragraph: <position ids>: <topic sentence>` for each paragraph of an idea, in the order of the text, and one note `> note: destination: <main text, appendix or supplement>` for a section or an appendix. The positions of a paragraph SHALL stand next to each other in `FLOW.md`; when an idea has such notes, each of its positions SHALL be in exactly one; and a topic sentence SHALL state nothing its positions lack. A skill that adds, moves or drops a position of such an idea SHALL bring its paragraph notes into line in the same change, and SHALL list a topic sentence that no longer fits for the author. Without a destination note a section is main text and an appendix is an appendix. Both are of the kind `note` and need no new kind of line.

`WRITING.md` SHALL be kept beside the flow by `flow:flow-write`, with the six sections `## Written from`, `## Style rules`, `## Environments`, `## Changes of environments`, `## Placeholders and open places` and `## Read by the author`. It is no part of the flow, a reader is not given it and an approval does not cover it. `## Written from` SHALL hold one line for each section written, with the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` and the heading of the last entry of `DECISIONS.md`, all as they were when its text was prepared, since a change within a version is seen by its entry and not by the version. What is done with an environment SHALL be one of `kept`, `moved to <place>`, `reworded`, `taken apart`, `not printed` and `new`, with what decided it: the heading of the entry of `DECISIONS.md`, or the author's words with the date when the author decided it while the text was written and nothing the flow says changed.

Once there is text, a change of what is said SHALL begin in the flow, a change of wording alone in the manuscript, and a sentence the author has already rewritten SHALL be brought into the flow from the manuscript. A text SHALL cite a work as a whole and SHALL print a locator only for a direct quotation, a numbered result, equation, table or figure that the sentence uses, and a book or report in which the reader could not otherwise find the passage.

#### Scenario: A comment on the manuscript changes what is said

- **WHEN** the author writes on the printed text that a claim holds for the winter timetable only
- **THEN** the flow is changed first by `flow:flow-revise`, and then the text of that position by `flow:flow-write`

##### Example: where a change begins

| What is to change | Changed first | Then |
| ----------------- | ------------- | ---- |
| a claim, a condition, a number, a source, an example, or the order | the flow, by `flow:flow-revise` | the text of the changed positions, by `flow:flow-write` |
| the wording of a sentence, and nothing it says | the manuscript | nothing: the flow does not change |
| a sentence the author has already rewritten in the manuscript, whatever it changes | the manuscript, as it stands | the flow, by `flow:flow-sync` |

##### Example: notes for the text

| Line of `SOURCES.md` | In the format |
| -------------------- | ------------- |
| `> note: paragraph: K3.1, K3.2: Until March two ferries ran the crossings.` | yes |
| `> note: paragraph: K3.1, K3.4: Until March two ferries ran the crossings.`, with `K3.2` and `K3.3` between them | no: the positions do not stand next to each other |
| `> note: destination: supplement` under `# Appendix C. The program` | yes |

## MODIFIED Requirements

### Requirement: The order of a flow has six properties

The section "The order of a flow" of `plugins/flow/docs/FLOW.md` SHALL give six properties of the order, each of which can be decided for a flow: cases are named, with their order, before the first is treated, are treated in that order, and cover what the claim is about; a topic is treated in one idea or in ideas next to each other, and a statement stands at one position, where the reader first needs it, a discussion section that recalls a result to do something else with it being no return; a question the reader would ask at a position is answered before a step that depends on the answer; an order is changed only by named operations; the general case comes before the simple case that stands for it, unless the two differ in kind and the flow says in what; and a complete example or analysis that comes later can be announced, as a kind of road map, with its section and what it will do. It SHALL give three operations that leave the argument as it is: the exchange of two neighbouring ideas of which neither uses anything the other gives, the merging of an idea into the neighbouring idea of the same topic, and the moving of an idea to an earlier place before which everything it uses has been given. An operation SHALL move positions with their ids and sources and SHALL change no claim. Any other move SHALL be made only on the author's word for that move.

#### Scenario: The cases of an argument are framed

- **WHEN** an idea names calm days, windy days and storms, and the ideas after it treat windy days and then calm days
- **THEN** the order does not have the first property: the cases come in another order than the one named, and storms are not treated

##### Example: whether an order has a property

| In the flow | Property | Holds |
| ----------- | -------- | ----- |
| `K2` names calm days, windy days and storms; `K3` treats calm days, `K4` windy days and `K5` storms | 1 | yes |
| `K2` names calm days, windy days and storms; `K3` treats windy days and `K4` calm days | 1 | no: another order, and no idea treats storms |
| `K3` treats the fare, `K4` the timetable, and `K5` gives a further reason for the fare | 2 | no: the fare is taken up again |
| `K3` gives the change of the fare in the Results, and `K9` compares it in the Discussion with an earlier study | 2 | yes |
| `K2` introduces the fare, the time and the distance; `K3` compares the fare and the time, and no position before it says that the distance is the time | 3 | no |
| `K3` treats an island with one ferry, and `K4` extends it to any number of ferries, with nothing that differs in kind | 5 | no: the general case comes second |
| `K1` says that Section 5 works through one winter timetable from the data to the decision | 6 | yes |
| `K1` uses the fare that only Section 5 derives | 6 | no: a step uses what comes later |

#### Scenario: An idea is moved earlier

- **WHEN** a comment asks to bring together two ideas about the fare, and the second uses only terms given before the first
- **THEN** the second is moved next to the first or merged into it, its positions keep their ids and sources, and no claim is changed

##### Example: the operations that leave the argument as it is

| Operation | Allowed when |
| --------- | ------------ |
| exchange two ideas that stand next to each other | neither uses anything the other gives |
| merge an idea into the idea next to it | both are about the same topic, and one point covers the positions of both |
| move an idea earlier | everything it uses has been given before its new place |

### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the properties of the order and the operations that change it, the five kinds of line of the sources file, the notes of an appendix, the two tables beside the flow, the record of the writing, support by analogy and when it is marked, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, version 1 as `flow:flow-draft` writes it and the content of it that is not yet settled included, a flow in an earlier format, where the words of each condition end (the text of its numbered item up to the first colon), and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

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

### Requirement: A manuscript written from a flow marks the text of each position

The format document SHALL state how the text of a manuscript written from a flow is linked to the positions of the flow, and these rules SHALL hold:

- A LaTeX manuscript is one whose files have names that end in `.tex`. In it a marker is a comment line of one of two forms, alone on its line, with spaces allowed before the `%`: `% flow: <position id>`, or `% flow: <position id>, <position id>` with as many ids as needed, for positions set together; and `% flow: end`, which carries no position. A comment line that is of neither form is a marker problem when, after its `%` signs and any white space, it begins with the word `flow`, in any letter case, and then has a colon, the full-width `：` included, with or without white space before it, or, after white space, a position id: `%flow:K3.4`, `% Flow: K3.4`, `% flow：K3.4` and `% flow K3.4` are such lines, and `% the flow: a plan` is a plain comment. A marker problem names no position, and it ends the text of the marker before it. A marker stands on a line that TeX reads as source: a line of an environment that prints its lines as they are, such as `verbatim`, or of a `comment` environment holds no marker. Nor does a line that TeX passes over hold a marker or text: a line between `\iffalse` and its `\fi`, or after `\endinput` or `\end{document}`. The text of a marker holds no other marker: a footnote or an added sentence that carries a position of its own inside the text of another position shares one marker with it.
- The text of a marker is the lines after it up to the line before the first of these: the next marker line of either form, the next marker problem, the next line that begins, after spaces, with one of the sectioning commands `\part`, `\chapter`, `\section`, `\subsection`, `\subsubsection`, `\paragraph` or `\appendix`, the whole name of the command, or the end of its file. Blank lines and comment lines are not text.
- Each position of `FLOW.md` whose text has been written is named by exactly one marker, and the markers stand in the order of the positions of `FLOW.md` across the files of the manuscript in the order they are read, those of a file that another includes with `\input` or `\include` at the line of that command. A marker names only positions that `FLOW.md` holds.
- A line of the manuscript that is text and lies in the text of no marker is outside the flow. A skill that compares a manuscript with its flow SHALL list every such run of lines, by file and lines, and SHALL NOT pass over it.
- A manuscript in a format other than LaTeX needs a comment form of its own, which the typesetting does not print and which stands alone on a line, and a rule for where the text of a marker ends. The format document defines only the LaTeX form; until another form is defined, a skill SHALL refuse a manuscript in another format and say why.
- The text of a position SHALL differ from its content only in wording and in two deliberate ways, and these are the only deliberate differences: a locator kept for checking, that is a page, section, equation or line of a cited work that the flow gives for the position and the text does not print; and a typesetting choice, that is positions set as a list, a table, a display or a footnote instead of as running sentences, with only the words that setting needs. A locator is recorded in the flow itself, in the content or the source line of its position; a typesetting choice is recorded in a section note of `SOURCES.md` of the form `> note: typeset: <position ids>: <how they are set>`. A check of agreement SHALL NOT report a deliberate difference as a difference. A placeholder `{PENDING: <what is to be supplied>}` in the text and the topic sentence of a paragraph are no differences either: a position whose text holds a placeholder and otherwise says what the position says SHALL have the result `cannot-tell`, no change of the flow SHALL be proposed because of a placeholder, and a topic sentence, which stands in the text of the first position of its paragraph, adds nothing when it only says together what positions or the point of its idea say.
- The agreement of a manuscript with its flow is judged by `propositions:prop-proofread`, whose report is saved under `readers/` as `v<version>-agreement-<first idea>-<last idea>-<integer>.md`, its integer one more than the largest integer of the agreement reports with that range and that version already in `readers/`, and 1 when there is none.
- A change that `flow:flow-sync` makes to bring the flow into line with its manuscript belongs to the current version and is recorded as a comment the author says to apply at once: `Author's words:` quotes the author's agreement and, for each position changed, the text of its marker as the author left it, after its file and line; a change made after the version's sequential reading gives the entry its lines `Read again in:` like any other change.

#### Scenario: The text of a marker ends at a heading

- **WHEN** a marker `% flow: K3.4` is followed by two lines of text, a blank line and the line `\section{Results}`
- **THEN** the text of `K3.4` is the two lines, and the line `\section{Results}` is outside the flow

##### Example: lines of a manuscript and what they are

| Line | What it is |
| ---- | ---------- |
| `% flow: K3.4` | a marker of `K3.4` |
| `% flow: K4.1, K4.2` | a marker of `K4.1` and `K4.2`, set together |
| `% flow: end` | the end of the text of the marker before it |
| `%flow:K3.4` | a marker problem: neither form |
| `% flow：K3.4`, with a full-width colon | a marker problem: neither form |
| `\section{Results}` | ends the text of the marker before it; outside the flow |
| `\begin{abstract}` before any marker | outside the flow |
| `The second ferry was withdrawn in April.` after `% flow: K3.4` | text of `K3.4` |

#### Scenario: A deliberate difference is not a difference

- **WHEN** the content of `K3.4` gives `Harbour Office (2025), p. 4`, its text cites `Harbour Office (2025)` without the page, and the text otherwise says what `K3.4` says
- **THEN** the agreement check gives `K3.4` the result `deliberate`, not `content`

##### Example: differences and whether they are deliberate

| Difference between the text and the position | Deliberate |
| -------------------------------------------- | ---------- |
| the page of a cited work is not printed | yes, a locator |
| `K4.1`, `K4.2` and `K4.3` are set as a list after `Three crossings ran:` | yes, a typesetting choice |
| the text says `April` where the position says `March` | no |
| the text adds `because the harbour was closed` | no |

#### Scenario: A manuscript in another format is refused

- **WHEN** the manuscript named for a comparison is a Markdown file
- **THEN** the skill compares nothing and says that only the LaTeX form of a marker is defined

##### Example: files of a manuscript and whether they are compared

| File named for the comparison | Compared |
| ----------------------------- | -------- |
| `main.tex` | yes |
| `sections/setting.tex` | yes |
| `paper.md` | no: only the LaTeX form of a marker is defined |
| `paper.docx` | no: only the LaTeX form of a marker is defined |
