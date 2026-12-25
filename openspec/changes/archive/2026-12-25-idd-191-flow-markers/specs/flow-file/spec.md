## MODIFIED Requirements

### Requirement: A manuscript written from a flow marks the text of each position

The format document SHALL state how the text of a manuscript written from a flow is linked to the positions of the flow, and these rules SHALL hold:

- A LaTeX manuscript is one whose files have names that end in `.tex`. In it a marker is a comment line of one of two forms, alone on its line, with spaces allowed before the `%`: `% flow: <position id>`, or `% flow: <position id>, <position id>` with as many ids as needed, for positions set together; and `% flow: end`, which carries no position. A comment line that is of neither form is a marker problem when, after its `%` signs and any white space, it begins with the word `flow`, in any letter case, and then has a colon, the full-width `：` included, with or without white space before it, or, after white space, a position id: `%flow:K3.4`, `% Flow: K3.4`, `% flow：K3.4` and `% flow K3.4` are such lines, and `% the flow: a plan` is a plain comment. A marker problem names no position, and it ends the text of the marker before it. A marker stands on a line that TeX reads as source: a line of an environment that prints its lines as they are, such as `verbatim`, or of a `comment` environment holds no marker. Nor does a line that TeX passes over hold a marker or text: a line between `\iffalse` and its `\fi`, or after `\endinput` or `\end{document}`. The text of a marker holds no other marker: a footnote or an added sentence that carries a position of its own inside the text of another position shares one marker with it.
- The text of a marker is the lines after it up to the line before the first of these: the next marker line of either form, the next marker problem, the next line that begins, after spaces, with one of the sectioning commands `\part`, `\chapter`, `\section`, `\subsection`, `\subsubsection`, `\paragraph` or `\appendix`, the whole name of the command, or the end of its file. Blank lines and comment lines are not text.
- Each position of `FLOW.md` whose text has been written is named by exactly one marker, and the markers stand in the order of the positions of `FLOW.md` across the files of the manuscript in the order they are read, those of a file that another includes with `\input` or `\include` at the line of that command. A marker names only positions that `FLOW.md` holds.
- A line of the manuscript that is text and lies in the text of no marker is outside the flow. A skill that compares a manuscript with its flow SHALL list every such run of lines, by file and lines, and SHALL NOT pass over it.
- A manuscript in a format other than LaTeX needs a comment form of its own, which the typesetting does not print and which stands alone on a line, and a rule for where the text of a marker ends. The format document defines only the LaTeX form; until another form is defined, a skill SHALL refuse a manuscript in another format and say why.
- The text of a position SHALL differ from its content only in wording and in two deliberate ways, and these are the only deliberate differences: a locator kept for checking, that is a page, section, equation or line of a cited work that the flow gives for the position and the text does not print; and a typesetting choice, that is positions set as a list, a table, a display or a footnote instead of as running sentences, with only the words that setting needs. A locator is recorded in the flow itself, in the content or the source line of its position; a typesetting choice is recorded in a section note of `SOURCES.md` of the form `> note: typeset: <position ids>: <how they are set>`. A check of agreement SHALL NOT report a deliberate difference as a difference.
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
