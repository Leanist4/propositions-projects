# multifile-manuscript-support Specification

## Purpose

TBD - created by archiving change 'add-manuscript-onboarding'. Update Purpose after archive.

## Requirements

### Requirement: File-qualified location syntax

The ledger schema (v1.6+) SHALL accept `location` values of the form `<relpath>.tex:L<a>` or `<relpath>.tex:L<a>-L<b>`, where `<relpath>` is resolved relative to the directory containing the main file recorded in `_meta.json` `source.file`. A `location` without a file prefix SHALL keep its existing meaning: it refers to the main file itself.

#### Scenario: prefixed location resolves to an input file

- **WHEN** a prop carries `location: parts/part2-theory.tex:L123` and the main file is `05xx-2026/main_new.tex`
- **THEN** R13 anchors the prop's text at line 123 of `05xx-2026/parts/part2-theory.tex`

##### Example: backward-compatible unprefixed location

- **GIVEN** a v1.5 ledger whose props all use `location: L1317` style with `source.file: main.tex`
- **WHEN** the v1.6 validator runs on it
- **THEN** every rule (R1-R13) produces the same pass/fail results as the pre-upgrade validator

#### Scenario: prefix on an old-schema ledger fails loudly

- **WHEN** a ledger with `schema_version` lower than 1.6 contains a file-prefixed location
- **THEN** R13 reports a failure naming the prop and instructing a schema-version upgrade, rather than silently accepting or ignoring the prefix


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - docs/SCHEMA.md
  - plugins/propositions/scripts/validate-propositions.py
tests:
  - tests/test_multifile_support.py
-->

---
### Requirement: Input-tree resolution from the main file

The validator and the location-refresh script SHALL resolve the manuscript's file set by recursively parsing `\input{...}` and `\include{...}` from the main file (appending the `.tex` extension when omitted), up to a nesting depth of 3, ignoring occurrences on commented lines.

An occurrence inside a verbatim-like environment (`verbatim`, `Verbatim`, `BVerbatim`, `lstlisting`, `minted`, `comment`, `filecontents`, each with or without a star) SHALL be ignored too. A `%` starts a comment only outside such an environment, a marker inside a comment starts no environment, an environment ends only at its own `\end`, also at one that a backslash stands before (`\\end{verbatim}`), and the text before and after an environment on the same line SHALL be read. What `\verb`, `\Verb`, `\lstinline` and `\mintinline` (after its language) quote between their delimiters, or, except for `\verb`, in braces, and the braced argument of `\url`, `\path`, `\nolinkurl` and `\href`, is text where it closes on its line, and so is the command or the character after `\string`: a command, a marker or a `%` there counts for nothing. In the Swift commands so are the two after `\let`, the name and, after an optional `=`, the meaning, because `\let` gives a meaning and carries nothing out; the names of all these commands and environments are those of the one list that the capability `location-refresh` states. The word after a line break (`\\input{a}`) is no command. An import macro that is not followed (`\subfile`, `\import`, `\subimport`, the last two with or without a star) is named in a warning, and the other includes on its line are followed. The check of which sections a proposition covers SHALL read the lines by the same rules.

The Swift commands SHALL give the same tree for every case of `tests/fixtures/input-tree-cases.json`, which the tests of both read.

The known limits are these: an `\input` inside a macro definition or a conditional is followed; a marker inside a macro definition starts an environment, which hides the rest of the file when its `\end` never comes; and the text after `\end{comment}` on the same line is read, although the package `comment` wants that command on a line of its own. The Swift commands share all of them. The two readers differ in three cases: `\let\read=\input{a}` includes `a.tex` here, and there nothing, as in LaTeX; `\input{}` with no name is passed over here and stops the command there; and a form feed or another character at which only Python ends a line ends one here only.

#### Scenario: one-level input tree

- **WHEN** the main file contains `\input{parts/part1-intro}` through `\input{parts/part4-discussion}`
- **THEN** the resolved file set contains the main file plus the four part files, and R1 matches prop text against the union of these files

##### Example: environment markers and the inputs after them

- **GIVEN** a main file, and beside it the files `a.tex` and `b.tex` and no file `gone.tex`

| Lines of the main file | The tree |
|---|---|
| `%\begin{comment}`, `\input{a}`, `%\end{comment}` | the main file, `a.tex` |
| `\begin{verbatim}x\end{verbatim}`, `\input{a}` | the main file, `a.tex` |
| `\begin{comment}ignored\end{comment}\input{a}` | the main file, `a.tex` |
| `\input{a}\begin{comment}`, `\input{gone}`, `\end{comment}` | the main file, `a.tex` |
| `\begin{verbatim}`, `50% \end{verbatim}`, `\input{a}` | the main file, `a.tex` |
| `\begin{verbatim}`, `\end{comment}`, `\input{gone}`, `\end{verbatim}`, `\input{a}` | the main file, `a.tex` |
| `\begin{verbatim}`, `C:\\end{verbatim}`, `\input{a}` | the main file, `a.tex` |
| `\begin{verbatim*}`, `\end{verbatim}`, `\input{gone}`, `\end{verbatim*}`, `\input{a}` | the main file, `a.tex` |
| `\begin{comment}`, `\input{gone}`, `\end{comment}` | the main file |
| a line with `\verb` quoting `\begin{comment}`, then a whole `lstlisting`, then `\input{a}` | the main file, `a.tex` |
| `\url{x%y}\begin{comment}`, `\input{gone}`, `\end{comment}`, `\input{a}` | the main file, `a.tex` |
| `\url{http://x/%20} \input{a}`, `\href{http://x/%20}{text}\input{b}` | the main file, `a.tex`, `b.tex` |
| `\\begin{verbatim}`, `\input{a}` | the main file, `a.tex` |
| `text\\input{gone}`, `more\\\input{a}` | the main file, `a.tex` |
| `\subfile{x}\input{a}` | the main file, `a.tex` |
| `\mintinline` or `\Verb` quoting `\begin{comment}`, between bars or in braces, then `\input{a}` | the main file, `a.tex` |
| `\string\begin{comment}`, `\input{a}` | the main file, `a.tex` |

##### Example: an input that `\let` names

- **GIVEN** a main file whose one line is `\let\read=\input{gone} \input{a}`, `\let\read\input {gone} \input{a}` or `\let\input\relax \input{a}`, and no file `gone.tex`
- **WHEN** a Swift command reads the input tree
- **THEN** the tree is the main file and `a.tex`

##### Example: an import macro that is not followed is named

- **GIVEN** a main file whose line 2 is `\subfile{x}`, `\import{d}{x}`, `\import*{d}{x}`, `\subimport{d}{x}` or `\subimport*{d}{x}`
- **WHEN** the Python tools read the input tree
- **THEN** a warning on standard error names `main.tex:2`

#### Scenario: missing input target

- **WHEN** the main file references `\input{parts/part5-missing}` and no such file exists
- **THEN** validation aborts with an error naming the missing path and the referencing file and line

#### Scenario: circular input

- **WHEN** file A inputs file B and file B inputs file A
- **THEN** resolution aborts with a cycle report instead of looping or silently truncating

<!-- @trace
source: idd-94-fix1
updated: 2026-12-24
code:
  - CHANGELOG.md
  - Sources/PropositionsKit/ReadingOrder.swift
  - plugins/propositions/scripts/_lib/latex_env_parser.py
  - plugins/propositions/scripts/validate-propositions.py
  - tests/PropositionsKitTests/ReadingOrderTests.swift
  - tests/fixtures/input-tree-cases.json
tests:
  - tests/test_multifile_support.py
  - tests/test_r15_multifile_coverage.py
-->

---
### Requirement: Meta records the resolved parts as a non-authoritative snapshot

`_meta.json` SHALL support an optional `source.parts` string array: a snapshot of the part files of the input tree. No tool writes it; the author records and updates it by hand. The validator SHALL NOT write `_meta.json`; running it with `--meta` SHALL leave the file unchanged byte for byte (issue 146). Consumers SHALL treat the live input-tree resolution, not `source.parts`, as authoritative.

The validator SHALL compare the snapshot with the resolved tree whenever `--meta` names a readable `_meta.json` whose `source` is an object and whose `source.parts` is present and not `null`. The snapshot differs when it is not the list of part files the tree resolves, in document order, in the form the validator writes in a `location` prefix (for a tree without part files, the empty list). A difference SHALL be one warning, printed as a line that begins `[WARN] source.parts` and names every part file resolved now (or says there are none), and counted with the other warnings, so that `--strict` fails. A missing or `null` `source.parts` is no snapshot and SHALL produce no warning. A `_meta.json` that is not valid JSON SHALL stop the run as a parse error (exit 2), as the ledger loader reads it first; a `source` that is not an object SHALL produce no warning. In both cases the file SHALL be unchanged.

#### Scenario: Measuring leaves the meta file as it was

- **WHEN** the validator runs with `--meta` on a multi-file manuscript whose `source.parts` is stale
- **THEN** `_meta.json` has the same bytes after the run as before

##### Example: a stale snapshot is reported and not rewritten

- **GIVEN** a manuscript whose tree resolves `parts/part1.tex` and `parts/part2-theory.tex`, and a `_meta.json` whose `source.parts` is `["parts/part1.tex"]`
- **WHEN** the validator runs with `--jsonl`, `--meta` and `--tex`
- **THEN** `_meta.json` is unchanged byte for byte, the output has a line beginning `[WARN] source.parts` that names both files, and the run exits 0

##### Example: strict fails on a stale snapshot

- **GIVEN** the manuscript and the stale `_meta.json` of the previous example
- **WHEN** the validator runs with `--strict`
- **THEN** it exits 1 and `_meta.json` is unchanged

##### Example: a current snapshot gives no warning

- **GIVEN** a `_meta.json` whose `source.parts` is `["parts/part1.tex", "parts/part2-theory.tex"]` for the same manuscript
- **WHEN** the validator runs with `--meta`
- **THEN** no output line begins `[WARN] source.parts`

##### Example: a multi-file ledger without the key stays quiet

- **GIVEN** the same manuscript and a `_meta.json` whose `source` has no `parts`, as `propositions:prop-onboard` scaffolds it
- **WHEN** the validator runs with `--strict` and nothing else warns
- **THEN** it exits 0, no output line begins `[WARN] source.parts`, and `_meta.json` is unchanged

##### Example: a single-file ledger without the key stays quiet

- **GIVEN** a single-file manuscript and a `_meta.json` whose `source` has no `parts`
- **WHEN** the validator runs with `--meta`
- **THEN** it exits 0, no output line begins `[WARN] source.parts`, and `_meta.json` is unchanged

##### Example: a single-file ledger with leftover parts is warned

- **GIVEN** a single-file manuscript and a `_meta.json` whose `source.parts` is `["parts/old.tex"]`
- **WHEN** the validator runs with `--meta`
- **THEN** a line beginning `[WARN] source.parts` says the tree has no part files, and `_meta.json` still lists `parts/old.tex`


<!-- @trace
source: idd-146-validator-meta-read-only
updated: 2026-11-25
code:
  - plugins/propositions/.claude-plugin/plugin.json
  - .claude-plugin/marketplace.json
  - docs/SCHEMA.md
  - plugins/propositions/scripts/validate-propositions.py
tests:
  - tests/test_multifile_support.py
-->
<!-- @trace
source: idd-146-fix1
updated: 2026-11-27
code:
  - plugins/propositions/README.md
  - docs/SCHEMA.md
  - plugins/propositions/scripts/validate-propositions.py
tests:
  - tests/test_multifile_support.py
-->

---
### Requirement: Location prefix outside the input tree fails

R13 SHALL fail a prop whose location file prefix names a file that is not in the resolved input tree.

#### Scenario: prefix to an unrelated file

- **WHEN** a prop's location is `notes/scratch.tex:L10` and `notes/scratch.tex` is not reachable from the main file's input tree
- **THEN** R13 reports the prop with reason "file not in input tree"
