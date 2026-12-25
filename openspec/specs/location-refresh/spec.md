# location-refresh Specification

## Purpose

How `refresh-prop-locations.py`, which `propositions:prop-sync` runs to refresh the locations that drifted, decides which lines a proposition's refreshed `location` covers.

## Requirements

### Requirement: A refreshed location covers the proposition's own delimiter lines

When `refresh-prop-locations.py` locates a proposition whose text begins or ends with a line that normalizes to nothing on its own (a lone `\[`, `\]`, `$$`, `\begin{equation}`, `\end{equation*}`, `\end{align*}` and the like), the written location SHALL include the manuscript line that holds that delimiter.

The windowed locator gives every place where the normalized text of the proposition stands in the normalized manuscript, also one that overlaps another; it compares the printed text, in which such a delimiter is nothing. Around each place the script SHALL compare the delimiters: those the proposition has before its first and after its last printed character, with those that stand in the manuscript between the text and the next printed character on each side, both from the text outwards. The place holds the whole text when every delimiter of the proposition is there, in its order, and its lines then run from the line of the outermost of them, or of the text where the proposition has none, to the last, and are not more than `MAX_SPAN`. A delimiter that is not there, or that does the other thing, is not looked for further out: the lines are then those of the printed text. A line that is not of the text is never added, whatever the stored location covers.

The comparison SHALL follow the normalization. It makes no difference whether a display is written with `\[…\]`, `$$…$$`, `equation`, `align` or `gather`, with or without `*`, nor which of the other environments that the normalization drops stands there (`itemize`, `enumerate`, `center`, `tabular`, `lemma`, `theorem`, `proof`, `abstract`, `document`, `cases`), nor whether it has an optional argument, which stands right after the name and holds no `]`. White space before the name's brace (`\begin {equation}`) makes none either. Comments, every `\label{…}` (braces in its argument and white space before it allowed), white space, line breaks, `\item`, `\noindent`, `\quad`, `\qquad`, `\,`, `\;`, `\!`, `\:`, `&`, `\\` and `$` between the text and a delimiter make none, and a display between the text and an environment may be on one side only. An `\item` or another of these commands with which the proposition itself begins or ends is covered when it is the next one in the manuscript. The comparison leaves out these differences, which do count: a display where the other has an environment, or neither; and an empty line between the text and a display, which TeX does not allow in one, unless the proposition has it too. Within the printed text the normalization alone decides: a `\label{…}` between two printed parts of the text, or `x = 1.` for `x=1.`, is a difference to it, so such a proposition is not found, and the script says so, leaves its location as it was and exits with 1.

Of several places the script SHALL take one that holds the whole text before one that does not, and among those the one whose first line is nearest the first line of the stored location, the first of them when two are equally near or when nothing is stored. When the nearest place does not hold the whole text and the one that does starts `MAX_SPAN` lines or more from it, the script SHALL take the nearest: its lines are then those of the printed text, as at a place whose delimiters were changed.

Whether a delimiter is real is read from one left-to-right pass over the manuscript file, as TeX reads it: text from an unescaped `%` to the end of the line is a comment; `\\`, `\$` and `\%` are control symbols, and a `\` at the end of a line does not take the line end, which still counts toward a blank line; spaces after a control word, a single line end with the spaces after it unless the next line is blank, and comments, each with its line end under the same condition, are skipped before its argument, except that after `\verb`, `\url`, `\path` and `\nolinkurl` a `%` is a character, as TeX and the packages `url` and `hyperref` read it there; the arguments of `\verb` and `\lstinline` (for `\lstinline` after an optional `[…]` argument, which ends at the first `]` on its line outside braces; up to the next copy of the delimiter on that line, or a braced argument), of `\url`, `\path` and `\nolinkurl` (a braced argument, or up to the next copy of another delimiter on that line), the first braced argument of `\href` (after an optional `[…]`), and the body of a verbatim-like environment (`verbatim`, `Verbatim`, `BVerbatim`, `lstlisting`, `minted`, `comment`, `filecontents`, each with or without `*`, up to its exact `\end{…}`, on the same line or a later one) and the token after `\string` (a control sequence or one character, after the white space and the comments TeX skips there; of a `\` at the end of a line the `\` alone; when an empty line follows, the `\par` that TeX makes of it, so that this line ends no math mode) are literal text, as are the two tokens of `\let`, the name and, after an optional `=`, the meaning, which are not carried out (a `\string` or a delimiter that is the argument of another command, such as `\ifx` or `\meaning`, is read as if it were carried out), and a braced argument ends at its matching `}`, escaped `\{` and `\}` not counting; outside them a `$` opens inline math unless the next character is `$`, which opens a display, a `$` in inline math closes it, a `$$` in a display closes it, a `$` inside `\[…\]` or `\(…\)` does not change the mode, in math mode the braced argument of `\text`, `\mbox`, `\hbox`, `\fbox`, `\makebox`, `\framebox`, `\parbox`, `\textrm`, `\textit`, `\textbf`, `\textsf`, `\texttt`, `\textnormal`, `\textup`, `\textsc`, `\textsl`, `\textmd`, `\intertext` or `\shortintertext` (after the optional `[…]` arguments of `\makebox`, `\framebox` and `\parbox`, and the width of `\parbox`, a braced one or a length such as `\linewidth`, with the comments in them left out, and none that does not close before an empty line) is text that is read by these same rules from text mode on, so that its delimiters are live and its comments are comments, and the mode around it returns at its closing brace, whatever is open inside; and a blank line ends any math mode, inside a box that of the box. These are the only literal commands and environments. A delimiter of the manuscript counts only when it is live in that pass: a control sequence starts at it, or, for `$$`, a display opens there (before the text) or closes there (after it). A `$$` before the printed text of a proposition is one that opens, and one after it is one that closes.

The line reporting an update SHALL show the stored location before the update, as it was, and the location after it.

#### Scenario: A proposition ending in a display-math block

- **WHEN** a proposition's text ends with a `\]` line and the manuscript has that line right after the content
- **THEN** the refreshed location ends on the `\]` line

##### Example: the closing delimiter line is kept

- **GIVEN** a `main.tex` whose lines 4 to 8 are `Let`, `\[`, ` x=1,`, ` \qquad y=2.` and `\]`, and a proposition whose text is those five lines and whose location is `main.tex:L4-L8`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L4-L8`, and the run reports 0 updated

##### Example: the opening delimiter line is kept

- **GIVEN** a `main.tex` whose lines 1 to 5 are `Before.`, `\[`, ` a=b.`, `\]` and `After.`, and a proposition whose text is `\[`, ` a=b.`, `\]` and whose location is `L1`
- **WHEN** the script runs on it
- **THEN** the location becomes `main.tex:L2-L4`, and the stderr line reads `L1 → main.tex:L2-L4`

##### Example: text without the delimiter lines keeps its span

- **GIVEN** the existing display-math case: a proposition whose text, on one line, joins the content of lines 3 to 7 around a `\[ … \]` block, without the delimiter lines themselves
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L3-L7`

##### Example: a neighbouring display delimiter is not taken

- **GIVEN** a `main.tex` whose lines are `$$`, `a`, `$$`, `b`, `After.`, and a proposition whose text is `$$`, `b`, `$$` (the display around `b` was removed from the manuscript)
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L4`, not a span that starts on line 3

##### Example: a paragraph is not widened into the next one

- **GIVEN** a `main.tex` whose lines are `We have b.`, an empty line, `\[` and `\]`, and a proposition whose text is `We have b.` and `\]`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1`

##### Example: other closing lines are kept

- **GIVEN** a display of two lines between `\begin{equation}` and a closing line that is `\end{equation}`, `\end{equation*}` or `\end{align*}` (with the matching opening line), on lines 2 to 5, and a proposition whose text is those four lines
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L2-L5`

##### Example: a display that ends in two silent lines

- **GIVEN** a `main.tex` whose lines are `Before.`, `\[`, `\begin{cases}`, ` x=1, & y`, `\end{cases}`, `\]`, `After.`, and a proposition whose text is lines 2 to 6
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L2-L6`

##### Example: a proposition that starts partway through a line

- **GIVEN** a `main.tex` whose lines are `Some text. Let`, `\[`, ` x=1.`, `\]` and `After.`, and a proposition whose text is `Let`, `\[`, ` x=1.`, `\]` and whose location is `main.tex:L1-L4`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L1-L4`, and the run reports 0 updated

##### Example: a closing line that carries more text

- **GIVEN** a `main.tex` whose lines are `A. Let`, `\[`, `x=1.` and `\] Then B.`, and a proposition whose text is `Let`, `\[`, `x=1.`, `\]`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L4`

##### Example: a closing line with a trailing comment

- **GIVEN** the manuscript of the previous Example with its last line `\] % end`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L4`

##### Example: a blank line the text does not contain is not crossed

- **GIVEN** a `main.tex` whose lines are `We have b.`, an empty line, `$$` and `After.`, and a proposition whose text is `We have b.` and `$$`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1`

##### Example: a delimiter inside a comment is not taken

- **GIVEN** a `main.tex` whose lines are `\[`, `% the opening delimiter is \[`, `x=1.` and `\]`, and a proposition whose text is `\[`, `x=1.`, `\]`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L4`: it starts on the real delimiter, not on the comment line

##### Example: a delimiter that closes other text is not taken

- **GIVEN** a `main.tex` whose lines are `First $$a$$`, `b` and `$$`, and a proposition whose text is `$$`, `b`, `$$` and whose location is `L2`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L2`

##### Example: a repeated closing line does not cut the span short

- **GIVEN** a `main.tex` whose lines are `\begin{equation}`, `x=1.`, `\end{equation}`, `\begin{equation}` and `\end{equation}`, and a proposition whose text is those five lines
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L5`

##### Example: a lone $$ keeps its role

- **GIVEN** a `main.tex` whose lines are `$$`, `a`, `$$`, `b`, `$$`, `c`, `$$`, and a proposition whose text is `$$`, `b`, `$$` (the display around `b` was removed from the manuscript) and whose location is `L1`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L4`, not `main.tex:L3-L5`, whose first line closes the `a` display

##### Example: a comment that mentions the delimiter does not block

- **GIVEN** a `main.tex` whose lines are `A. Let`, `\[`, `x=1.` and `\] % see \]`, and a proposition whose text is `Let`, `\[`, `x=1.`, `\]`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L4`

##### Example: a line break with an optional argument is not a delimiter

- **GIVEN** a `main.tex` whose lines are `a\\[2pt] \[`, `x=1.` and `\]`, and a proposition whose text is `\[`, `x=1.`, `\]` and whose location is `L1`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L3`

##### Example: a delimiter line with a trailing comment keeps its side

- **GIVEN** a `main.tex` whose lines are `Before.`, `\[ % start`, `x=1.`, `\]` and `After.`, and a proposition whose text is lines 2 to 4 and whose location is `main.tex:L2-L4`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L2-L4`, and the run reports 0 updated

##### Example: a $$ in verbatim text does not change the count

- **GIVEN** a manuscript that has a `$$` inside `\verb!$$!`, inside a `verbatim` environment, or inside `\url{http://x/$$}` before a display `Let`, `$$`, `x=1.`, `$$`, and a proposition whose text is those four lines with its stored location on them
- **WHEN** the script runs on it
- **THEN** the location is unchanged, and the run reports 0 updated

##### Example: a second display on the closing line does not block

- **GIVEN** a `main.tex` whose lines are `A. Let`, `\[`, `x=1.` and `\] Then \[ y=2. \]`, and a proposition whose text is `Let`, `\[`, `x=1.`, `\]`
- **WHEN** the script runs on it
- **THEN** the location is `main.tex:L1-L4`

##### Example: a delimiter in a \verb argument does not start a verbatim block

- **GIVEN** a `main.tex` whose lines are `Use \verb!\begin{verbatim}! here.`, a blank line, `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is the last four lines with location `main.tex:L3-L6`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L3-L6`, and the run reports 0 updated

##### Example: a percent sign in a URL is not a comment

- **GIVEN** a `main.tex` whose lines are `See \url{http://x/a%20b} \[`, `x=1.` and `\]`, and a proposition whose text is `\[`, `x=1.`, `\]` with location `main.tex:L1-L3`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L1-L3`, and the run reports 0 updated

##### Example: literal text of other commands and one-line environments does not change the count

- **GIVEN** a manuscript whose first line is one of `Use \lstinline!$$! here.`, `Use \lstinline[language=C]{$$} here.`, `Use \verb{$$} here.`, `See \path|x$$y|.`, `See \href{http://x/$$}{t}.`, `See \href{http://x/{y}$$}{t}.`, `See \href {http://x/$$}{t}.`, `See \href[page=2]{http://x/$$}{t}.`, the two lines `See \url` and `{http://x/a$$b}.`, the two lines `\href` and `{http://x/$$}{l}`, `See \url|http://x/$$|.`, `\begin{verbatim} $$ \end{verbatim}`, `\begin {verbatim} $$ \end{verbatim}`, or the two lines `\begin{verbatim}` and `\end{verbatimExtra} $$` followed later by `\end{verbatim}`, then `Let`, `$$`, `x=1.`, `$$` on the next lines, and a proposition whose text is those four lines with its stored location on them
- **WHEN** the script runs on it
- **THEN** the location is unchanged, and the run reports 0 updated

##### Example: adjacent inline formulas are not a display delimiter

- **GIVEN** a `main.tex` whose lines are `Inline $p$$q$ here.`, `$$`, `a`, `$$`, `b`, `$$`, `c`, `$$`, and a proposition whose text is `$$`, `b`, `$$` with location `main.tex:L5`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L5`

##### Example: a backslash at the end of a line does not keep math mode open

- **GIVEN** a `main.tex` whose lines are `Text $p\`, a blank line, `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is the last four lines with location `main.tex:L3-L6`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L3-L6`, and the run reports 0 updated

##### Example: an optional argument of \lstinline is not its delimiter

- **GIVEN** a `main.tex` whose lines are `Code \lstinline[language=C]{x} and $$`, `a`, `$$`, `b`, `$$`, `c`, `$$`, and a proposition whose text is `$$`, `b`, `$$` with location `main.tex:L4`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L4`

##### Example: a bracket inside braces does not end the options of \lstinline

- **GIVEN** a `main.tex` whose lines are `Code \lstinline[alsoletter={]}]!x! and $$`, `a`, `$$`, `b`, `$$`, `c`, `$$`, and a proposition whose text is `$$`, `b`, `$$` with location `main.tex:L4`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L4`

##### Example: two inline formulas in a text box do not close a display

- **GIVEN** a `main.tex` whose lines are `$$ \text{$a$$b$} $$`, `Let`, `$$`, `x=1.`, `$$`, and a proposition whose text is the last four lines with location `main.tex:L2-L5`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L2-L5`, and the run reports 0 updated

##### Example: the text differs from the manuscript only in what is not printed

- **GIVEN** a manuscript whose lines are `Before.`, `% start`, the lines given, `% end` and `After.`

| Lines of the manuscript | Text of the proposition |
|---|---|
| `\[`, `x=1,`, `% note`, `y=2.`, `\]` | the same without the comment line |
| `\begin{equation}`, `\label{eq}`, `x=1.`, `\end{equation}` | the same without the label line |
| `\begin{equation}\label{eq}`, `x=1.`, `\end{equation}` | the same without the label |
| `Let`, `\[`, ` x =  1,`, ` y=2.`, `\]` | the same with ` x = 1,` |
| `\begin{theorem}`, an empty line, `x =  1.`, an empty line, `\end{theorem}` | the same with `x = 1.` |
| `Let`, `\[`, ` x=1,`, ` \qquad y=2.`, `\]` | `Let \[ x=1, \qquad y=2. \]` on one line |
| `So \[`, `x=1.`, `\] and then` | `\[ x=1. \]` on one line |

- **WHEN** the script runs on it with a stored location that covers exactly those lines, one line of them, a line more on each side, or the lines two above them
- **THEN** the location is that of all the lines given

##### Example: a line that is not of the text is not covered

- **GIVEN** a proposition with the stored location given

| Lines of the manuscript | Text of the proposition | Stored | Location |
|---|---|---|---|
| `\[`, `x=1,`, `% note`, `y=2.`, `\]`, `\[` | `\[`, `x=1,`, `y=2.`, `\]` | `L1-L6` | `L1-L5` |
| `\begin{itemize}`, `\item a`, `\begin{itemize}`, `\item b`, `\end{itemize}`, `\end{itemize}` | `\begin{itemize}`, `\item b`, `\end{itemize}` | `L3-L6` | `L3-L5` |
| `Let`, `\[`, ` x =  1.`, `\]` | `Let`, `\[`, ` x = 1.` | `L1-L4` | `L1-L3` |
| `x =  1.`, an empty line, `\]` | `x = 1.`, `\]` | `L1-L3` | `L1` |
| `x =  1.`, `Other.`, `\]` | `x = 1.`, `\]` | `L1-L3` | `L1` |
| `\[ x =  1.`, `% \]` | `\[ x = 1.`, `\]` | `L1-L2` | `L1` |
| `$$`, `a`, `$$`, `b =  1`, `$$` | `$$`, `b = 1`, `$$` | `L3-L5` | `L4` |

- **WHEN** the script runs on it
- **THEN** the location becomes the one given

##### Example: a difference that the normalization ignores

- **GIVEN** a manuscript whose lines are `Before.`, the lines given and `After.`

| Lines of the manuscript | Text of the proposition |
|---|---|
| `\begin{equation*}`, `x=1.`, `\end{equation*}` | the same with `equation` |
| `$$`, `x=1.`, `$$` | `\[`, `x=1.`, `\]` |
| `\begin{align*}`, `x &= 1 \\`, `y &= 2`, `\end{align*}` | `\[`, `x = 1`, `y = 2`, `\]` |
| `\begin{theorem}[Of Foo]`, `x=1.`, `\end{theorem}` | the same without the optional argument |
| `\begin{lemma}`, `x=1.`, `\end{lemma}` | the same with `theorem` |
| `\begin{theorem}`, `\[`, `x=1.`, `\]`, `\end{theorem}` | the same without the display, and the other way round |
| `\[`, `x=1, \qquad y=2.`, `\]` | the same without `\qquad` |
| `\[`, `\alpha =1.`, `\]` | the same with `α` |
| `\begin{itemize}`, `\item a`, an empty line, `\item b`, `\end{itemize}` | the same without the empty line |
| `\begin{itemize}`, `\item a b`, `\end{itemize}` | the same without `\item` |
| `\item`, `a  b` | `\item a b` |
| `So x=1. \[ x=1.`, `\]` | `\[`, `x=1.`, `\]` |
| `\begin{equation}\label{e{a}}`, `x=1.`, `\end{equation}` | the same without the label |
| `\begin{equation}\label {eq}`, `x=1.`, `\label`, `{e2}\end{equation}` | the same without the labels |

- **WHEN** the script runs on it with a stored location that covers exactly those lines, or the second of them
- **THEN** the location is that of all the lines given

##### Example: of several places the nearest that holds the whole text is taken

- **GIVEN** a proposition `E` whose text is `\begin{equation}`, `x=1.`, `\end{equation}`, and one, `F`, whose text is `x=1.`

| Lines of the manuscript | Proposition | Stored | Location |
|---|---|---|---|
| `We take x=1.`, then `E` | `E` | `L2-L4` or `L1` | `L2-L4` |
| `E`, then `E` with a line `\label{b}` after its first | `E` | `L4-L7` | `L4-L7` |
| the same | `E` | `L1-L3` | `L1-L3` |
| `x=1.`, `E`, `y`, `E` | `x=1.`, then `E` | `L1-L4` | `L1-L4` |
| `We take x=1.`, `Then`, `x=1.` | `E` | `L3` | `L3` |
| `We take x=1.`, then `E` | `F` | `L1` | `L1` |
| `We take x=1.`, then `E` | `F` | `L3` | `L3` |
| `We take x=1.`, 60 other lines, then `E` | `E` | `L1` | `L1` |
| `\begin{equation}\tag{A}`, `x=1.`, `\end{equation}`, 60 other lines, then `E` | `E` | `L1-L3` | `L2` |

- **WHEN** the script runs on it
- **THEN** the location is the one given

##### Example: a delimiter that is not there is not looked for elsewhere

- **GIVEN** a proposition with the stored location given

| Lines of the manuscript | Text of the proposition | Stored | Location |
|---|---|---|---|
| `Let $x=1.$ be` | `\[`, `x=1.`, `\]` | `L1` | `L1` |
| `\begin{theorem}`, `x=1.`, `\end{theorem}` | `\begin{equation}`, `x=1.`, `\end{equation}` | `L1-L3` | `L2` |
| `\[`, `x=1.`, `Then` | `\[`, `x=1.`, `\]` | `L1-L3` | `L2` |
| `\begin{theorem}`, `Now`, `x=1.`, `\end{theorem}` | `\begin{theorem}`, `x=1.`, `\end{theorem}` | `L1-L4` | `L3` |
| `x =  1.`, `$$`, `y`, `$$` | `x = 1.`, `$$` | `L1` | `L1` |
| `$$`, `a`, `$$`, `b =  1`, `$$`, `c`, `$$` | `$$`, `b = 1` | `L4` | `L4` |

- **WHEN** the script runs on it
- **THEN** the location is the one given

##### Example: a difference within the printed text is refused

- **GIVEN** a manuscript whose lines are `Let`, `\begin{equation}\label{e}`, `x=1.` and `\end{equation}`, and a proposition whose text is the same without the label; or `\[`, `x = 1.` and `\]`, and `\[`, `x=1.` and `\]`; each located at all the lines
- **WHEN** the script runs on it
- **THEN** it says that the text is not in the manuscript, leaves the location as it was and exits with 1

##### Example: a delimiter after \string is not one

- **GIVEN** a manuscript whose lines are `\[`, a line that is `\string\[`, `x=1.` and `\]`, and a proposition whose text is `\[`, `x=1.`, `\]`
- **WHEN** the script runs on it
- **THEN** the location is that of the line `x=1.` alone: the `\[` right before it is typeset, and the display opens on line 1; so it is when `\string` ends its line and the `\[` stands on the next one, also with several comments in between

##### Example: a dollar after \string does not change the count

- **GIVEN** a manuscript whose lines are `Type \string$ here.`, `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is lines 2 to 5, located there
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L2-L5`

##### Example: a line end after \string still counts toward a blank line

- **GIVEN** a manuscript that begins with ``Print \char`$ and \string\``, with `Text $p \string % c` and `\`, or with `Text $p \string\`, followed by an empty line and the lines `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is those four lines, located there
- **WHEN** the script runs on it
- **THEN** the location stays as it was: the empty line ends the math mode that the `$` seems to open

##### Example: an empty line after \string is its token

- **GIVEN** a manuscript that begins with `Text $p \string`, an empty line and `$ and`, with `Text $p \string% c`, a line of two spaces and `$ and`, or with `Text $p \string`, two empty lines and `and`, followed by the lines `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is those four lines, located there
- **WHEN** the script runs on it
- **THEN** the location stays as it was: the first empty line does not end the formula, the second does

##### Example: \string takes one token

- **GIVEN** a manuscript whose first line is `Type \string\begin{verbatim} here.` or `Type \string$$a$ here.`, followed by the same four lines, and the same proposition, located there
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L2-L5`: no verbatim text begins, and the second `$` opens an inline formula

##### Example: the tokens of \let are not carried out

- **GIVEN** a manuscript whose first line is `\let\quotecs=\string`, `\let\quotecs\string`, `\global\let \quotecs = \string`, `\let\open=\[`, `\let\dollar=$`, `\let\dollar$` or `\let\commands=\verb`, followed by the lines `\[`, `x=1.` and `\]`, or by `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is the lines after the first, located there
- **WHEN** the script runs on it
- **THEN** the location stays as it was

##### Example: \nolinkurl is read as \url is

- **GIVEN** a manuscript that begins with `$$`, `\hbox{\nolinkurl{a%b}}` and `$$`, or with `See \nolinkurl{a%b}.`, or the same with the argument `{x$$y}` or `|a%b|`, followed by the lines `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is those four lines, located there
- **WHEN** the script runs on it
- **THEN** the location stays as it was

##### Example: the mode in a text box and the mode around it

- **GIVEN** the same proposition after one of these beginnings: `A $\parbox{9cm}{a`, an empty line and `b}$ B.`; `$$ \parbox{9cm}{a $p`, an empty line and `b $q$} $$`; `$$ \hbox{a $p} $$`; `A $\hbox{a \(p}$ B.`; `$$ \fbox{{a $\hbox{b}$} $e$$f$} $$`; `$$ \parbox\linewidth% c` and `{$a$$b$} $$`
- **WHEN** the script runs on it
- **THEN** the location stays as it was

##### Example: a comment in a text box is a comment

- **GIVEN** a manuscript that begins with `Where $\text{a % {` and `b}$ holds.`, with `$$ \text{a % }` and `$b$$c$} $$`, with `$$ \parbox{2cm % }` and `}{$a$$b$} $$`, or with `$$ \makebox[2cm % ]` and `]{$a$$b$} $$`, or with a line `$$ \hbox{\url{http://x/a%20b}} $$`, whose `%` is no comment, followed by the lines `Let`, `$$`, `x=1.` and `$$`, and a proposition whose text is those four lines, located there
- **WHEN** the script runs on it
- **THEN** the location stays as it was

##### Example: a comment between a control word and its argument is skipped

- **GIVEN** the same proposition after one of these beginnings: `\begin%` and `{verbatim} $$ \end{verbatim}`; `See \href% note` and `  {http://x/$$}{x}.`; `$$ \text%` and `{$a$$b$} $$`; `$$ \parbox% a`, `[t]% b`, `{2cm}% c` and `{$a$$b$} $$`; `See \lstinline% c` and `!$$! here.`; `\begin% one`, `% two` and `{verbatim} $$ \end{verbatim}`
- **WHEN** the script runs on it
- **THEN** the location stays as it was

##### Example: a percent sign after a literal command is a character

- **GIVEN** a manuscript whose lines are `See \verb%x% \[`, `x=1.` and `\]`, or the same with `\url` or `\path`, and a proposition whose text is `\[`, `x=1.`, `\]`, located at `main.tex:L1-L3`
- **WHEN** the script runs on it
- **THEN** the location stays as it was: the second `%` closes the argument, and the `\[` after it opens the display

##### Example: a comment before a blank line is not skipped

- **GIVEN** a manuscript whose lines are `\begin% c`, an empty line, `{verbatim}`, an empty line, `Let`, `\[`, `x=1.` and `\]`, and a proposition whose text is the last four, located there
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L5-L8`: `{verbatim}` is not the argument of `\begin`

##### Example: a delimiter inside a text box is live

- **GIVEN** a manuscript whose lines are `\[ \parbox{9cm}{`, `We have`, `\begin{align*}`, `x &= 1`, `\end{align*}` and `} \]`, or a display `\[` or `$$` in a `\parbox` in the same way, followed by `Let`, `$$`, `x=1.` and `$$`; one proposition whose text is the lines inside the box and one whose text is the last four, each located at its lines
- **WHEN** the script runs on each
- **THEN** both locations stay as they were

##### Example: formulas in any text box do not close a display

- **GIVEN** the same proposition after a line `$$ \fbox{$a$$b$} $$`, or the same with `\makebox`, `\makebox[2cm][l]`, `\framebox[2cm]`, `\parbox{2cm}`, `\parbox[t][3cm][c]{2cm}`, `\parbox\linewidth`, `\textup`, `\textsc`, `\textsl`, `\textmd` or `\shortintertext`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L2-L5`

##### Example: a braced \verb argument ends at its brace

- **GIVEN** a `main.tex` whose lines are `Use \verb{x} \[`, `x=1.` and `\]`, and a proposition whose text is `\[`, `x=1.`, `\]` with location `main.tex:L1-L3`
- **WHEN** the script runs on it
- **THEN** the location stays `main.tex:L1-L3`, and the run reports 0 updated

---

<!-- @trace
source: idd-110-delimiter-lines
updated: 2026-11-27
code:
  - .claude-plugin/marketplace.json
  - plugins/propositions/.claude-plugin/plugin.json
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix1
updated: 2026-11-27
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix2
updated: 2026-11-27
code:
  - .claude-plugin/marketplace.json
  - plugins/propositions/scripts/refresh-prop-locations.py
  - plugins/propositions/.claude-plugin/plugin.json
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix3
updated: 2026-11-27
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix4
updated: 2026-11-27
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix5
updated: 2026-11-28
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix6
updated: 2026-11-28
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix7
updated: 2026-11-28
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-110-fix8
updated: 2026-11-28
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->

<!-- @trace
source: idd-248-250-252-delimiters
updated: 2026-12-25
code:
  - plugins/propositions/scripts/refresh-prop-locations.py
tests:
  - tests/test_refresh_prop_locations.py
-->
