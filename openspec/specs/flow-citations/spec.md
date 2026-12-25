# flow-citations Specification

## Purpose

An author checks the citations of a flow before its sentences are written: whether each position that needs a source has one, with its place, and whether the source says it. What a work says is judged by readers. This capability states the mechanical steps around them: the files they are given, the table of the works, the form of their answers, the search for each quotation on its page, and the changes that only add to a citation.

## Requirements

### Requirement: The flow is given to the readers one section at a time

`propositions flow cite-split <directory> --out <directory>` SHALL write one file for each section and each appendix that holds a position, named after its line, as `section-2.md` and `appendix-b.md`. A file SHALL hold the version, the SHA-256 of `FLOW.md` and of `SOURCES.md`, the section line, and each idea with its point and its positions; a position SHALL be written with all its continuation lines and, under it, its source line after `= sources: `. The directory of `--out` SHALL be one that is not there or an empty one, and no file SHALL be written over.

#### Scenario: A position of several lines stays whole

- **WHEN** the position `K3.3` has two continuation lines
- **THEN** both are in the file of its section, and its source line follows the second

##### Example: the files of the readers

| The flow holds | File | The reader's answer |
| -------------- | ---- | ------------------- |
| `# Section 2. Setting`, with three positions | `section-2.md` | `section-2.json` |
| `# Appendix B. Proofs`, with one position | `appendix-b.md` | `appendix-b.json` |
| `# Section 9. Funding`, with no position | none | none |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: A full text is matched by its bytes and never by a key

`propositions flow cite-works --library <file> --bib <file> --fulltext <directory> [--out <file>]` SHALL match each PDF of the directory with the entry of the library whose `akashic.sources` holds `sha256:` and the SHA-256 of the file. The library is read as the command line of the bibliography prints it, the JSON of `akashic get-entry --json`: a list, one object, or one object on each line, each with a `citekey`; this command reads no store of a library itself. An entry SHALL be matched with the one of the BibTeX file that has the same DOI, compared without its address and in lower case; when none has, with the one whose title has the same letters and digits and whose year does not differ. A key SHALL NOT be compared, since one key can stand for another work. Where several fit, none SHALL be chosen. The command SHALL print the table and one line `not matched` for each full text and entry without a match, and SHALL list each entry of the BibTeX file without a full text. Braces of the BibTeX file SHALL be matched character by character.

#### Scenario: A title with braces inside braces

- **WHEN** an entry has the title `{The {M}ost {Crossings of a {Ferry}} in a Day}`
- **THEN** its fields end where its braces end, and the entry after it keeps its own

##### Example: how a full text finds its entries

| The PDF and the library | The library and the BibTeX file | Result |
| ----------------------- | ------------------------------- | ------ |
| the SHA-256 is in the sources of `doe1983most` | `10.1000/abc.1` and `https://doi.org/10.1000/ABC.1` | matched with `doe-1983` |
| the SHA-256 is in the sources of `harbour2025` | no DOI; the same title and the year 2025 | matched with `harbour` |
| no entry holds the SHA-256 | none | `not matched`; the file stays in the table without a work |
| none: there is no PDF | `lost2001` is only in the BibTeX file | in the table, without a full text |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: A reader answers for every position, with one of nine verdicts

The answer of a reader SHALL be a JSON object with `flow`, the SHA-256 of the `FLOW.md` that was read, and `positions`, one object for each position of the section with `id`, `verdict` and, as the verdict needs them, `note`, `content` (the content of the position with the citation, its lines separated by line ends), `citations` and `missing` (works the text names and nobody could read in full). A citation SHALL give `work` (the citekey or the BibTeX key), `quote` (the words of the work, verbatim), `page` (the page of the file, counted from 1) and, when they are known, `printed` (the number printed on that page) and `locator` (the place as the content prints it). `content` SHALL go with the verdicts `needs a place` and `needs a citation` and with no other. The verdict SHALL be one of nine: four for a position that needs no source, and five others.

#### Scenario: A position without an answer

- **WHEN** the answer for Section 2 holds no object for `K3.2`
- **THEN** the answer is refused with `K3.2: no answer`

##### Example: the nine verdicts

| Verdict | When |
| ------- | ---- |
| `exempt: structure` | the position asks, connects or tells the reader where something is, and states nothing a source could support |
| `exempt: own result` | the position states what this article proves, computes or finds |
| `exempt: own definition` | the position fixes a term or a symbol of this article |
| `exempt: common knowledge` | every reader of the field knows it, and the author agrees that it is left without a source |
| `complete` | the works cited support the position as it is worded, with their places |
| `needs a place` | the work is cited and supports the position, and its page or number is missing |
| `needs a citation` | a work at hand supports the position and is not cited |
| `weaker source` | the work says less than the position does |
| `no source` | no work at hand supports the position |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: Only a finished answer is taken

`propositions flow cite-quotes` SHALL take one answer for each section with positions, or for each section named by `--section`, under its final name `<section>.json`. A reader writes to `<section>.json.partial` and renames the file when it is finished: that a file is there, or can be parsed, does not show that it is finished. While an answer is missing, or a file `.partial` for it is there, the command SHALL refuse and SHALL name each section it waits for. It SHALL refuse an answer that is not in its form or whose `flow` is not the SHA-256 of `FLOW.md` as it is now. The results SHALL hold the SHA-256 of each answer; when results are there already, the command SHALL name each answer that differs from the one taken before and each verdict that changed, and SHALL then replace them.

#### Scenario: A reader who goes on writing

- **WHEN** `section-2.json` is there and the reader has begun `section-2.json.partial` again
- **THEN** nothing is taken, and the command says that the reader of `section-2` has not finished

##### Example: answers that are taken and refused

| In the directory of the answers | Result |
| ------------------------------- | ------ |
| `appendix-b.json.partial` | refused: the reader has not finished |
| nothing for `appendix-b` | refused: no answer |
| `appendix-b.json`, whose `flow` is another SHA-256 | refused: the answer is about another text |
| `appendix-b.json`, with the verdict `fine` | refused: not one of the nine verdicts |
| `appendix-b.json` and `section-2.json`, both in their form | taken |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: Each quotation is looked for on the page given for it

The text of a page SHALL be what `pdftotext` of Poppler gives for it, read twice, with the layout kept and in reading order, since a page of two columns is read right in only one of the two. Quotation and page SHALL be compared by their letters and digits in lower case, with compatibility forms resolved, so that line ends, hyphens and ligatures do not count; a minus sign that stands before a number and a point inside one SHALL count. A quotation MAY begin on the page and run on to the next. The result SHALL be `on the page`, `on page <number>` for the page before or after it, `not found`, or the reason why it could not be looked for: a quotation of fewer than 10 letters and digits, a page the file does not have or that holds no text, or a work without a full text. A file whose SHA-256 is not that of the table SHALL be refused. The command SHALL say nothing about whether the quotation supports the position.

#### Scenario: A quotation over the end of a line

- **WHEN** the page holds `cross-` at the end of a line and `ings` at the beginning of the next, and the quotation holds `crossings`
- **THEN** the quotation is found

##### Example: where a quotation is

| The quotation | Page given | Result |
| ------------- | ---------- | ------ |
| `a ferry can run in one day is two`, which stands on page 2 | 2 | `on the page` |
| the same | 3 | `on page 2` |
| `goes on over the page to a second ferry`, which begins on page 3 and ends on page 4 | 3 | `on the page` |
| `a ferry can run in one day is three` | 2 | `not found` |
| `falls by 0.45 euros`, where the page has a minus sign before the number | 2 | `not found` |
| `is two` | 2 | `the quotation is too short to look for` |
| `a ferry can run in one day is two`, in a file of 4 pages | 9 | `the file has 4 pages` |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: The place printed in the text is checked beside the quotation

That a quotation is on a page of the file does not show that the page number printed in the text is right. For a citation with a `locator` the command SHALL check that the content holds it, that each page it names is the printed page of a quotation of that work, and that each equation, table, figure, theorem or the like it names is on the page of the quotation. For each work it SHALL check that the printed page less the page of the file is one number for all its quotations, and otherwise list the numbers with their positions.

#### Scenario: A table that stands on another page

- **WHEN** the content names `Table 4`, and the page of the quotation speaks of the tables and does not hold `Table 4`
- **THEN** the citation is reported, although its quotation is on the page

##### Example: the place printed in the text

| The place in the content | The quotation | Reported |
| ------------------------ | ------------- | -------- |
| `Table 3, p. 238` | on the page with `Table 3`, printed page 238 | nothing |
| `Table 4, p. 238` | the same | `Table 4 is not on the page` |
| `pp. 238-239` | the same, and none from page 239 | `no quotation is given from page 239` |
| `p. 238` | the same, and a second quotation of the work whose printed page is 233 more than the page of the file, where the first is 234 more | `the printed page less the page of the file is not one number` |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: A citation is added to the flow and nothing is taken out

`propositions flow cite-apply <directory> --results <file> --decisions <file> [--entry <heading>] [--write]` SHALL change only the positions the author decided on. The file of decisions SHALL hold `apply`, a list of position ids, and `leave`, a list of objects with `id` and `why`; each position whose results hold a changed content SHALL be in exactly one of them. A content SHALL be applied only when it has a quotation, each of its quotations is `on the page` without a problem of its place, and the change only adds: every character of the old content stands in the new one in its order, and what is added is inside parentheses and beside no letter or digit of the old content that it would make another word or number of. An added pair of parentheses SHALL hold nothing of the old content.

The source line SHALL get, before a mark of analogy and before the tags, one part `cited work: <key>, <place>` for each work whose first author and year the new content names, and one part `cited work: <work>, not read in full` for each work in `missing`; a work the reader proposed and the content does not name SHALL NOT be recorded. It SHALL get the tag `v<version>: citation added (<heading>)`, joined to the tag of that version when there is one.

Without `--write` the command SHALL write nothing. With it, it SHALL need the heading of an entry of `DECISIONS.md` for the version of the flow, SHALL refuse when the results are about another `FLOW.md` or `SOURCES.md`, and SHALL say that the flow does not stand as approved and what the entry still needs.

#### Scenario: One content is refused

- **WHEN** one of two contents to apply rewords the position
- **THEN** neither is applied, and the position that does more than add is named

##### Example: what only adds to a citation

| Old | New | Taken |
| --- | --- | ----- |
| `(1983, Eq. 21)` | `(1983, Eq. 21, p. 236)` | yes |
| `as shown.` | `as shown (Doe, 1983).` | yes |
| `as shown (1983).` | `as was shown (1983).` | no: a word outside the parentheses |
| `(p. 23)` | `(p. 236)` | no: another number |
| `it is not shown.` | `it is (not) shown.` | no: the added parentheses hold a word of the old text |
| `(1983, p. 236)` | `(1983)` | no: something is taken out |

##### Example: the lines after a citation is added

| Line before | Line after |
| ----------- | ---------- |
| `- K3.2 \| claim \| The second ferry was withdrawn in March (Harbour Office, 2025).` | `- K3.2 \| claim \| The second ferry was withdrawn in March (Harbour Office, 2025, p. 12).` |
| `- K3.3 \| ledger: 0198f3a2; v2: added (2026-11-30, version 2)` | `- K3.3 \| ledger: 0198f3a2; cited work: doe-1983, Eq. 21, p. 236; cited work: Lost (2001), not read in full; v2: added (2026-11-30, version 2); v3: citation added (2026-12-05, version 3)` |

##### Example: decisions that are refused

| The decisions, where `K3.2` and `K3.3` have a changed content | Refused because |
| ------------------------------------------------------------- | --------------- |
| `{"apply": ["K3.2"]}` | `K3.3` is not decided |
| `{"apply": ["K3.3"], "leave": [{"id": "K3.2"}]}` | `K3.2` is left without a reason |
| `K3.3` is applied, and its quotation is `not found` | its quotation is not on its page |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->

---
### Requirement: The report shows the author first what needs a decision

`propositions flow cite-report --results <file>` SHALL print, in Markdown, the number of positions of each verdict, the positions that say more than their source, what was not checked against a full text, a table of the positions, a table of the citations with the place in the text and the result of the search, and the works. It SHALL say that the verdicts are the readers' and that a command looked for the quotations.

#### Scenario: A position says more than its source

- **WHEN** a reader gave `B1.1` the verdict `weaker source` with a note
- **THEN** the first table of the report holds `B1.1` with that note

##### Example: the parts of the report

| Part | What it holds |
| ---- | ------------- |
| `## Positions that say more than their source` | each position with the verdict `weaker source`, with the reader's note |
| `## Not checked against a full text` | each work in `missing`, each citation of a work without a full text, and each position with `no source` |
| `## Each position` | the verdict, the works, and the content with the citation |
| `## Each citation` | the page of the file, the printed page, the place in the text, and the result of the search |
| `## Works` | the works a citation names |

<!-- @trace
source: idd-145-flow-citations
updated: 2026-12-25
code:
  - Sources/PropositionsKit/BibFile.swift
  - Sources/PropositionsKit/FlowCite.swift
  - Sources/PropositionsKit/FlowCiteRun.swift
tests:
  - tests/PropositionsKitTests/FlowCiteTests.swift
-->
