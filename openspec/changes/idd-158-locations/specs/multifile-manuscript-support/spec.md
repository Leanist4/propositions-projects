## MODIFIED Requirements

### Requirement: Input-tree resolution from the main file

The validator and the location-refresh script SHALL resolve the manuscript's file set by recursively parsing `\input{...}` and `\include{...}` from the main file (appending the `.tex` extension when omitted), up to a nesting depth of 3, ignoring occurrences on commented lines.

An occurrence inside a verbatim-like environment (`verbatim`, `Verbatim`, `BVerbatim`, `lstlisting`, `minted`, `comment`, `filecontents`, each with or without a star) SHALL be ignored too. A `%` starts a comment only outside such an environment, a marker inside a comment starts no environment, an environment ends only at its own `\end`, and the text before and after an environment on the same line SHALL be read. What `\verb`, `\Verb`, `\lstinline` and `\mintinline` (after its language) quote between their delimiters, or, except for `\verb`, in braces, and the braced argument of `\url`, `\path`, `\nolinkurl` and `\href`, is text where it closes on its line, and so is the command or the character after `\string`: a command, a marker or a `%` there counts for nothing. In the Swift commands so are the two after `\let`, the name and, after an optional `=`, the meaning, because `\let` gives a meaning and carries nothing out; the names of all these commands and environments are those of the one list that the capability `location-refresh` states. The word after a line break (`\\input{a}`) is no command. An import macro that is not followed (`\subfile`, `\import`, `\subimport`, the last two with or without a star) is named in a warning, and the other includes on its line are followed. The check of which sections a proposition covers SHALL read the lines by the same rules.

The Swift commands SHALL give the same tree for every case of `tests/fixtures/input-tree-cases.json`, which the tests of both read.

The known limits are these: an `\input` inside a macro definition or a conditional is followed; a marker inside a macro definition starts an environment, which hides the rest of the file when its `\end` never comes; and the text after `\end{comment}` on the same line is read, although the package `comment` wants that command on a line of its own. The Swift commands share all of them. The two readers differ in four cases: `\let\read=\input{a}` includes `a.tex` here, and there nothing, as in LaTeX; `\\end{verbatim}` inside its environment ends it here, as in LaTeX, and does not end it there; `\input{}` with no name is passed over here and stops the command there; and a form feed or another character at which only Python ends a line ends one here only.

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
