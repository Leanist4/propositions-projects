## MODIFIED Requirements

### Requirement: Input-tree resolution from the main file

The validator and the location-refresh script SHALL resolve the manuscript's file set by recursively parsing `\input{...}` and `\include{...}` from the main file (appending the `.tex` extension when omitted), up to a nesting depth of 3, ignoring occurrences on commented lines.

An occurrence inside a verbatim-like environment (`verbatim`, `Verbatim`, `lstlisting`, `comment`, `filecontents`, each with or without a star) SHALL be ignored too. A `%` starts a comment only outside such an environment, a marker inside a comment starts no environment, an environment ends only at its own `\end`, and the text before and after an environment on the same line SHALL be read. The check of which sections a proposition covers SHALL read the lines by the same rules.

Two limits are known: an `\input` inside a macro definition, a conditional or `\verb` is taken for a real one, and an environment with another name (`minted`) is read as text. The Swift commands know `\verb` and `minted` and share the first limit for definitions and conditionals.

#### Scenario: one-level input tree

- **WHEN** the main file contains `\input{parts/part1-intro}` through `\input{parts/part4-discussion}`
- **THEN** the resolved file set contains the main file plus the four part files, and R1 matches prop text against the union of these files

##### Example: environment markers and the inputs after them

- **GIVEN** a main file, and beside it a file `a.tex` and no file `gone.tex`

| Lines of the main file | `a.tex` is in the tree |
|---|---|
| `%\begin{comment}`, `\input{a}`, `%\end{comment}` | yes |
| `%\begin{verbatim}`, `\input{a}` | yes |
| `\begin{verbatim}x\end{verbatim}`, `\input{a}` | yes |
| `\begin{comment}ignored\end{comment}\input{a}` | yes |
| `\input{a}\begin{comment}`, `\input{gone}`, `\end{comment}` | yes |
| `\begin{verbatim}`, `50% \end{verbatim}`, `\input{a}` | yes |
| `\begin{verbatim}`, `\end{comment}`, `\input{gone}`, `\end{verbatim}`, `\input{a}` | yes |
| `\begin{comment}`, `\input{gone}`, `\end{comment}` | no |

#### Scenario: missing input target

- **WHEN** the main file references `\input{parts/part5-missing}` and no such file exists
- **THEN** validation aborts with an error naming the missing path and the referencing file and line

#### Scenario: circular input

- **WHEN** file A inputs file B and file B inputs file A
- **THEN** resolution aborts with a cycle report instead of looping or silently truncating
