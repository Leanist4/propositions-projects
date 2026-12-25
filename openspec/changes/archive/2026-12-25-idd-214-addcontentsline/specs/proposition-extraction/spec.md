## MODIFIED Requirements

### Requirement: Coverage exclusions are a closed set and are reported

The coverage check SHALL exclude exactly these seven kinds of structure and no others: (1) text from an unescaped `%` to the end of its line; (2) `\label{...}`; (3) the sectioning commands `\section`, `\subsection`, `\subsubsection` and `\paragraph`, including starred forms, together with their braced titles; (4) `\begin{...}` and `\end{...}` markers, including an immediately following bracketed optional argument; (5) the full content of `table`, `table*`, `figure` and `figure*` environments; (6) `\addcontentsline` together with its three braced arguments; (7) a step heading of a proof: a line inside a `proof` environment that holds, apart from a comment, only `\emph{...}` or `\textit{...}`, whose text ends in a period or a colon, and which begins a paragraph: the line before it, lines that hold only a comment left out, is empty or holds only the `\begin{proof}` with its optional argument and a `\label{...}`. An `\addcontentsline` with fewer than three braced arguments, or with one that never closes, SHALL NOT be excluded. Text that follows a sectioning title or an `\addcontentsline` on the same line SHALL be checked. Every excluded float SHALL be listed in the output with its environment name and line range, and every excluded step heading as `step heading` with its line and its text.

#### Scenario: Heading followed by prose on the same line

- **WHEN** line 30 reads `\subsubsection{Participants}There were 40 students in this study.` and no proposition covers it
- **THEN** the uncovered run reported for line 30 contains "There were 40 students in this study" and does not contain "Participants"

#### Scenario: Float is excluded and listed

- **WHEN** the range contains a `table` environment on lines 50 through 70
- **THEN** no uncovered run is reported inside lines 50 through 70, and the output lists `table` with lines 50 through 70 as excluded

#### Scenario: Table of contents entry is excluded

- **WHEN** line 40 reads `\addcontentsline{toc}{section}{Proofs}The effect was small.` and no proposition covers it
- **THEN** the uncovered run reported for line 40 contains "The effect was small" and does not contain "Proofs"

#### Scenario: Step heading of a proof

- **WHEN** line 60, after an empty line inside a `proof` environment, reads `\emph{Linearization before normalization.}` and no proposition covers it
- **THEN** no uncovered run is reported for line 60, and the output lists `step heading` with line 60 as excluded

#### Scenario: Emphasis that is not a step heading

- **WHEN** a line holds only `\emph{admissible.}` and the line before it is text, the end of a display or the beginning of another environment, also with a comment line in between, or stands outside a `proof` environment
- **THEN** it is reported as uncovered
