## MODIFIED Requirements

### Requirement: Each proposition is found again in a revised manuscript

The command-line tool SHALL have a subcommand `propositions revise relocate --jsonl <ledger> --tex <main file> [--write]` that looks for the text of each proposition of the ledger that has no key `retired`, in every file of the main file's input tree (read by the rules of the capability `citation-order`, lines counted as the tool that writes `location` counts them). Without `--write` it writes nothing.

A text is first looked for as it is written, Unicode scalar by scalar (a letter with an accent written as one scalar is not the letter followed by a combining accent). A place counts only when the text stands there whole and outside a `%` comment: not where its first or last character continues a word (`A is prime` does not stand in `A is primeval`), and not where any of it is commented out. Where it stands nowhere, it is looked for with every run of white space, in the text and in the manuscript, read as one space, and the white space at its two ends left out. Each proposition SHALL come out in exactly one of these kinds:

| Kind | When |
| ---- | ---- |
| in place | its text stands at the lines its `location` names (`L5` and `main.tex:L5` are the same lines) |
| moved | its text, as written, stands elsewhere: in the file its `location` names, at the one place nearest the line it names; or, when it does not stand in that file, at the one place in the manuscript it stands |
| rewrapped | its text stands only with other white space; the place is chosen as for moved |
| ambiguous | two places in the file its `location` names are equally near the line it names, or its text does not stand in that file and stands at two places or more elsewhere |
| missing | its text stands nowhere, with either reading |

A text that the ledger validator matches only after its normalisation (of math, macros or comments) is missing here. The command does not decide what to do with a missing proposition: retiring it is another operation.

The command SHALL print one line for each proposition that is moved (`moved <id>: <old> -> <new>`), rewrapped (`rewrapped <id>: <old> -> <new>`), ambiguous (`ambiguous <id>: <old>; its text stands at <place>, <place>`) or missing (`missing <id>: <old>`), in the order of the ledger, then the count of each kind. A new location is written `<file>:L<a>` or `<file>:L<a>-L<b>`, with `main.tex` for the main file, as the location refresh writes it. A `location` that names a file of the tree in another letter case names that file (the capability `citation-order`), and is written again with the tree's name, as a moved one.

With `--write` the command SHALL write again only the lines of the moved and rewrapped propositions: a new `location`, and for a rewrapped one a new `text` that is the manuscript's text at that place, line breaks included. Such a line is written as the Python tools write a ledger line (`json.dumps(…, ensure_ascii=False)`): a key written twice keeps its first place and its last value, and a number keeps the way it was written. Every other line keeps its bytes, a last line without a line feed included, and a line written again keeps the line ending it had. The ledger is replaced as `propositions ledger-order` replaces it (the capability `ledger-order`); as there, two programs that write the same ledger at the same moment are not kept apart. A location names the main file by `main.tex` or by no file at all, whatever the main file is called, as everywhere in this plugin.

It exits with 0 when every proposition is in place, or when `--write` wrote every one that was moved or rewrapped and none is ambiguous or missing; with 1 when a dry run would change something or a proposition is ambiguous or missing; with 2, and one line on standard error that starts with `error: `, when the ledger or a file of the manuscript cannot be read, a line is not JSON, a proposition has no text, or an argument is wrong. When it exits with 2 the ledger is as it was.

#### Scenario: A revision is read against the ledger

- **WHEN** the command runs on a ledger and the manuscript it was extracted from, after the manuscript was revised
- **THEN** it says for each proposition whether its text stands where the ledger says, elsewhere, with other line breaks, in several places, or nowhere

##### Example: each proposition is found in place, moved, rewrapped, ambiguous or missing

- **GIVEN** a main file that reads `sections/a`, and a ledger with: two propositions whose text stands at line 1 of the main file, one located `main.tex:L1` and one `L1`; one located at line 2 whose text now stands at line 4; one located at line 9 whose text now stands at line 1 of `sections/a`; one whose text stands at lines 5 and 6 with another line break; one located in the main file whose text stands twice in `sections/a`; one whose text stands nowhere; a retired proposition; and a comment line
- **WHEN** `propositions revise relocate` runs without `--write`
- **THEN** it prints `moved m: main.tex:L2 -> main.tex:L4`, `moved f: main.tex:L9 -> sections/a.tex:L1`, `rewrapped w: main.tex:L5 -> main.tex:L5-L6`, `ambiguous t: main.tex:L3; its text stands at sections/a.tex:L2, sections/a.tex:L3`, `missing x: main.tex:L7` and `2 in place, 2 moved, 1 rewrapped, 1 ambiguous, 1 missing`, exits with 1, and the ledger is unchanged

##### Example: a location in another letter case is written as the tree has it

- **GIVEN** a volume that ignores letter case, a main file that holds `\input{Chapter}`, a file `chapter.tex` with one text on line 1 and another on both line 3 and line 5, and propositions with these texts at `chapter.tex:L1` and `chapter.tex:L5`
- **WHEN** `revise relocate --write` runs, and then `revise relocate`
- **THEN** the locations are `Chapter.tex:L1` and `Chapter.tex:L5`, and the second run finds both in place

##### Example: only the moved and rewrapped lines are written again

- **GIVEN** the same ledger and manuscript
- **WHEN** the command runs with `--write`
- **THEN** the lines of the two moved propositions have their new `location`, the line of the rewrapped one its new `location` and the text with the manuscript's line break, every other line is as it was, the command prints `written: main.jsonl` and exits with 1, and a second dry run counts five in place, one ambiguous and one missing

##### Example: a line is written again as the Python tools write it

- **GIVEN** a ledger line with a quote, a backslash, a tab, control characters, a Unicode line separator, a delete character, characters outside ASCII, numbers and nested values; one with a key written twice; and an empty object
- **WHEN** it is written again
- **THEN** it is, byte for byte, the string `json.dumps(json.loads(line), ensure_ascii=False)` gives for it; a number that Python would write otherwise (`1.00`, `-0`, `1E2`) keeps the way it was written

---

### Requirement: Citations of a retired proposition follow its replacements

`propositions revise redirect --jsonl <ledger> --tex <main file> [--write]` SHALL replace, in the `cites` of each live proposition, each id of a retired proposition by the ids of this ledger in its `replaced_by`, in their order, leaving out: an id the list cites directly or already gained, the citing proposition itself, and, when the citing proposition has a place in the reading order (read by the rules of the capability `citation-order`), an id whose proposition has none or does not come before it. A cited retired proposition whose `replaced_by` is empty or absent, or names propositions of other ledgers only, is dropped. Every other citation is left as it is and where it is, a citation of a later live proposition included: that one is the citation-direction check's. The command SHALL refuse, with exit 2 and nothing written, a `replaced_by` of a cited retirement that is not a list of items each naming exactly one live proposition (of this ledger, or of the ledger an object item names), and a `cites` that holds a value that is not an id. Without `--write` it writes nothing.

It prints a line for each citation it drops (`drop <citing>: …`), each it redirects (`redirect <citing>: <retired> -> <id>, <id>`), and each retired citation none of whose replacements is added. A citing proposition whose `location` is not in the input tree keeps its redirected citations without the check of order, and a line on standard error says so. Only the lines whose `cites` change are written again, as `propositions revise relocate` writes a line. It exits with 0 when it wrote the ledger or there is nothing to change (and prints `nothing to change`), with 1 for a dry run that would change it, and with 2 when a file cannot be read, a line is not JSON, or an argument is wrong.

#### Scenario: A citation of a retired proposition is redirected

- **WHEN** a live proposition cites a retired one that is replaced
- **THEN** it cites the replacements that come before it instead

##### Example: a citation follows a replacement in another letter case

- **GIVEN** the same manuscript, `old`, retired and replaced by `new` at line 3 of the included file, and `before` at line 1 and `after` at line 5 of it, which both cite `old`; the ledger writes the file as `Chapter.tex` or `chapter.tex`, for `new` and for the citing propositions alike or not
- **WHEN** `revise redirect --write` runs
- **THEN** it exits with 0, drops the citation of `before` because `new` does not come before it, and `after` cites `new`; no line says that a proposition has no place

##### Example: the citations of a retired proposition follow its replacements

- **GIVEN** the ledger of the retirement example after writing, in which `c` (line 3 of the manuscript) cites `old` and `a`, `d` (line 4) cites `gone2` and `old`, and `e` (line 1) cites `old`, where `old` is replaced by `b` (line 2) and `c`
- **WHEN** `propositions revise redirect --write` runs
- **THEN** `c` cites `b` and `a`, `d` cites `b` and `c`, `e` cites nothing, the other lines are as they were, the command prints one line for each citation dropped or redirected and `written: main.jsonl`, exits with 0, and a second dry run prints `nothing to change`
