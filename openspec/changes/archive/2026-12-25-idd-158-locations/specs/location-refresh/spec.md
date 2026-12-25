## ADDED Requirements

### Requirement: The command-line tool refreshes locations as the script does

`propositions locations --jsonl <ledger> [--tex <main file>] [--dry-run]` SHALL be the port of `refresh-prop-locations.py`: for the same files it prints the same lines on standard error, prints nothing on standard output, exits with the same code and writes the same bytes. It writes the ledger unless `--dry-run` is given, as the script does. The exit code is 0 when every proposition is placed, 1 when at least one is not, and 2 when a file cannot be used or an argument is wrong. The requirement on the delimiter lines holds for both. `propositions revise relocate` serves another purpose, and the help of `propositions locations` SHALL say so: it looks for the text as it is written, in every file of the input tree, can write a new text, and writes only with `--write`.

The two differ in these points and no other:

- Where the script stops with a Python error and exits with 1, the command prints one line that starts with `error: ` and exits with 2: a line of the ledger that is not JSON (a comment line that starts with `//` included) or not an object, a `text` that is not a string, a `location` that is not a string and does not count as empty in Python, an `id` that is no string where a line has to name it, a ledger that begins with a byte-order mark or is not UTF-8, and a ledger that is a directory. For a file of the manuscript that is not UTF-8 the line starts with `✗ input-tree resolution failed: `. Nothing is written then. The script empties the ledger when a string holds half of a surrogate pair; the command refuses that line.
- `NaN`, `Infinity` and `-Infinity`, which are not JSON, are refused with exit 2; the script reads them. So are, in rows that the script reads, a `text` that is not a string where the `location` names a file outside the input tree, an `id` that is a list, a number whose exponent has more than 15 digits, and values nested 512 deep or more.
- The new ledger is written beside the old one and put in its place, with the same permission bits. A ledger that is named through a link, or that changes during the run, is not written, and the command exits with 2; the script writes through the link. A ledger in a directory that cannot be written is refused with exit 2, where the script writes it. Of a ledger with several names (hard links), only the name given has the new bytes afterwards, where the script changes the file under each of them. When the bytes would be the same, nothing is written.
- A write-protected ledger is written by neither: the script stops with a Python error and exits with 1, the command says so and exits with 2, and with 0 or 1 when it has nothing to write.
- Without `--tex` the main file is `manuscript/main.tex` in the working directory; the script takes that path in the directory of the plugin.
- The input tree is the one of the Swift commands; the capability `multifile-manuscript-support` lists where the two readers differ. When the tree cannot be read, warnings about import macros that are not followed are not printed before the error, and a file that cannot be read is named without the reason the system gives.
- A line number in a stored `location` that is too large for a 64-bit integer counts as no location.
- The help text and the message about a wrong argument are those of the command-line tool, and an option cannot be shortened (`--dry`).
- `\Verb` and `\mintinline` quote text, as the next requirement states.

#### Scenario: The command runs on the files the script runs on

- **WHEN** both run on the same ledger and manuscript
- **THEN** standard error, the exit code and the ledger afterwards are the same

##### Example: the command and the script on the fixtures

- **GIVEN** the ledgers and manuscripts of `tests/fixtures`, each also with three lines added before the text, and one of them with `--dry-run`
- **WHEN** both run on each
- **THEN** both give the same, and the locations move with the text

##### Example: the command and the script on generated manuscripts

- **GIVEN** 160 manuscripts put together from words, delimiters, literal commands, boxes and comments, some with included files and other line ends, each with a ledger whose texts are taken from the manuscript and changed in some of the ways a proposition differs from it
- **WHEN** both run on each
- **THEN** both give the same

##### Example: the command and the script on files that cannot be used

- **GIVEN** a main file that does not exist; an input that is missing, absolute, cyclic or nested too deep; a `location` that is missing, `null`, `0`, `false` or an empty list, or that names a file outside the tree; keys written twice; numbers that Python writes in another form; empty lines; and an empty manuscript or ledger
- **WHEN** both run on each
- **THEN** both give the same

#### Scenario: A file cannot be used

- **WHEN** the ledger holds something that the command cannot read as a proposition
- **THEN** the command names the line, writes nothing and exits with 2

##### Example: where the script stops with a Python error

- **GIVEN** a ledger whose first line is `// a comment`, `[1]`, a row with `NaN`, with half of a surrogate pair, with the id `1`, with a `text` that is `null` (its location naming a file outside the tree or not), with the id `["a"]`, with a number whose exponent has 16 digits or with the location `5`, or a ledger that begins with a byte-order mark or is not UTF-8
- **WHEN** the command runs on it
- **THEN** it prints one line that starts with `error: `, exits with 2, and the ledger is as it was

##### Example: a ledger that is write-protected

- **GIVEN** a ledger with a location that has drifted, whose permissions let nobody write it, and a user who is not the superuser
- **WHEN** the command runs on it
- **THEN** it says that the ledger is write-protected, exits with 2, and the ledger is as it was; with `--dry-run` it exits with 0

##### Example: a ledger that is a link

- **GIVEN** a symbolic link to a ledger with a location that has drifted
- **WHEN** the command runs on the link
- **THEN** it says that the ledger is named through a link, exits with 2 and writes nothing; with `--dry-run` it exits with 0

#### Scenario: Printed words beside a delimiter

- **WHEN** a word of the manuscript stands where the proposition has a delimiter
- **THEN** it is not taken for the delimiter, by the script or by the command

##### Example: a word that reads like the name of a kind of delimiter

- **GIVEN** a manuscript whose lines are `A formula to`, `display`, `x=1.` and `\]`, and a proposition whose text is `\[`, `x=1.`, `\]`; or the lines `The next`, `environment`, `x=1.` and `\end{theorem}`, and a proposition whose text is `\begin{theorem}`, `x=1.`, `\end{theorem}`
- **WHEN** the script or the command runs on it
- **THEN** the location is `main.tex:L3`

### Requirement: One list names the literal commands and environments

The Swift package SHALL hold one list of the commands and environments whose text TeX does not carry out, and every reader of LaTeX source that has to know them SHALL take them from it: the reader of the input tree, the reader of the audits and the reader that `propositions locations` finds delimiters with. The environments are `verbatim`, `Verbatim`, `BVerbatim`, `lstlisting`, `minted`, `comment` and `filecontents`, each with or without a star. The commands are these:

| Command | What is text |
|---|---|
| `\verb`, `\Verb`, `\lstinline`, `\mintinline` | what stands between two copies of a character, or, except after `\verb`, in braces; before it a star (`\verb`, `\Verb`), options in brackets (all but `\verb`) and the language (`\mintinline`) |
| `\url`, `\path`, `\nolinkurl`, `\href` | the argument in braces, for `\href` the first one, after its options |
| `\string` | the next command or character, which is typeset |
| `\let` | the next two, with an optional `=` between them: a name and its meaning, neither of which is carried out |

`refresh-prop-locations.py` knows all of these but `\Verb` and `\mintinline`, and the Python reader of the input tree all but `\let`. The package `fancyvrb` defines `\Verb` and the package `minted` defines `\mintinline`, and both quote their text as `\verb` does; `\let` carries nothing out. So the list holds all of them, and the commands that read a manuscript changed as follows. `propositions locations` takes a delimiter quoted by `\Verb` or `\mintinline` for text. The input tree does not follow an `\input` that `\let` names. The audits, `cite-check`, `single-sentence-paragraphs` and the checks that look for definitions in the source do not read a command quoted by `\Verb` or `\mintinline`, or written after `\string`, and read on after a `%` quoted there.

How the text is found stays with each reader. The reader of the input tree reads one line at a time and takes only what closes on that line. After `\url` and `\path`, only `propositions locations` accepts another delimiter than a brace, as the script does; for the others that would take the coordinates of the `\path` of TikZ for an address, and what follows a `%` after them for text. `propositions placeholders` takes the environments from the list and keeps a reader of its own for the commands, because it leaves out only what is surely a comment, as its capability states. It too takes a command after `\string` for typeset, and follows no `\input` that `\let` names.

Two limits are known. A name after `\let` is read as letters only, so that `\let\@old=$` is taken for the name `\@` and the meaning `o`, and the `$` for one that opens math; the script reads it so too. And `\Verb` with the option `commandchars` carries out commands in its text, which the readers take for text all the same.

#### Scenario: A command is in the list

- **WHEN** a command or an environment is added to the list
- **THEN** each of the three readers takes its text for text, or a test fails

##### Example: the list of literal commands and environments

- **GIVEN** the Swift package
- **WHEN** its list is read
- **THEN** it holds the ten commands and the seven environments named here and no other

##### Example: each reader takes the text of a literal command for text

- **GIVEN** each command of the list, in each form of the table, and each environment, with `$$`, `50% \input{gone}` or `50% \cite{K}` as its text, or for `\string` and `\let` with `\[`, `\input` or `\verb` as a token
- **WHEN** the three readers read it with a display, an `\input{a}` or a `\cite{Real}` after it
- **THEN** the quoted text counts for nothing, and what follows is read

##### Example: the list has what the script knows

- **GIVEN** the literal commands and environments of `refresh-prop-locations.py` and of the Python reader of the input tree
- **WHEN** they are compared with the list
- **THEN** the environments are the same, and the list holds every command that either knows

##### Example: two literal commands that the script does not know

- **GIVEN** a manuscript whose first line is `See \Verb|$$|.`, `See \Verb[fontsize=\small]{$$}.`, `See \mintinline{latex}|$$|.` or `See \mintinline[breaklines]{latex}{$$}.`, followed by `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is those four lines, located there
- **WHEN** both run on it
- **THEN** the command keeps the location `main.tex:L2-L5`, and the script writes `main.tex:L2-L4`
