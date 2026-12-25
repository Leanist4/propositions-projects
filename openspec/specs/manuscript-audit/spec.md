# manuscript-audit Specification

## Purpose

TBD - created by archiving change 'idd-69-audits'. Update Purpose after archive.

## Requirements

### Requirement: The audits read the whole manuscript

The command-line tool SHALL have two subcommands, `propositions audit symbols` and `propositions audit citations`, each taking `--manuscript-root <directory>`, `--tex <main file>` (by default `main.tex` in that directory) and `--report-format md|json` (by default `md`). They write no file. They are the successors of `audit-symbols.py` and `audit-citations.py`, which were retired on 2026-11-21 and now only say so, name the command to run instead and exit with 2, at their place in the plugin and as the root `scripts/` entry points. `run-audit.sh` runs the two commands for R1 and R2: the binary named by `PROPOSITIONS_CLI`, else the plugin's launcher with the data directory named by `PROPOSITIONS_PLUGIN_DATA`, else `propositions` on `PATH`; with none of them it stops with exit 2 and says how to get the tool. When the launcher runs nothing (exit 3, the pinned binary is not there), `run-audit.sh` stops with exit 2 and names each pass that did not run with the launcher's reason. The skill `manuscript-audit` runs it through the launcher only, with an inherited `PROPOSITIONS_CLI` dropped, and reports such a run as not run.

Both SHALL read every file of the main file's input tree, by the rules of the capability `citation-order`, and no other `.tex` file. A file is read as UTF-8; a byte-order mark is kept as the character it is. Each file is read as one stream, as TeX reads it, so that a command and its arguments may run over several lines; every finding keeps the file and line where it stands. A comment (`%` up to the end of the line, where the `%` is not escaped) is not read, and the line end it swallows does not end a word: `\cite{Doble%` followed by `Hsu2020}` cites `DobleHsu2020`. The text of `\verb` (any delimiter that is not a letter or white space, a `{` included, up to the next one on the line), of `\lstinline`, `\Verb` and `\mintinline` (after the star of `\Verb`, the options and the language of `\mintinline`, with a delimiter or braces), of the environments `verbatim`, `Verbatim`, `BVerbatim`, `lstlisting`, `minted` (after their options and the language of `minted`), `comment` and `filecontents`, starred or not, and of the braced argument of `\url`, `\path`, `\nolinkurl` and `\href` (after its options; white space and a line end may stand before the brace) is not read as source: a command written there is an example, and a `%` there is not a comment. Such a text stands in the source as one character that is neither white space nor part of a command, a key or a path, so that what is around it is not joined. After `\string`, a command, a brace or a `$` is typeset and stands in the source as that one character; any other character stays, so that `run\string_all.py` still shows its path. The two tokens after `\let` stay in the source, and neither is carried out: `\let\link=\url` hides no text after it. White space and a comment may stand between `\begin` and its brace. A `comment` environment ends at the first `\end{comment}` that begins its line and, when none does, at the first there is; the others end at their own `\end`, wherever it stands. The options of `lstlisting`, `minted`, `Verbatim` and `BVerbatim` are read as source for the citations they hold, such as one in a caption, and for nothing else.

A report names each file by the manuscript directory as it was given, followed by the path from it; a file outside that directory is named by its full path. Both formats SHALL list the files that were read: the JSON report under the key `files`, after `total`; the Markdown report in a line `Files read: ` after its title. Otherwise the reports keep the layout of the Python tools: in JSON the keys `rule`, `tool`, `version`, `severity_counts` (with `definite`, `likely`, `suspicious` and `FYI`), `total` and `findings`, each finding with `rule`, `severity`, `file`, `line`, `match`, `context` and `proposed_fix`; in Markdown one section `## Definite (<n>)`, `## Likely (<n>)`, `## Suspicious (<n>)` or `## Fyi (<n>)` for each severity that has findings, which is what `run-audit.sh` reads. In the Markdown report a line of the manuscript's context that starts with `#` is written after a space, and the fence around the context is longer than any run of backticks in it, so that no line of the manuscript reads as a heading of the report or closes the fence.

An audit exits with 0 when it finds nothing, with 1 when it finds at least one thing of any severity, and with 2, with one line on standard error that starts with `error: ` (after the warnings the audit had printed before it), when the main file or a file of the tree cannot be read, the tree cannot be resolved, a declared bibliography file cannot be read, or an argument is wrong.

#### Scenario: A manuscript of several files is audited

- **WHEN** an audit runs on a manuscript whose main file reads other files
- **THEN** it reads each of them, reports a finding with the file and line where it is, and lists the files it read

##### Example: every file of the input tree is read

- **GIVEN** a main file that reads `sections/a` and `sections/b`; `sections/a` names `analysis/a.py` in `\texttt` on its line 2; `sections/b` names `analysis/commented.py` in a comment; and a file `sections/unused` that no file reads, which names `analysis/unused.py`
- **WHEN** `propositions audit symbols --manuscript-root manuscript --report-format json` runs
- **THEN** it exits with 1, its `files` are `manuscript/main.tex`, `manuscript/sections/a.tex` and `manuscript/sections/b.tex`, and its one finding is at `manuscript/sections/a.tex`, line 2

##### Example: a command after \string or \let, and in \Verb

- **GIVEN** the texts `\string\cite{K}`, `\let\old\url` with `{\cite{K}}` on the next line, `\Verb|\cite{K}|` and `\mintinline{latex}{\cite{K}}`
- **WHEN** an audit reads each
- **THEN** only the second holds a citation of `K`


<!-- @trace
source: idd-220-cite-check
updated: 2026-12-25
code:
  - Sources/PropositionsKit/AuditSource.swift
  - Sources/PropositionsKit/AuditCitations.swift
tests:
  - tests/PropositionsKitTests/AuditTests.swift
-->

<!-- @trace
source: retire-python-ports-fix1
updated: 2026-11-21
code:
  - plugins/propositions/scripts/run-audit.sh
  - plugins/propositions/skills/prop-construct-batch/SKILL.md
  - plugins/propositions/rules/manuscript-consistency-audit.md
  - plugins/propositions/skills/prop-manuscript-audit/SKILL.md
  - plugins/propositions/README.md
-->

---
### Requirement: The symbols audit finds a working file wherever the manuscript shows a path

`propositions audit symbols` (rule R1) SHALL report each path that ends in `.py`, `.md`, `.tex`, `.sh`, `.rs`, `.swift`, `.R` or `.jl` and that the manuscript shows to its reader: in the text of `\url`, `\path`, `\nolinkurl`, the address of `\href`, `\verb`, `\Verb`, `\lstinline`, `\mintinline`, the body of `verbatim`, `Verbatim`, `BVerbatim`, `lstlisting` and `minted`, and running text, `\texttt` and other formatted text included. Running text is read as it is printed: a command's name is not printed; `\_`, `\%`, `\&`, `\#`, `\$`, `\{` and `\}` are their character; `\ `, `\\` and `~` are a space; a brace that only groups prints nothing, so that `\texttt{analysis/{run}.py}` shows `analysis/run.py`. The body of `comment` and `filecontents` is not printed and is not read. The arguments of the commands that name a file, a package or a label for LaTeX (`\input`, `\include`, `\includegraphics`, `\bibliography`, `\addbibresource`, `\label`, `\ref` and its kin, `\usepackage`, `\documentclass` and the others the implementation lists, each with the number of arguments it takes, a `*` after white space allowed), also where they stand inside formatted text, and the keys of every citation command, are not shown text and are not read; the arguments after those, such as the text of `\hyperref[label]{text}`, and the notes of a citation, are. A path's body has no white space but one parenthesised group after a space (`note (Hsu 2024-02).tex`, which may run over two lines), and no colon, so the path of an address is read from its `//`. A `%` may stand in a path, as in a percent-encoded address. The extension ends the path: `report.py.pdf`, `tools.py/README` and `run.py~` are not reported as paths that end in `.py`. Findings are listed in the order they stand in each file.

A file name that ends in `.bib`, and the names the manuscript declares as its bibliography, are not reported. The severity is as the Python tool had it: `definite` for a path under a directory `analysis/` that ends in `.py`, under a directory `manuscript/docs/` that ends in `.md` or `.tex` (`notanalysis/` is not `analysis/`), and a working note `note (…).tex`; `likely` for another `.tex` or `.sh`; `suspicious` otherwise.

#### Scenario: A working file named in the manuscript is reported

- **WHEN** the manuscript names a script or a working note to its reader
- **THEN** the audit reports it, with its severity

##### Example: a working file named in the manuscript is reported

- **GIVEN** a main file that names, in `\texttt`, `analysis/verify\_eta\_fs.py` on line 3, `manuscript/docs/gc\_iverson\_eta\_fs.md`, the note `note (Hsu 2024-02).tex` twice and `manuscript/docs/note-2024-02-audit.md`, and that has a label `main\_thm\_ess` in `\texttt` inside a citation
- **WHEN** the symbols audit runs
- **THEN** it exits with 1 and reports those five paths, in that order, each `definite` and of rule `R1`; the first in `manuscript/main.tex`, line 3; and nothing for the label

##### Example: a path is found wherever the manuscript shows it

- **GIVEN** a main file with `analysis/run.py` in `\url` and `scripts/build.sh` in `\path` on line 1; on line 2 an address in `\href` that ends in `analysis/fit.R`, `notes/draft.md` in `\verb` and `src/a.swift` in `\lstinline`; on line 3 `analysis/model.jl` in running text and `tools/x.rs` in `\texttt` after `50\%`; `analysis/clean.py` inside a `verbatim` environment on line 5; and `analysis/hidden.py` inside a `comment` environment
- **WHEN** the symbols audit runs
- **THEN** it reports, in this order, `analysis/run.py`, `scripts/build.sh`, `//example.org/analysis/fit.R`, `notes/draft.md`, `src/a.swift`, `analysis/model.jl`, `tools/x.rs` and `analysis/clean.py`, on lines 1, 1, 2, 2, 2, 3, 3 and 5, and nothing for `analysis/hidden.py`


<!-- @trace
source: idd-69-fix2
updated: 2026-11-21
code:
  - tests/PropositionsKitTests/AuditTests.swift
  - Sources/PropositionsKit/AuditCitations.swift
  - Sources/PropositionsKit/AuditSymbols.swift
  - Sources/PropositionsKit/AuditRun.swift
  - Sources/PropositionsKit/AuditSource.swift
  - Sources/PropositionsKit/ReadingOrder.swift
-->

---
### Requirement: The citations audit reads the declared bibliography and every citation

`propositions audit citations` (rules R2 and R2-bis) SHALL read as the bibliography the entries the manuscript writes itself and the files it declares. An entry the manuscript writes itself is a `\bibitem`, in any file of the input tree, with an optional label in `[…]` and its key in `{…}`; white space may stand between them. One whose key holds `#` is part of a definition and is no entry, and neither is the name that a definition gives (`\renewcommand\bibitem{…}`). The files are those the manuscript declares with `\bibliography` (names separated by commas; `.bib` added when it is not there), `\addbibresource`, `\bibresource`, `\addglobalbib` and `\addsectionbib`, each found from the directory of the main file. A resource with the option `location=remote` (spaces and braces around `remote` allowed) is not read, and a line on standard error says so. Only when the manuscript declares no bibliography at all, local or remote, and holds no `\bibitem`, does the audit read `refs.bib` in the manuscript directory, if there is one. A file declared twice, or through a link to a file already read, is read once. Every entry `@<type>{<key>,` or `@<type>(<key>,` counts, whatever its type, except `@string`, `@comment` and `@preamble`; each is read as a whole, braces nesting and a quoted value read as one, so that an entry written inside the body of `@comment` or inside a field is not one. A key is followed by a comma or by the end of its record; an unused entry is reported at the line of its `@`. Lines of a bibliography file end at a line feed, a carriage return, or the two together.

A citation command is a command whose name has `cite` in it, in any case (`\cite`, `\citet`, `\parencite`, `\Textcite`, `\nocite` …), except `\citestyle`, `\citeindextrue`, `\citeindexfalse`, `\citeindextype`, `\citesetup`, `\citenamefont`, `\citereset`, `\citetrackertrue`, `\citetrackerfalse`, `\citetext` and the hooks `\AtEveryCite`, `\AtEveryCitekey`, `\AtNextCite` and `\AtNextCitekey`, in whose argument citations are read on their own, and the commands that define or configure one, whose names begin with `declare`, `def`, `new`, `renew`, `provide` or `set` in any case (`\defcitealias`, `\DeclareCiteCommand`, `\newcites`); `\newcite` cites. The commands `\textcquote` and `\blockcquote` of csquotes, their forms that begin with `foreign`, `hyphen` or `hybrid` and take a language in braces first, and the environments `displaycquote`, `foreigndisplaycquote` and `hyphendisplaycquote` are citation commands too. The name that a definition gives (`\renewcommand\citeleft{(}`) is no citation, and nothing in the label of a `\bibitem` is one (`\bibitem[\citeauthoryear{…}{…}{…}]{…}`). A key that holds `#` is the parameter of a definition and is not a key. A `*` may follow its name after white space. It may have a note in `<…>` and then up to two optional arguments in `[…]` before its keys in `{…}`, keys separated by commas; a `]` inside braces does not end an optional argument. A command whose name holds `volcite` takes an optional argument, a volume in braces, another optional argument and then its keys. A command whose name ends in `s` (`\cites`, `\parencites` …) may have up to two notes in `(…)` and then several groups of optional arguments and keys. A citation may run over several lines. `\nocite{*}` cites every entry; a `*` in another citation command is a key.

The audit SHALL report: as `R2`, `likely`, each citation that has `\texttt{<label>}` in an optional argument, or right after it with nothing else in parentheses, where the label is a word with at least one underscore, braces that only group are not part of it, and white space may stand between `\texttt` and its brace; as `R2-bis`, `definite`, each cited key with no entry, at its first citation in the manuscript's reading order (a citation on the line of an `\input` comes before the included file, wherever it stands on the line); as `R2-bis`, `FYI`, each entry no citation cites, at its line of the bibliography file or of the file that holds the `\bibitem`, once for each time the entry is written.

#### Scenario: Citations and entries are compared

- **WHEN** the citations audit runs on a manuscript and its declared bibliography
- **THEN** it reports the keys without an entry and the entries nobody cites

##### Example: a label of another document in a citation is reported

- **GIVEN** a main file with `\citet[Theorem~\texttt{main\_thm\_ess}]{DobleHsu2020}` on line 1, `\citet{DobleHsu2020} (\texttt{main\_thm\_ess})` on line 2, and on line 3 `\citep[see][\texttt{exact\_var\_2}]{DobleHsu2020}` and `\citet[Theorem~3.1]{DobleHsu2020}`, with an entry for `DobleHsu2020`
- **WHEN** the citations audit runs
- **THEN** it reports three findings, each of rule `R2` and `likely`, on lines 1, 2 and 3

##### Example: the declared bibliography is read

- **GIVEN** a main file that cites `A`, `B` and `C`, declares `\bibliography{lit/main, extra}` and a remote resource; `lit/main.bib` with `A`, `extra.bib` with `B`, and `refs.bib` with `C`
- **WHEN** the citations audit runs
- **THEN** its `files` are the main file, `lit/main.bib` and `extra.bib`; its one finding is the key `C`; and standard error says that the remote bibliography is not read

##### Example: entries the manuscript writes itself

- **GIVEN** a main file that cites `A`, `B` and `Missing`, reads `sections/back`, and has `\bibitem{InAComment}` in a comment and `\bibitem{Quoted}` in `\verb`; `sections/back.tex` with `\bibitem{#1}` in a definition, `\bibitem[A 1]` with `{A}` on the next line, and `\bibitem{Unused}` on line 5; no declared bibliography; and `refs.bib` with `B`
- **WHEN** the citations audit runs
- **THEN** its `files` are the main file and `sections/back.tex`; it reports `B` and `Missing` as cited without an entry, and `Unused` as never cited, in `sections/back.tex` on line 5

##### Example: every entry type counts but the three directives

- **GIVEN** a bibliography with entries of the types `report`, `thesis`, `dataset`, `Software`, `software-release`, `MISC` written with parentheses, and `online` without fields; a `@string`, two `@comment` and a `@preamble` written as entries would be, one `@comment` holding an entry-shaped example; and a manuscript that cites the seven entries
- **WHEN** the citations audit runs
- **THEN** it reports nothing and exits with 0

##### Example: every key of a citation is read

- **GIVEN** a manuscript with `\cite[see][p.~3]{A}`, `\cites[a][b]{B}[c][]{C}`, `\parencites(pre)(post)[x]{D}{E}`, a `\textcite` whose keys `F` and `G` are on two lines, `\citestyle{authoryear}` and `\nocite{H}`, and a bibliography with `A` to `H`
- **WHEN** the citations audit runs
- **THEN** it reports nothing and exits with 0

##### Example: citations in rare forms

- **GIVEN** a manuscript with `\cite<see>[p.~4]{A}`, `\citeA<compare>{B}`, `\newcite{C}`, `\textcquote[4]{D}{text}`, a `lstlisting` whose caption holds `\cite{E}` and whose body holds `\cite{InListing}`, `\begin{comment} old \end{comment}` on one line, and after it `\cite{F}`, `\renewcommand\citeleft{(}` and `\AtEveryCitekey{\clearfield{month}}`; and a bibliography with `A` to `F`
- **WHEN** the citations audit runs
- **THEN** it reports nothing


<!-- @trace
source: idd-220-cite-check
updated: 2026-12-25
code:
  - Sources/PropositionsKit/AuditCitations.swift
  - Sources/PropositionsKit/AuditSource.swift
  - Sources/PropositionsKit/LatexReading.swift
  - CHANGELOG.md
tests:
  - tests/PropositionsKitTests/AuditTests.swift
-->

<!-- @trace
source: idd-69-fix1
updated: 2026-11-21
code:
  - Sources/PropositionsKit/ReadingOrder.swift
  - Sources/PropositionsKit/AuditRun.swift
  - Sources/PropositionsKit/AuditSource.swift
  - Sources/PropositionsKit/AuditSymbols.swift
  - Sources/PropositionsKit/AuditCitations.swift
  - tests/PropositionsKitTests/AuditTests.swift
-->

<!-- @trace
source: idd-69-fix2
updated: 2026-11-21
code:
  - tests/PropositionsKitTests/AuditTests.swift
  - Sources/PropositionsKit/AuditCitations.swift
  - Sources/PropositionsKit/AuditSymbols.swift
  - Sources/PropositionsKit/AuditRun.swift
  - Sources/PropositionsKit/AuditSource.swift
  - Sources/PropositionsKit/ReadingOrder.swift
-->

---
### Requirement: The code pass has a directory to read for every manuscript

Before it runs the audit, the skill `propositions:prop-audit` SHALL decide which directory the code pass (R3) reads. It decides from the files of the repository, and asks the author when they do not settle it. The cases are a closed list of four:

| The manuscript's analysis code | The code pass reads |
|---|---|
| is all in `analysis/` | that directory, with no option |
| is all in another directory | that directory, given with `--code-root` |
| is in more than one directory | the closest directory that holds all of it, given with `--code-root` |
| does not exist, in any language | an empty directory named `no-analysis-code`, which the skill makes for the run and removes after it |

In the last case the skill SHALL say in its report that the code pass ran on an empty directory because the manuscript has no analysis code.

The code pass reads only `.py` files. When some or all of the analysis code is in other files, such as scripts in another language or notebooks, the manuscript is not one without analysis code: the skill SHALL name those files as not checked, not as clean, and before it handles a definite finding it SHALL look for the finding's name in them. A name that they define is no finding: the skill SHALL report it with the files that were not checked and SHALL file no issue for it.

The code pass takes a name from a Markdown document under the manuscript's `docs` folder when the name stands alone between single backticks outside a fenced block, is an identifier of three characters or more, and has an underscore or a capital letter after its first character. It does not read the documents under a folder named `rounds`, `legacy`, `audit`, `archive` or `archived`. On an empty directory it SHALL report each such name, as FYI when the manuscript's TeX or bibliography has the name as a label or a key and as definite otherwise, and SHALL exit with 1 when it reports a name and with 0 when it reports none. Exit code 0 therefore says that the documents hold no name of this form, not that they refer to no code; the skill and `docs/OBLIGATIONS.md` SHALL not say more than that.

#### Scenario: A manuscript without analysis code is audited

- **WHEN** the repository holds no analysis code and the author asks for the audit
- **THEN** the skill runs all the passes, the code pass on an empty directory, and says so in its report

##### Example: the code pass on an empty directory

- **GIVEN** an empty directory and a manuscript whose TeX has the label `main_thm`
- **WHEN** the code pass runs with that directory as its code root
- **THEN** its result depends on the documents under `docs`:

| Documents under `docs` | Exit code | Findings |
|---|---|---|
| none | 0 | none |
| `note.md` writes `main_thm` in backticks | 1 | `main_thm`, FYI |
| `note.md` writes `fit_model` in backticks | 1 | `fit_model`, definite |
| `note.md` writes `simulate` in backticks | 0 | none |
| `note.md` writes `fit_model()` in backticks | 0 | none |
| `legacy/note.md` writes `fit_model` in backticks | 0 | none |

#### Scenario: The analysis code is not all in Python

- **WHEN** an R script defines `fit_model`, a document names it, and the code pass reports it as definite
- **THEN** the skill finds the name in the script, files no issue for it, and reports the script as not checked

---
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

<!-- @trace
source: idd-225-226-code-pass
updated: 2026-12-25
code:
  - plugins/propositions/scripts/audit-code-manuscript.py
  - plugins/propositions/rules/manuscript-consistency-audit.md
tests:
  - tests/test_audit_code_manuscript.py
-->

---
### Requirement: The Swift command and the code pass answer alike

The code pass (rule R3) is written twice until `run-audit.sh` calls a published binary for it: in `plugins/propositions/scripts/audit-code-manuscript.py`, which it runs now, and in `propositions audit code` of the Swift package. For the same files and the same `--manuscript-root`, `--code-root`, `--latex-source-root`, `--report-format` and `--fyi-min-length` the two SHALL print the same bytes on standard output and on standard error, and exit with the same code. A test SHALL run both on the same cases, listed and generated, and compare them. The script takes no new feature; a bug fixed in one is fixed in the other in the same change.

These are the differences, and the list is closed:

1. The names that one script defines and no document mentions are listed in the order of their characters. The Python script takes them from a set, so that their order there changes from run to run. The scripts themselves are in the same order in both.
2. The Swift command reads a script by its tokens and its indentation, and Python with its whole grammar. The names of a script without a syntax error are the same. An error in a bracket or the indentation, a string that does not end, two values side by side (`print "x"`), and an operator with no value before it (a mark that a merge left) are seen by both, and so are some errors in a number (`0777`, `10L`) and in an f-string; the words after the line number differ, and so can the line. Every other error in a number or a string (`1__0`, `"\x1"`, `b"é"`, `f'{}'`) and an error that only the grammar shows are not seen by the Swift command, which then takes the names of that script; Python warns and takes none.
3. A script whose syntax is newer than the Python that runs the script is refused there and read by the Swift command: an expression inside an f-string that holds the quote of the f-string or a backslash (Python 3.12), `t'…'` (3.14), and `lazy import` (3.15).
4. Python writes its own warnings about a script on standard error, such as one for `"\d"`; the Swift command writes none.
5. Of the encodings a script can declare, the Swift command knows UTF-8, ASCII, Latin-1 and Latin-2, the Windows code pages 1250 to 1254, Shift JIS, EUC-JP, ISO-2022-JP and Mac Roman. One it does not know stops it, as one that Python does not know, or that is no encoding of text, stops the script; the reason after the name of the file can differ.
6. With `--report-format json`, `tool` and `version` name the Swift command and its version, as in the other two audits, and the output ends with a line end.
7. The words of the help and of a message about a wrong argument differ, an option of the Swift command cannot be shortened, and a value that begins with `-` is taken only when it is joined to its option with `=`.

#### Scenario: A change to one version

- **WHEN** a change alters what one of the two prints for a case of the test and leaves the other as it was
- **THEN** the test fails

##### Example: the two code passes print the same

- **GIVEN** manuscripts and code with names on one side only, names of LaTeX, fenced code blocks, frozen records, links that lead nowhere, declared encodings, files that cannot be read and directories that are missing; 120 cases put together at random; and this repository
- **WHEN** both versions run on each, in both formats
- **THEN** standard output, standard error and the exit code are the same but for the list above

##### Example: encodings that stop the code pass

- **GIVEN** scripts that declare the encodings `rot13`, `undefined` and `hex`
- **WHEN** both versions run on each
- **THEN** each says `error: cannot read ` with the name of the script on standard error, prints nothing on standard output, and exits with 2

##### Example: the names of a script

- **GIVEN** scripts with definitions inside others, several targets of one assignment, imports with other names, lambdas, f-strings inside f-strings, statements over several lines, words that are names elsewhere, and sixteen kinds of error; the scripts of this repository; and five packages of Python's standard library
- **WHEN** the Swift command and Python's parser read each
- **THEN** both find the same names, or both find an error; for `a = f(b=1, 2)`, whose error only the grammar shows, the Swift command finds `a`; and it finds `a`, `d`, `g` and `h` in `lazy import a.b, c as d` and `lazy from ...e import f as g, h`

---
### Requirement: The code pass reports what it compared

With `--report <file>`, `propositions audit code` SHALL write the report of the specification `check-report`, with four rules. `mode` SHALL have `fyi-min-length` and `latex-source-root` when they are not the default.

| Rule | Unit | Examined | Nothing to compare | Skipped |
| ---- | ---- | -------- | ------------------ | ------- |
| `R3` | the article | a name of either side was compared, or a file was not read | neither side has a name to compare | (none) |
| `R3/references` | each name in backticks in a document that was read | the code defines it, or it looks like a name of code | (none) | it is not defined and is shorter than 3 characters, a common word, or has neither `_` nor a capital letter after its first |
| `R3/definitions` | each name the code defines | a document mentions it, or it is listed | (none) | no document mentions it, and it begins with `_`, is `main`, `args` or `parser`, or is shorter than `--fyi-min-length` |
| `R3/files` | each `.py`, `.md`, `.tex` and `.bib` file under the directories, and each directory that cannot be listed | it was read and gave a name | it was read and gave none | its name begins with `test_`, it is a frozen record, it is not a file, it has a syntax error, or it cannot be read |

A `definite` finding has the severity `error` and an `FYI` one `info`, under the rule of its side and under `R3`. A script or a document that gave no name because it is not a file or has a syntax error, and a directory that cannot be listed, SHALL also be a `warning` of `R3`. Where the manuscript directory has no `docs`, `R3/references` SHALL have `not_run` with that reason. For a run that stops with exit code 2 each rule SHALL have `not_run` with the reason.

#### Scenario: The code pass finds nothing

- **WHEN** the code pass exits with 0 and a report was asked for
- **THEN** the report tells a pass that compared names from one that had no document, no script or no name to compare

##### Example: the report of the code pass

- **GIVEN** a script that defines `fit_model`, `_hidden`, `mse` and `unused_name`, one that is not Python, an empty one and one named `test_a.py`; a document that names `fit_model`, `no_such`, `word`, `ab` and the label `thm_one`, one without names, and one under `legacy`; and a LaTeX file with the label
- **WHEN** `propositions audit code` runs with `--report`
- **THEN** `R3/references` examined `fit_model`, `no_such` and `thm_one` and skipped `word` and `ab`; `R3/definitions` examined `fit_model` and `unused_name` and skipped `_hidden` and `mse`; `R3/files` skipped the script that is not Python, the one named `test_a.py` and the one under `legacy`, and found no name in two; and `R3` has one error, two notes and one warning

##### Example: a code pass with no documents, and one that stops

- **GIVEN** a manuscript directory without `docs`, and a script that defines one name of five characters; and then a second script that is not UTF-8
- **WHEN** the command runs with `--report` on the first, and again with the second
- **THEN** the first report has `not_run` for `R3/references` and the article under `nothing_to_compare` of `R3`; the second run exits with 2, and in its report each rule has `not_run` with the reason that names the file
