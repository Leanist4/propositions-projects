## MODIFIED Requirements

### Requirement: Every entry and every citation is listed

`cite-check list --tex <main file>` SHALL read every file of the main file's input tree and the bibliography by the rules of the citations audit in the capability `manuscript-audit`, with the same code. It SHALL print each entry of the bibliography once, with its file, its line, its key and its text as it is written, and each key of each citation command with its file, its line, the command and its optional arguments as written, in the reading order of the manuscript. `\nocite` lists a work and says nothing about it, so it is no citation to check, but an entry it names is cited. After these come the keys that are cited and not listed, each at its first place, and the entries that are listed and not cited.

With `--records` it SHALL print instead one record for each entry and each citation, with what the manuscript gives filled in and the judgments empty.

What the manuscript holds and the command does not read, or cannot tell that it has read, SHALL be named with its place, each in a line on standard error that begins `[warn] not read:`:

- a file: the forms of `\input` and `\include` and the other commands that the specification `placeholders` lists as not read, a remote bibliography, `\nobibliography`, `\defaultbibliography`, a command `\bibliography<name>` (package `multibib`) that names a file, and a command that declares a bibliography and names none;
- a citation command that is used and has no key that can be read, and a `\bibitem` without one;
- a citation command in the definition of a macro whose uses are not listed. The uses are listed when the name of the macro is that of a citation command and the only key in its definition is the parameter that stands in the first `{…}` of a use;
- a citation command, a `\bibitem` or a command that declares a bibliography which the audit leaves out and the reading of the specification `placeholders`, which leaves out only what is surely a comment or printed as it is written, does not;
- a second entry with the key of a `\bibitem`, because LaTeX prints both;
- the manuscript, when it has no entry and no citation and nothing else is named.

Exit codes: 0, everything was read; 1, something was not read; 2, an input cannot be read or an argument is wrong.

#### Scenario: A manuscript is listed

- **WHEN** `cite-check list` runs on a manuscript
- **THEN** it names every entry and every citation with its place

##### Example: the list of a manuscript in two files

- **GIVEN** `main.tex` with `\citep[see][p.~3]{B, A}` and `\nocite{Quiet}` on line 1, `\input{sections/a}` on line 2, `\cite{A}` and `\verb|\cite{Verbatim}|` on line 3 and `\bibliography{refs}` on line 4; `sections/a.tex` with `\citet*{C}` on line 1 and a `\bibitem {Quiet}` on line 3; and `refs.bib` with `A`, `Unused` and `B`
- **WHEN** `cite-check list --tex main.tex` runs
- **THEN** it lists the entries `Quiet`, `A`, `Unused` and `B`; the citations of `B` and `A` on line 1 of the main file, each with `[see][p.~3]`, of `C` in `sections/a.tex` and of `A` on line 3, in this order; `C` as cited and not listed; and `Unused` as listed and not cited

#### Scenario: A file is not read

- **WHEN** the manuscript names a file that the command does not read
- **THEN** `list` and `check` exit with 1, and `check` prints a line `[C6]` for each and is not clear

##### Example: what is not read

- **GIVEN** a manuscript whose one citation and one entry have records that hold, and `sections/a.tex` with another citation
- **WHEN** one of these is added: `\input sections/a`; `\input` with its brace, or with its file name, on the next line; `\InputIfFileExists{sections/a}{}{}`; `\subfile{sections/a}`; `\subfileinclude{sections/a}`; `\includefrom{sections/}{a}`; `\inputfrom{sections/}{a}`; `\nobibliography{more}`; `\bibliographysup{more}`; `\bibliography\mybibs`
- **THEN** `check` prints one line `[C6]` that names the command and its line, and ends with `cite-check: STOP`

#### Scenario: A citation or an entry is not read

- **WHEN** the manuscript cites or lists a work in a way the command cannot follow
- **THEN** `list` and `check` exit with 1, and `check` prints a line `[C6]` for each and is not clear

##### Example: citations that cannot be read

- **GIVEN** the manuscript of the example "what is not read"
- **WHEN** the text on the left is added
- **THEN** `check` prints a line `[C6]` for the command on the right, and ends with `cite-check: STOP`

| Text | Command |
|---|---|
| `\newcommand{\see}[2]{(see \cite[#1]{#2})}`, `\def\see#1{\cite{#1}}` or `\let\see\cite` | `\cite`, in the definition of `\see` |
| `\newcommand{\mycite}[2]{\cite{#1}\citep{#2}}` | `\citep`, in the definition of `\mycite` |
| `\newcommand{\mycite}[2][]{\citep[#1]{#2}}`, `\let\oldcite\cite` | none: a use of `\mycite` or `\oldcite` is listed |
| `\cite\thekey`, `\cite[a][b][c]{K}` | `\cite` |
| `\newcommand{\entry}[1]{\bibitem{#1}}` | `\bibitem` |
| `\newcommand{\bc}{\begin{comment}}`, and `\cite{K}` on the next line | `\cite` |
| `\url\|50%\| \cite{K}` | `\cite` |

##### Example: a command that is typeset

- **GIVEN** the manuscript of the example "what is not read"
- **WHEN** `Type \string\cite{K}.` is added
- **THEN** `check` prints what it printed before: nothing is cited there

##### Example: citations in rare forms

- **GIVEN** the manuscript of the example "what is not read"
- **WHEN** one of these is added: `\Verb|50%| \cite{K}`, `\cite<see>[p.~4]{K}`, `\citeA<compare>{K}`, `\newcite{K}`, `\textcquote[4]{K}{text}`, `\foreigntextcquote{german}[4]{K}{text}`, `\begin{displaycquote}[4]{K}`, a `lstlisting` whose caption holds `\cite{K}`, `\begin{comment} old \end{comment}` on one line and `\cite{K}` on the next
- **THEN** the citation is listed, and `check` asks for its record with `C3`
