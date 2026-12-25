# flow-markers Specification

## Purpose

A manuscript written from a flow carries a marker before the text of each position, as the format document of the `flow` plugin defines it. This capability states what the subcommand `propositions flow markers` checks of them: what needs no reader. Whether a text still says what its position says is judged by the agreement check of `propositions:prop-proofread`.

## Requirements

### Requirement: A command checks the markers of a manuscript against its flow

`propositions flow markers <directory> --tex <main file>` SHALL read `FLOW.md` and `SOURCES.md` of the directory with the reader of the other flow commands, and the manuscript from its main file on, with every file that `\input` or `\include` names, in reading order; it SHALL write nothing. It SHALL take the markers and the text of a marker as the section "The manuscript written from a flow" of the format document defines them. A line of one of the environments `verbatim`, `Verbatim`, `BVerbatim`, `lstlisting` and `minted`, with or without a star, is printed text, so that no marker and no heading stands there; a line of a `comment` or `filecontents` environment, its first line included, is not text. The command knows no other environment that prints its lines as they are, such as `alltt`. A line that TeX passes over is neither text nor a marker: a line that stands whole between `\iffalse` or `\if0` and its `\fi` or `\else`, a line after the line of `\endinput` or of `\end{document}` in its file, and every line of a file that such a line names. An `\iffalse` that nothing in its file closes hides nothing. Spaces after a marker on its line are allowed, and a byte-order mark before the first line of a file is no part of that line. A comment line that is a marker problem by the format document ends the text of the marker before it, so that the text after it is outside. A file that the manuscript names more than once SHALL be read once, where it is first named.

It SHALL print one line for each of these, in this order, and then one line with the counts:

| Line | When |
| ---- | ---- |
| `marker \| <file>:<line> \| <problem>` | a line of neither form; an id that `FLOW.md` lacks; an id that an earlier marker names, with the place of that marker, or that the same marker names twice |
| `order \| <position id> \| <file>:<line> \| follows <position id>` | a position whose marker is set aside so that the others stand in the order of `FLOW.md`; `follows none` for the first marker |
| `order \| another choice of markers would set aside as few positions` | another choice sets aside as few positions |
| `no marker \| <position id>` | with `--ideas`, a position that stands under one of those ideas and that no marker names |
| `outside \| <file>:<first line>-<last line> \| <first words>` | a run of lines of text that lies in the text of no marker, with only blank and comment lines between them |
| `not read \| <file>:<line> \| <why>` | a command that names a file the command does not read, by the rule of `propositions placeholders`: `\input` or `\include` of a file that the input tree lacks, as `\input` without braces is, `\InputIfFileExists`, and the commands of the packages `import` and `subfiles`; or the start of one of the environments above that has no end in its file, after which no marker is looked for |

`--ideas` SHALL take one idea id, or the first and the last with a hyphen between them. The command SHALL exit with 0 when it prints no line but those of the kind `outside`, with 1 when it prints another or the manuscript holds no marker, and with 2 when a file cannot be read, the flow is not in the format, the main file is not a LaTeX file or an argument is wrong; the message then stands on standard error and nothing on standard output.

#### Scenario: A manuscript is checked before its text is compared with the flow

- **WHEN** the command runs on a flow and the manuscript written from it
- **THEN** it reports what is wrong with the markers and lists the text the flow does not cover, no file has changed, and nothing is said about whether a text agrees with its position

##### Example: a manuscript whose markers are in order

- **GIVEN** a flow at version 3 with six positions, `K4.2` before `K4.1`, and a manuscript whose markers name `K3.4`, `K3.5`, `K4.2, K4.1`, `K3.7` and `K5.1` in that order and end with `% flow: end` before `\end{document}`
- **WHEN** the command runs with `--ideas K3-K5`
- **THEN** it lists the lines before the first marker and `\end{document}` as outside, prints `flow markers: version 3, 5 marker(s) for 6 of 6 positions; 0 marker problem(s), 0 position(s) out of order, 0 without a marker in K3-K5, 2 run(s) of text outside the flow`, and exits with 0

##### Example: lines of a manuscript and how the command takes them

| Line | Taken as |
| ---- | -------- |
| `% flow: K3.4`, also with spaces before or after it | a marker |
| `% flow: K4.1, K4.2` | a marker of two positions |
| `% flow: end` | the end of a text |
| `%flow:K3.4` | a marker problem |
| `% flow：K3.4`, with a full-width colon | a marker problem |
| `% Flow: K3.4` | a marker problem: the word is written `flow` |
| `% flow : K3.4` | a marker problem: white space before the colon |
| `% flow K3.4` | a marker problem: no colon |
| `%% flow: K3.4` | a marker problem: two `%` signs |
| `% flow: K4.1,K4.2` | a marker problem: a comma and a space separate two ids |
| `% flow: K3b.4` | a marker problem: not a position id |
| `% the flow: a plan` | a comment |
| `% flow of the argument` | a comment |
| `\section*{Results}` | a heading, which ends the text before it |
| `The ferry. % flow: K3.4` | text: a marker stands alone on its line |

##### Example: a manuscript with marker problems

- **GIVEN** a manuscript with two lines of text before its first marker, the markers `K3.4` on line 4, `%flow: K3.5` on line 6, `K4.2, K9.9` on line 8 and `K3.4` again on line 12, and a heading with text on lines 10 and 11
- **WHEN** the command runs with `--ideas K3`
- **THEN** it reports line 6 as of neither form, `K9.9` as an id `FLOW.md` lacks, the second marker of `K3.4` with the place of the first, `K3.5` as without a marker and three runs outside, line 7 among them because the marker problem on line 6 ends the text before it, and exits with 1

##### Example: a file and lines that are not read

- **GIVEN** a main file with the marker of `K3.4` and its text, `\input parts/two` without braces on line 3, the marker of `K4.2` between `\iffalse` on line 4 and `\fi` on line 6, and the marker of `K5.1` after `\end{document}` on line 7
- **WHEN** the command runs
- **THEN** it says of line 3 that `\input{parts/two}` names a file the command does not read, counts one marker, that of `K3.4`, lists nothing of lines 4 to 6 and 8 as outside, and exits with 1

##### Example: arguments the command refuses

| Argument | Message |
| -------- | ------- |
| `--tex paper.md` | `paper.md is not a LaTeX file: only the LaTeX form of a marker is defined` |
| `--tex none.tex`, no such file | `none.tex not found, or not a UTF-8 file` |
| `--ideas K3-K9`, the flow holding no `K9` | `FLOW.md holds no idea K9` |
| `--ideas K5-K3` | `K3 comes before K5 in FLOW.md` |

---
### Requirement: The markers out of order are the fewest positions

A marker SHALL be kept or set aside as a whole, whatever number of positions it names, and a marker that names its positions out of the order of `FLOW.md` cannot be kept. The number of positions set aside, not the number of markers, SHALL be the smallest there is. Of choices that set aside as many, the command SHALL take the one whose kept positions, compared from the first on, come earlier in `FLOW.md`, and SHALL say that another choice would set aside as few. An id that `FLOW.md` lacks, or that an earlier marker names, takes no part. The positions listed are one smallest explanation of the order that is there, not evidence of which text was moved.

#### Scenario: Two included files whose markers have changed places

- **WHEN** an included file holds the markers of `K4.1` and `K4.2` in that order, `FLOW.md` has `K4.2` first, and the markers before and after them are in order
- **THEN** `K4.1` is listed with the position it follows, and the command says that another choice would be as small

##### Example: the fewest positions out of order

The numbers are the places of the positions in `FLOW.md`; the markers stand in reading order.

| Markers | Set aside | Another choice as small |
| ------- | --------- | ----------------------- |
| `1, 4` then `2, 3` then `5` | `2, 3` | yes |
| `4` then `5` then `1, 2, 3` | `4` and `5`: two positions, not the three of one marker | no |
| `2, 1` then `3` | `2, 1` | no |
| `1` then `2` then `3` | none | no |

##### Example: markers in the order of the files

- **GIVEN** a main file with the marker of `K3.4`, an `\input` of a file with the markers of `K4.1` and `K4.2`, and then the marker of `K5.1`
- **WHEN** the command runs on a flow in which `K4.2` comes before `K4.1`
- **THEN** the markers are compared in the order `K3.4`, `K4.1`, `K4.2`, `K5.1`

<!-- @trace
source: idd-191-flow-markers
updated: 2026-12-25
code:
  - Sources/PropositionsKit/FlowMarkers.swift
  - Sources/PropositionsKit/ReadingOrder.swift
  - Sources/PropositionsKit/CLI.swift
tests:
  - tests/PropositionsKitTests/FlowMarkersTests.swift
-->
