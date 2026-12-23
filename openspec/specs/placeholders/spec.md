# placeholders Specification

## Purpose

TBD - created by archiving change 'idd-81-placeholders'. Update Purpose after archive.

## Requirements

### Requirement: Every placeholder left in a manuscript is listed

`propositions placeholders --tex <main file>` SHALL read every file of the main file's input tree and list each placeholder: a place that begins with `{PENDING:`, the form of the `write` specification. The files come in the order of the input tree and the places of a file in the order of its text. A placeholder ends at the closing brace of its group, and can run over a line break.

A comment, the body of a `comment` environment and the body of a `filecontents` environment do not count. The text that LaTeX prints as it is written counts: `\verb`, a verbatim environment, an address. Text after `\end{document}` or in a branch that is switched off counts too, because the command does not run LaTeX.

For each placeholder the command SHALL print one line, `<file>:L<line>: to be supplied: <what>`, with each run of white space as one space and the line on which the placeholder begins. When no closing brace comes before the next empty line, or when nothing is said after the colon, the line says so instead; neither is passed over. The last line is `<n> placeholder(s) in <m> file(s)`.

A file that `\subimport`, `\subfile` or `\import` names is not read. The command SHALL print a line that begins `not read:` for each, and add their number to the last line.

Exit codes: 0, no placeholder and every file read; 1, a placeholder, or an import whose file is not read; 2, the main file or a file of the input tree cannot be read as UTF-8.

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
| `% {PENDING: a}`, also after other text on the line | nothing |
| a `comment` environment that holds `{PENDING: a}` | nothing |
| `5\% {PENDING: a}` | `to be supplied: a` |
| `{PENDING: a % not this }`, and `b}` on the next line | `to be supplied: a b` |
| a `verbatim` environment that holds `% {PENDING: a}` | `to be supplied: a` |
| `\cite{{PENDING: key}} {PENDING: b}` | two placeholders |
| `{PENDING: a`, an empty line, `b}` | a placeholder without a closing brace |
| `{PENDING: }` | a placeholder that does not say what is to be supplied |

#### Scenario: A manuscript without a placeholder

- **WHEN** no file of the input tree holds a placeholder
- **THEN** the command prints `0 placeholder(s) in <m> file(s)` and exits with 0

#### Scenario: A file that is not read

- **WHEN** the main file holds `\subimport{a/}{b}` and no placeholder
- **THEN** the command prints a line that begins `not read:`, the last line says that one import was not read, and it exits with 1

<!-- @trace
source: idd-81-placeholders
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