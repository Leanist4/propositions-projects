## ADDED Requirements

### Requirement: The code pass stops at a file it cannot read and knows every bibliography entry

The code pass (`audit-code-manuscript.py`, rule R3) SHALL read each script in the encoding the script declares, by default UTF-8, a byte-order mark allowed, as Python does, and each Markdown document as UTF-8. When one of them cannot be read, because its bytes are not in that encoding, because the encoding is not one of text that Python knows, or because the system refuses it or does not let the pass look at it, the pass SHALL print no report, print, after any warnings, one line on standard error that starts with `error: cannot read ` and names the file, and exit with 2, so that `run-audit.sh` stops with exit 2 and writes no report that shows the pass without findings. A script that is read but is not valid Python, and a script whose name is a link to nothing, SHALL give a warning that names it, and the pass goes on with the others.

A key of a bibliography SHALL count for the severity FYI by the rules of `propositions audit citations`: every entry `@<type>{<key>,` or `@<type>(<key>,` counts, whatever its type, except `@string`, `@comment` and `@preamble`, and an entry written inside the body of `@comment` or inside a field is not one. An entry whose brace or parenthesis never closes is not one either, and a brace too many further on can close it there, so that the entries between are part of it. The pass reads every `.bib` file under the manuscript directory, declared or not.

#### Scenario: A file of the code pass cannot be read

- **WHEN** a script or a document that the code pass reads is not in its encoding
- **THEN** the audit ends as a tool error that names the file, not as an audit without findings

##### Example: a file that is not UTF-8 stops the code pass

- **GIVEN** a code directory with a script that holds the byte `0xff` and declares no encoding, or a document under `docs` that holds the byte `0xe9` alone
- **WHEN** the code pass runs
- **THEN** it exits with 2, prints nothing on standard output, and its one line on standard error names the file; `run-audit.sh` on the script exits with 2 and writes no report

##### Example: a script in the encoding it declares is read

- **GIVEN** a script that begins with `# -*- coding: latin-1 -*-`, holds the byte `0xe9` and defines `fit_latin`, one that begins with a byte-order mark and defines `fit_mark`, and a document that names both in backticks
- **WHEN** the code pass runs
- **THEN** it exits with 0

#### Scenario: A document names a key of the bibliography

- **WHEN** a document names in backticks a key of an entry of any type
- **THEN** the finding is FYI, not definite

##### Example: the code pass knows every entry type

- **GIVEN** a `refs.bib` with entries of the types `software`, `dataset`, `Thesis`, `report`, `software-release`, `MISC` written with parentheses, `online` without fields, and `article` with white space around its key; a `@string`, a `@comment` that holds an entry and a `@preamble`; a `book` whose note holds text shaped as an entry; and a document that names all their keys
- **WHEN** the code pass runs
- **THEN** the keys of the nine entries are FYI, and the four other names are definite
