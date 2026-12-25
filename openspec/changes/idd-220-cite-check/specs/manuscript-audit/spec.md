## MODIFIED Requirements

### Requirement: The citations audit reads the declared bibliography and every citation

`propositions audit citations` (rules R2 and R2-bis) SHALL read as the bibliography the entries the manuscript writes itself and the files it declares. An entry the manuscript writes itself is a `\bibitem`, in any file of the input tree, with an optional label in `[…]` and its key in `{…}`; white space may stand between them, and one whose key holds `#` is part of a definition and is no entry. The files are those the manuscript declares with `\bibliography` (names separated by commas; `.bib` added when it is not there), `\addbibresource`, `\bibresource`, `\addglobalbib` and `\addsectionbib`, each found from the directory of the main file. A resource with the option `location=remote` (spaces and braces around `remote` allowed) is not read, and a line on standard error says so. Only when the manuscript declares no bibliography at all, local or remote, and holds no `\bibitem`, does the audit read `refs.bib` in the manuscript directory, if there is one. A file declared twice, or through a link to a file already read, is read once. Every entry `@<type>{<key>,` or `@<type>(<key>,` counts, whatever its type, except `@string`, `@comment` and `@preamble`; each is read as a whole, braces nesting and a quoted value read as one, so that an entry written inside the body of `@comment` or inside a field is not one. A key is followed by a comma or by the end of its record; an unused entry is reported at the line of its `@`. Lines of a bibliography file end at a line feed, a carriage return, or the two together.

A citation command is a command whose name has `cite` in it, in any case (`\cite`, `\citet`, `\parencite`, `\Textcite`, `\nocite` …), except `\citestyle`, `\citeindextrue`, `\citeindexfalse`, `\citeindextype`, `\citesetup`, `\citetext`, whose argument is text in which citations are read on their own, and the commands that define or configure one, whose names begin with `declare`, `def`, `new`, `renew`, `provide` or `set` in any case (`\defcitealias`, `\DeclareCiteCommand`). A key that holds `#` is the parameter of a definition and is not a key. A `*` may follow its name after white space. It may have up to two optional arguments in `[…]` before its keys in `{…}`, keys separated by commas; a `]` inside braces does not end an optional argument. A command whose name holds `volcite` takes an optional argument, a volume in braces, another optional argument and then its keys. A command whose name ends in `s` (`\cites`, `\parencites` …) may have up to two notes in `(…)` and then several groups of optional arguments and keys. A citation may run over several lines. `\nocite{*}` cites every entry; a `*` in another citation command is a key.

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
