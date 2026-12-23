# single-sentence-paragraphs Specification

## Purpose

Some authors want no paragraph of one sentence in the body of an article: the sentence belongs with others that say what it is about. This capability states what `propositions single-sentence-paragraphs` lists, how it counts sentences with and without a ledger, how an article turns the preference off, and where the skills put a sentence they add.

## Requirements

### Requirement: A command lists the body paragraphs that hold one sentence

The command-line tool SHALL have a subcommand `propositions single-sentence-paragraphs --tex <main file> [--jsonl <ledger>] [--article <article.json>]` that reads every file of the main file's input tree, in the order of the tree, and writes no file. For each body paragraph that holds one sentence and is not one of the four cases below, it SHALL print `<file>:L<line>: [<basis>] <text>`: the file as the input tree names it (the main file by its own name), the line of the paragraph's first word, `ledger` or `estimate`, followed by `, in <environment>` when the paragraph is inside an environment that is more than layout (`proof`, `abstract`), and the paragraph's source text on one line, without comments. The last line SHALL give the number of these paragraphs, of all body paragraphs and of files, and how many paragraphs were counted from the ledger and how many were estimated.

The command only reports. It SHALL exit with 0 when the paragraphs were listed, when there are none, and when the check is off; and with 2, with one line that starts with `error: ` on standard error, when the main file, the ledger or the article file cannot be read, the input tree cannot be read, a line of the ledger that is neither empty nor a comment is not a JSON object, the article file is not in its format, or an argument is wrong.

#### Scenario: A manuscript is listed

- **WHEN** the command runs on a manuscript
- **THEN** it prints one line for each body paragraph of one sentence, then the summary, and exits with 0 whether or not there was one

##### Example: one paragraph of one sentence is listed

- **GIVEN** a main file whose body has three paragraphs, the first and the third `The ferry left early. Nobody had been told.` and the second, on lines 9 and 10, `The pier was closed` and `for repairs.`
- **WHEN** the command runs without a ledger
- **THEN** it prints `main.tex:L9: [estimate] The pier was closed for repairs.` and `1 paragraph(s) of one sentence among 3 body paragraph(s) in 1 file(s); sentences counted from the ledger in 0 paragraph(s), estimated from the TeX in 3`, and exits with 0

##### Example: the files of the input tree are read

- **GIVEN** a main file that reads `sections/one.tex` in its body, `sections/statement.tex` inside a `theorem`, `sections/abstract.tex` inside `abstract` and `sections/after.tex` after `\end{document}`, each with a paragraph of one sentence
- **WHEN** the command runs
- **THEN** it lists the paragraph of `sections/one.tex`, and that of `sections/abstract.tex` with `in abstract`, and neither of the other two

##### Example: what cannot be read

- **GIVEN** a main file that is not there; an `\input` that leads to no file; a ledger that is not there; a ledger whose line is `{`; an article file that is not there; an argument the command does not know
- **WHEN** the command runs on each
- **THEN** it exits with 2

---
### Requirement: What a body paragraph is

A body paragraph is a run of lines of one file that are not blank, between `\begin{document}` and `\end{document}`, or in the whole file when the tree has no `\begin{document}`. A line that holds only a comment is not blank, and an empty line inside a verbatim environment ends no paragraph. A paragraph SHALL also end at `\par`, at a heading, at `\maketitle` and the commands that print a list of contents, and at the start and the end of a statement and of an environment such as `proof` or `abstract`. A float SHALL NOT end one. A page break set by hand (`\newpage`, `\clearpage`) SHALL NOT either, although TeX ends the paragraph there: it is about the pages of a draft, and the lines around it are one run in the source.

These are not text of a body paragraph: comments; headings, with a heading set in the paragraph (`\paragraph{…}`, and at the start of a paragraph an emphasised group of at most eight words that ends with a period or a colon); text printed as it is written; footnotes, endnotes and notes in the margin, and a superscript right after the end of a sentence, which is the mark of one; the content of figures, tables, algorithms and pictures; the bibliography; labels, page and spacing commands and the arguments of commands that print nothing; text between `\iffalse`, or `\if0` with no command and no second `0` after it, and its `\fi`. A paragraph SHALL be counted only when it has a word of its own, outside the arguments of commands the command does not know, and ends as text ends: with a period, a question mark, an exclamation mark, a colon, or a display.

A command that the manuscript declares as the start or the end of an environment, and an environment it declares by one of these, SHALL be read as what it stands for; `proof`, `abstract` and the acknowledgements stay body text whatever they are declared with. Declarations are read from the input tree, and from the style files and the class that `\usepackage`, `\RequirePackage`, `\documentclass` or `\LoadClass` name and that stand beside the main file, by their path from its directory; these files are read for nothing else and are not counted among the files. A package or a class that is not there is not looked for, so an environment it declares under an uncommon name is read as body text. A file that is there and cannot be read is named on standard error. A shorthand is followed only when its whole body is one `\begin{…}` or one `\end{…}`. An environment that has no end in its file is reported on standard error with its line, and the text after its start is read as body text.

#### Scenario: Layout is not text

- **WHEN** a run of lines holds only a heading, a layout command, a comment, a float, a bibliography or a command with its arguments
- **THEN** it is not listed

##### Example: what is not text of a body paragraph

- **GIVEN** each of `\section*{Harbours}` with `\addcontentsline{toc}{section}{Harbours.}` on the next line, `\maketitle`, `\newpage` with `\noindent`, a comment line, a `verbatim` environment with an empty line in it, a `thebibliography` with initials and periods, `\footnotetext{A note.}`, `\mymacro{This is an argument.}`, a definition whose body is a sentence, a `tabular` in a `center`, `\textbf{Step 1.}` and `Keywords: ferry, pier`, each followed by an empty line and `The pier is old.`
- **WHEN** the command runs on each
- **THEN** it lists `The pier is old.` and nothing else

##### Example: declarations in a style file of the manuscript

- **GIVEN** a main file with `\documentclass{harbour}` and `\usepackage{style/macros}`; `harbour.cls` beside it, which declares `mythm` with `\newtheorem` and `proof` with a `trivlist`; and `style/macros.sty`, which requires `more.sty`, where `\beq` and `\eeq` are declared as the start and the end of `equation`
- **WHEN** the body holds a `mythm` of one sentence, a sentence with a display between `\beq` and `\eeq` and more text after it, and a `proof` of one sentence
- **THEN** only the sentence of the `proof` is listed, and the summary says one file

---
### Requirement: Four cases are not listed

These four cases SHALL NOT be listed, and no other case is left out for being like one of them:

1. the statement of a theorem-like environment: one declared in the manuscript (`\newtheorem` and its variants) or one of the common names (`theorem`, `lemma`, `thm`, `restatable` and so on, with a small or a capital letter), never `proof`;
2. an item of a list;
3. the caption of a figure or a table;
4. a sentence followed by a display with more text after the display.

A list that follows a sentence without an empty line between them belongs to the paragraph of that sentence, which then holds more than the sentence and is not listed. A sentence that ends in a display with nothing after it, a proof of one sentence and an abstract of one sentence are listed.

#### Scenario: Each of the four cases is passed over

- **WHEN** a sentence stands alone in one of the four cases
- **THEN** it is not listed

##### Example: the four cases that are not listed

| Text | Listed |
| ---- | ------ |
| `Boats wait.` in an environment `rule` declared with `\newtheorem*{rule}{Rule}` | no |
| an item `Boats wait.` with an empty line after it, in an `enumerate` | no |
| a `figure` with an empty line before `\caption{The pier at 3.5 m. It is old.}` | no |
| `The load is`, a display `w = 3,` and `where $w$ is in tonnes.` | no |
| `The load is` and a display `w = 3.`, with an empty line after it | yes |
| `Two things matter:` and an `itemize` on the next line | no |
| `Two things matter:`, an empty line and an `itemize` | yes |
| `This is clear.` in a `proof` | yes, with `in proof` |

---
### Requirement: Sentences are counted from the ledger where it holds the text, and estimated elsewhere

The number of propositions is not the number of sentences: a ledger can hold a clause, or several sentences, as one proposition. With `--jsonl`, the command SHALL compare the text of the propositions without a key `retired` with the text of each paragraph, a run of white space as one space and comments left out, and SHALL NOT use their `location`. When propositions one after another hold every word, formula and display of a paragraph, its sentences SHALL be counted from them: a sentence ends where a proposition ends with a period, a question mark, an exclamation mark or a formula that ends with a period, and the next one does not start with a small letter; a proposition that ends otherwise goes on in the next. The paragraph is marked `ledger`. When this gives one sentence and the punctuation inside one of the propositions gives more, the paragraph SHALL NOT be listed; its place is named on one line before the summary.

Every other paragraph, and every paragraph without `--jsonl`, SHALL be counted from its punctuation and marked `estimate`. A sentence ends at a period, a question mark or an exclamation mark, with the quotation marks, brackets and citations right after it, when white space follows and then text that does not start with a small letter, and at a formula that ends with a period. It does not end at a period inside a formula, a number, a reference, a citation or text printed as it is written; before `~`, `\ ` or `\@`; after an abbreviation such as `i.e.`, `cf.`, `Fig.`, `Alg.` or `s.t.`; after `et al.`, `etc.`, `no.`, `i.i.d.`, `a.e.` or `U.S.` unless a capital letter follows, so that `i.i.d. Gaussian` is read as the end of a sentence; or after the initials of a name. `ms.` and `sec.` after a number are units, and a sentence can end there. The full stops of Chinese and Japanese text (`。`, `．`, `｡`, `！`, `？`) end a sentence without white space after them, but not between two digits, after the number a paragraph starts with, or before a closing quotation mark or bracket that more text follows directly.

#### Scenario: A sentence split into clauses is one sentence

- **WHEN** a ledger holds the clauses of one sentence as propositions of their own
- **THEN** the paragraph is listed as one sentence, with `ledger`

#### Scenario: A manuscript that moved on from its ledger is still counted

- **WHEN** lines were added to the manuscript after its ledger was written
- **THEN** a paragraph whose text did not change is counted from the ledger, and a paragraph that is new or changed is estimated

##### Example: a paragraph the ledger holds

| Paragraph | Propositions | Result |
| --------- | ------------ | ------ |
| `The pier is old, and the boat is new.` | `The pier is old`; `and`; `the boat is new.` | listed, `ledger` |
| `We call it K. Boats wait.` | none | listed, `estimate`: `K.` reads as an initial |
| `We call it K. Boats wait.` | `We call it K.`; `Boats wait.` | not listed |

##### Example: a proposition that looks like two sentences

- **GIVEN** the paragraph `It took 3 hrs. Boat says.` on line 7 and one proposition with that text
- **WHEN** the command runs with the ledger
- **THEN** it lists nothing and prints `not listed, one sentence by the ledger and more by the punctuation inside a proposition: main.tex:L7` before the summary

##### Example: a ledger behind its manuscript

- **GIVEN** a manuscript with a new first paragraph of two sentences, the paragraph `The pier is old.` with a comment in it, and the paragraph `The boat is quite new.`; and a ledger with `The pier is old.`, `The boat is new.` and a retired `The boat is quite new.`, whose locations are out of date
- **WHEN** the command runs with the ledger
- **THEN** it lists `The pier is old.` with `ledger` and `The boat is quite new.` with `estimate`

##### Example: periods that end no sentence

- **GIVEN** the paragraphs `The pier, i.e.\ the old one, is closed (cf. Section~2).`, `This is due to A.~B. Boat and C.-D. Pier.`, `By Lemma 3.1 and Fig. 2 the load is 3.5 tonnes.`, `It was seen by Boat~\cite[Lem.~3.1]{boat}.` `The load is $w = 3.$`, `By Alg. 1 the pier holds.`, `The limit exists for a.e. $x$ in the harbour.` and `「碼頭很舊。」他說。`
- **WHEN** the command runs without a ledger
- **THEN** it lists each of them

##### Example: periods that end a sentence

- **GIVEN** the paragraphs `The errors are i.i.d. We assume that boats wait.`, `The light lasted 500 ms. Boats then left.`, `The pier is old.$^{1}$ Boats wait.` and `船は古い．船が待つ．`
- **WHEN** the command runs without a ledger
- **THEN** it lists none of them

---
### Requirement: An article can turn the preference off

That a sentence belongs with others is a preference of the author, not a rule for every manuscript. `article.json` MAY carry the key `single_sentence_paragraphs`, `true` or `false`; without the key it is `true`. Any other value is not in the format of `article.json`. When `--article` names a file in which it is `false`, the command SHALL read no other file, print `not checked: article.json sets single_sentence_paragraphs to false` and exit with 0. The skills that add sentences SHALL then not hold to the next requirement.

#### Scenario: The check is off for one article

- **WHEN** the command runs with an article file that sets the key to `false`
- **THEN** it says that nothing was checked and exits with 0

##### Example: the switch in article.json

| `article.json` | Result |
| -------------- | ------ |
| `{"single_sentence_paragraphs": false}` | nothing is checked, exit 0 |
| `{"single_sentence_paragraphs": true}`, `{"banned": []}` | the paragraphs are listed, exit 0 |
| `{"single_sentence_paragraphs": "no"}`, `{"single_sentence_paragraphs": 0}`, `[]` | exit 2, and standard error names `article.json` |

---
### Requirement: An added sentence goes into a paragraph that is there

`plugins/propositions/docs/skill-setup/rewriting-method.md` SHALL hold, in one section that the skills read, where an added sentence goes: the paragraph before or after it that speaks of the same matter; otherwise, for a sentence that explains a definition or a result, the paragraph that leads to it, read again so that it names nothing defined only later; otherwise a paragraph of its own, with the reason written in the report. `propositions:prop-fix` and `propositions:prop-clarify` SHALL place a sentence they add by it. `propositions:prop-fix` SHALL also place by it the paragraphs of one sentence that the author names, showing each change or the reason why the paragraph stays. `propositions:prop-write` SHALL NOT by default write a paragraph of one sentence: it names the paragraph that would take the sentence, and writes one only when no paragraph fits or the author wants it, with the reason shown before the confirmation; a record of an approved outline is written as planned, and the skill says that it is one sentence.

No skill SHALL run the command of this capability before the version of the tool that the plugin pins has it.

No executable check beyond the text of the skills: they are instructions that a model follows.

#### Scenario: A paragraph of one sentence is joined to its neighbour

- **WHEN** the author gives `propositions:prop-fix` a paragraph of one sentence that speaks of the matter of the paragraph before it
- **THEN** the skill shows the sentence at its place in that paragraph and writes it only after the author confirms

#### Scenario: The next paragraph would be one sentence

- **WHEN** what `propositions:prop-write` agreed with the author comes to one sentence and a paragraph of the draft speaks of the same matter
- **THEN** the skill gives the author the sentence and that place, and writes no paragraph of its own unless the author wants one

<!-- @trace
source: idd-219-single-sentence-paragraphs
updated: 2026-12-23
code:
  - Sources/PropositionsKit/BodyParagraphs.swift
  - Sources/PropositionsKit/BodyParagraphNames.swift
  - Sources/PropositionsKit/LocalDeclarations.swift
  - Sources/PropositionsKit/LatexReading.swift
  - Sources/PropositionsKit/SentenceCount.swift
  - Sources/PropositionsKit/SingleSentenceParagraphs.swift
  - Sources/PropositionsKit/Article.swift
  - plugins/propositions/docs/skill-setup/rewriting-method.md
  - plugins/propositions/skills/prop-fix/SKILL.md
  - plugins/propositions/skills/prop-write/SKILL.md
tests:
  - tests/PropositionsKitTests/SingleSentenceParagraphsTests.swift
  - tests/PropositionsKitTests/CheckingSkillsTests.swift
-->
