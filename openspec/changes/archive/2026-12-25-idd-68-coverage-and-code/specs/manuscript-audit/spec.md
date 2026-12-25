## ADDED Requirements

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
