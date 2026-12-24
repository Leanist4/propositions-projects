## MODIFIED Requirements

### Requirement: The command proposes a plan for a manuscript of several files

A location MAY name any file of the main file's input tree, read by the rules of the capability `citation-order`; a location that names no file, or names exactly `main.tex`, names the main file; any other spelling (`./main.tex`) is looked for among the files the main file reads, where the main file is not, and is refused. Files are told apart by their names as Swift compares strings: two files of a tree whose names differ only in Unicode normalisation are taken for one (issue 105). The tree is read only when a location names another file: a manuscript whose locations all name the main file is answered whatever its `\input` lines lead to, and a tree that cannot be read is refused with exit 2 only then. The lines of each file are grouped into paragraphs on their own: a paragraph does not run from one file into another, so a proposition in another file than the proposition before it always starts a paragraph, also when the text returns to a run of lines it had left. A location whose file is not in the tree (a file the main file does not read, a file that does not exist, a path from the root of the file system) SHALL be refused with exit 2.

The list holds `id` and `first_prop` only, as the structure sidecar's format has it; the file of a paragraph is the file in the location of its first proposition.

#### Scenario: A ledger of a manuscript of several files gets a plan

- **WHEN** the command runs on a ledger whose locations name files of the manuscript's input tree
- **THEN** it prints a paragraph plan and exits with 0

##### Example: a manuscript of several files gets a plan

- **GIVEN** a main file whose line 1 is text, line 2 reads `sections/a`, lines 3 and 4 are text, line 5 is empty and line 6 reads `sections/b`; `sections/a` with text on lines 1, 2 and 4; `sections/b` with text on lines 1 and 3; and a ledger with propositions, in this order, at main line 1, `sections/a` lines 1, 2 and 4, main lines 3 and 4, and `sections/b` lines 1 and 3
- **WHEN** the command runs
- **THEN** it prints six paragraphs and nothing else, `p-1` to `p-6`, each with `id` and `first_prop` only, which start with the propositions at main line 1, `sections/a` line 1, `sections/a` line 4, main line 3, `sections/b` line 1 and `sections/b` line 3

##### Example: a location outside the input tree is refused

- **GIVEN** the same manuscript, with a file `sections/unused` that the main file does not read, and a ledger whose second proposition is at one of these:

| Location | The message says |
| -------- | ---------------- |
| `sections/unused.tex:L1` | the file is not in the manuscript's input tree |
| `sections/none.tex:L1` | the file is not in the manuscript's input tree |
| `sections/alias.tex:L1`, a symbolic link to `sections/a.tex`, which the tree reads | the file is not in the manuscript's input tree; it is the file the tree has as `sections/a.tex` |
| `/abs/a.tex:L1` | the file is not in the manuscript's input tree |
| `/main.tex:L1` | the file is not in the manuscript's input tree |
| `/sections/a.tex:L1`, where the tree reads `sections/a.tex` | the file is not in the manuscript's input tree |
| `sections/a.tex:L3`, an empty line | the location is not inside a TeX paragraph |
| `sections/b.tex:L9`, past the end | the location is not inside a TeX paragraph |

- **WHEN** the command runs
- **THEN** it exits with 2, prints nothing on standard output and one line that starts with `error: ` on standard error
