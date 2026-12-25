# placeholders Specification

## Purpose

TBD - created by archiving change 'idd-81-placeholders'. Update Purpose after archive.

## Requirements

### Requirement: Every placeholder left in a manuscript is listed

`propositions placeholders --tex <main file>` SHALL read every file of the main file's input tree and list each placeholder: a place that begins with `{PENDING:`, the form of the `write` specification. The files come in the order of the input tree and the places of a file in the order of its text. A placeholder ends at the closing brace of its group, and can run over a line break.

Only what is surely a comment does not count: the text from a `%` to the end of its line, and a `comment` or `filecontents` environment up to its first `\end`. Everything else counts, also what LaTeX prints as it is written (`\verb`, `\Verb`, `\lstinline`, `\mintinline`, an address, a verbatim environment, `alltt`) and the options of such a command, and text after `\end{document}` or in a branch that is switched off, because the command does not run LaTeX. A `%` inside a text that is printed as it is written starts no comment. For each placeholder that does not count, the command SHALL print the line `in a comment, not counted: <file>:L<line>`, so that a text taken for a comment by mistake is seen; these lines do not change the exit code.

For each placeholder the command SHALL print one line, `<file>:L<line>: to be supplied: <what>`, with the text as it is written, without its comments, each run of white space as one space, and the line on which the placeholder begins. When no closing brace comes before the next empty line, or when nothing is said after the colon, the line says so instead; neither is passed over. A file is named from the directory of the main file, symbolic links resolved.

A command that names a file which the input tree does not hold SHALL be printed as `not read: <file>:L<line>: <command>`, one line for each command: `\input` or `\include` without a brace or with its brace on a later line, `\InputIfFileExists`, and the commands of the packages `import` and `subfiles`. The input tree is the one of the specification `citation-order`, which does not follow these forms. An `\input` or `\include` that is a token of `\let` names no file. A use of the name that `\let` gives it (`\let\read=\input`, then `\read{part}`), in any file of the tree, counts as an `\input` that the tree does not follow.

The last line is `<n> placeholder(s) in <m> file(s)`, followed by `, <k> in a comment` and `, <u> file(s) not read` when there are any.

Exit codes: 0, no placeholder and no file that is not read; 1, a placeholder, or a command whose file is not read; 2, the input tree cannot be read by the rules of `citation-order` (a file that is missing or is not UTF-8, an input that leads back to itself, nesting that is too deep, an absolute path), with the reason and no list.

#### Scenario: Placeholders are left in the manuscript

- **WHEN** a manuscript or a file it inputs holds a placeholder
- **THEN** the command names the file, the line and what is to be supplied, and exits with 1

##### Example: a placeholder in the main file and one in an included file

- **GIVEN** `main.tex` with `We tested {PENDING: the number of participants} people.` on line 2 and `\input{sections/results}`, and `sections/results.tex` whose lines 3 and 4 hold `{PENDING: the estimate` and `  and its {95\%} interval}`
- **WHEN** `propositions placeholders --tex main.tex` runs
- **THEN** it prints `main.tex:L2: to be supplied: the number of participants`, `sections/results.tex:L3: to be supplied: the estimate and its {95\%} interval` and `2 placeholder(s) in 2 file(s)`, and exits with 1

##### Example: what counts

- **GIVEN** a manuscript of one file
- **WHEN** it holds the text on the left
- **THEN** the command lists what is on the right

| Text | Listed |
|---|---|
| `% {PENDING: a}`, also after other text on the line | in a comment, not counted |
| a `comment` or a `filecontents` environment that holds `{PENDING: a}` | in a comment, not counted |
| `\begin{comment} old \end{comment} {PENDING: a}` on one line | `to be supplied: a` |
| `\newcommand{\bc}{\begin{comment}}`, and `{PENDING: a}` on the next line | `to be supplied: a` |
| `\begin{lstlisting}[caption={Fit, {PENDING: a}}]` | `to be supplied: a` |
| `\Verb\|100%\| {PENDING: a}`, and the same after `\verb`, `\mintinline` and `\url` | `to be supplied: a` |
| a `verbatim` or `alltt` environment with `{PENDING: a}` after a `%` | `to be supplied: a` |
| `5\% {PENDING: a}` | `to be supplied: a` |
| `{PENDING: a % not this }`, and `b}` on the next line | `to be supplied: a b` |
| `{PENDING: a \verb\|}\| b}` | `to be supplied: a \verb\|}\| b` |
| `{PENDING: a` and `b}` with a `comment` environment between them that holds an empty line | `to be supplied: a b` |
| `\cite{{PENDING: key}} {PENDING: b}` | two placeholders |
| `{PENDING: a % x`, an empty line, `b}` | a placeholder without a closing brace |
| `{PENDING: }` | a placeholder that does not say what is to be supplied |
| `{PENDING: a}` after `\end{document}`, or between `\iffalse` and `\fi` | `to be supplied: a` |

#### Scenario: A manuscript without a placeholder

- **WHEN** no file of the input tree holds a placeholder
- **THEN** the command prints `0 placeholder(s) in <m> file(s)` and exits with 0

#### Scenario: A file that is not read

- **WHEN** a command names a file that the input tree does not hold
- **THEN** the command prints a line that begins `not read:` for it, and exits with 1

##### Example: files that are not read

- **GIVEN** `part.tex` with a placeholder, and a main file that reads it with the command on the left
- **WHEN** `propositions placeholders --tex main.tex` runs
- **THEN** it prints the lines on the right

| Main file | Lines that begin `not read:` |
|---|---|
| `\subimport{a/}{b}\import{c/}{d}` on one line | two |
| `\input part` | one, `\input{part}` |
| `\input` with `{part}` on the next line | one, `\input{part}` |
| `\InputIfFileExists{part}{}{}` or `\subfile{part}` | one |
| the commands in a comment or in `\verb` | none |
| `\input{part}`, and `\input part` later | none: the file is read |
| `\let\read=\input{part}`, or `\let\oldinput\input` with `\section{A}` on the next line | none: no file is named |
| `\let\read=\input`, with `\read{part}\read part` on the next line | two, `\read{part}` each |

#### Scenario: The input tree cannot be read

- **WHEN** an `\input` names a file that is not there, the file that holds it, or an absolute path, or the main file is not UTF-8
- **THEN** the command prints the reason to standard error and no list, and exits with 2

<!-- @trace
source: idd-81-fix1
updated: 2026-12-24
code:
  - CHANGELOG.md
  - CLAUDE.md
  - Sources/PropositionsKit/CLI.swift
  - Sources/PropositionsKit/Placeholders.swift
  - plugins/propositions/catalog/obligations.yaml
  - plugins/propositions/docs/OBLIGATIONS.md
  - tests/PropositionsKitTests/PlaceholdersTests.swift
tests:
  - tests/test_plugin_payload_tracked.py
-->