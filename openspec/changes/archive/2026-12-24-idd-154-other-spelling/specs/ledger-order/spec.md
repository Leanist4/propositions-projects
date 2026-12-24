## MODIFIED Requirements

### Requirement: With a main file the command orders a manuscript of several files

With `--tex`, the place of an anchor SHALL be the position of the first line of its `location` in the manuscript's reading order, read from the main file's input tree by the rules of the capability `citation-order` (the requirement "Reading order comes from each proposition's location and the input tree"): the lines of an included file come where the main file includes it. The order across files is therefore the order in which the main file's tree reads them, and not an order listed in the ledger's `_meta.json`: a list of files does not say at which line of the main file each is read, and the citation-direction check already uses the tree.

A location whose file is not in the tree SHALL be refused with exit 2; when the name leads to a file of the tree all the same, the message adds the tree's own name for it, as the capability `citation-order` says. A tree that cannot be read (a missing file, a cycle, a tree too deep) SHALL be refused with exit 2. The places that hold several propositions are printed as `<n> place(s) hold several propositions on the same line, check their order: <file>:<line>, <file>:<line>`, in reading order, with `main.tex` for the main file.

#### Scenario: A ledger of a manuscript of several files can be checked

- **WHEN** the command runs with `--tex` on a ledger whose locations name files of the manuscript's input tree
- **THEN** it says whether the ledger's lines are in the manuscript's reading order

##### Example: a manuscript of several files is ordered through its input tree

- **GIVEN** a main file of five lines that reads `sections/a` at line 2 and `sections/b` at line 4, where `sections/a` reads `sections/deep` at its line 3, and a ledger with seven propositions in this order: main line 5, `sections/a` line 4, main line 1, `sections/b` line 2, `sections/deep` line 1, main line 3, `sections/a` line 1
- **WHEN** the command runs with `--tex main.tex`, then with `--write`
- **THEN** the dry run prints `7 line(s) move` and exits with 1; after writing, the ledger's propositions are in the order main 1, `sections/a` 1, `sections/deep` 1, `sections/a` 4, main 3, `sections/b` 2, main 5, and a further dry run prints `already in reading order`

##### Example: propositions that start on the same line of the same file are reported

- **GIVEN** the same manuscript, and a ledger with two propositions that start at line 2 of `sections/a`, one at line 2 of `sections/b`, and two at line 5 of the main file, one written `main.tex:L5` and one `L5`
- **WHEN** the command runs with `--tex main.tex`
- **THEN** it prints `2 place(s) hold several propositions on the same line, check their order: sections/a.tex:2, main.tex:5`, then `already in reading order`, and exits with 0

##### Example: what cannot be ordered is refused and nothing is written

- **GIVEN** the same manuscript and a ledger of two propositions
- **WHEN** the command runs with `--write` and one of these holds:

| What holds | The message says |
| ---------- | ---------------- |
| no `--tex`, and a location in `sections/a.tex` | the location names another file; pass `--tex` |
| a location in `sections/zz.tex`, which the tree does not read | the file is not in the input tree of `main.tex` |
| a location in a file written from the root of the file system | the file is not in the input tree |
| a location in `sections/alias.tex`, a symbolic link to `sections/a.tex` | the file is not in the input tree of `main.tex`; it is the file the tree has as `sections/a.tex` |
| a main file that does not exist | the main file cannot be read |
| a ledger that does not exist | the ledger was not found |
| a directory where the ledger is named | the ledger was not found |

- **THEN** it exits with 2, prints nothing on standard output and one line that starts with `error: ` on standard error, the ledger has the bytes it had, and no other file is beside it
