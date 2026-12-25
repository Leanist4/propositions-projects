# ledger-overlap Specification

## Purpose

Defines `propositions overlap`, which reports two live records of a ledger whose text takes the same words of the manuscript: which files and records it reads, how it finds the words a record takes, what it prints, and what it cannot judge.

## Requirements

### Requirement: Two live propositions do not take the same words

`propositions overlap --jsonl <ledger> --tex <main file>` SHALL report each two propositions without `retired` whose texts share at least one character of one file of the main file's input tree, with the lines and the words they share, and exit with 1. A text SHALL be looked for with every run of white space read as one space, also where the same words stand elsewhere exactly as written; not in a comment, and not as part of a longer word. A line that is all comment between two lines of the text is read as `revise relocate` reads it (the capability `revise`). A text whose place in the manuscript is found only after mathematics or macros are normalised SHALL be named in a warning and compared with nothing.

A text that stands in several places SHALL be placed where its lines lie within its `location`. When none or several do, the proposition SHALL be named in a warning, with the places, and compared with nothing; a warning alone exits with 0.

There is one exception: a text that lies within the braces of a `\footnote{…}` and a text that holds that footnote's contents whole are not an overlap. No other shared text is allowed because it resembles this case.

A file that cannot be read, a line of the ledger that is not JSON, and a proposition with no text SHALL exit with 2.

#### Scenario: Two records of one sentence

- **WHEN** the text of one record runs past its sentence into the next, which has a record
- **THEN** the two are reported

##### Example: a text that runs into the next sentence

- **GIVEN** the manuscript `The map is open. It is also closed.`, the live texts `The map is open. It is also` (`a`) and `It is also closed.` (`b`)
- **WHEN** `propositions overlap` runs
- **THEN** it prints `overlap a and b: main.tex:L1: It is also` and exits with 1

##### Example: a short text that is repeated

- **GIVEN** a manuscript with `This is clear.` on lines 1 and 3, and twice on line 4
- **WHEN** a record of that text gives line 3, and then line 4
- **THEN** the first is placed on line 3; the second is a warning that names all four places, and the command exits with 0

##### Example: the text of a footnote

- **GIVEN** a record of a sentence with its `\footnote{It is small in one group. We return to it.}`, and a record of `It is small in one group.`
- **WHEN** `propositions overlap` runs
- **THEN** it reports nothing and exits with 0

##### Example: a sentence with a comment line in it

- **GIVEN** a manuscript with `The map is`, `% why` and `open.` on its three lines, and records of `The map is open.`, with a line break and without the comment, and of `open.`
- **WHEN** `propositions overlap` runs
- **THEN** it prints `overlap a and b: main.tex:L3: open.` and exits with 1
