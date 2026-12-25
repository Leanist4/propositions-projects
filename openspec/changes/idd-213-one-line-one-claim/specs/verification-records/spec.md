## MODIFIED Requirements

### Requirement: Proofread checklist conversion

`proofread-to-verification.py` SHALL read a `.proofread/<file>.md` checklist and the ledger, and SHALL emit one `method=proofread` record per checklist line of the form `- [<mark>] **P<seq>** \`<uuid>\` ... — "<text snippet>" ...`. The mapping SHALL be `[x]` or `[X]` to `supported`, `[~]` to `partial`, `[-]` to `not_attempted`; a line whose mark is `[ ]` SHALL be skipped, whatever follows the mark; any other content of the brackets, of whatever length, none and further brackets included, SHALL cause a non-zero exit naming the line and the mark, a character that cannot be printed written as `\x` and its code. The date the records get, `--checked-at`, SHALL be a date as the validator takes it; with any other value the converter exits with 2 and writes nothing. Each walked line SHALL carry a quoted text snippet after a dash (em dash, en dash or hyphen; straight or curly quotes); a walked line without one SHALL cause a non-zero exit naming the line. A line SHALL resolve only when its backticked id is a full UUID present in the ledger and that prop's `text` starts with the snippet, each run of white space, line breaks included, taken as one space in both and none at the ends. A snippet that was cut before its white space was joined SHALL match as well as one that was cut after. A line of the checklist SHALL end only at a line end of the file (LF, CR or CRLF), and not at another character that counts as white space. A line whose backticked id is shorter than a full UUID SHALL NOT be resolved by any means. The view ordinal `P<seq>` SHALL NOT be used to resolve a line. A line with more than one candidate SHALL cause a non-zero exit naming the line with no records written. A line with no candidate, or a line with only a short id prefix, SHALL do the same by default; with `--allow-unmatched` it SHALL be skipped and listed on stderr instead. `evidence_ref` SHALL be the checklist path with the line number.

#### Scenario: Clean walk becomes supported

- **WHEN** a checklist line is `- [x] **P012** \`019e2fbe-7c1a-7d3e-9b2f-4a5c6d7e8f90\` [claim] ... — "Suppose ..."` and it resolves to one ledger id
- **THEN** the output contains a record with that full `prop_id`, `method` `proofread`, `status` `supported`, and `evidence_ref` pointing at that checklist line

##### Example: marks that are no mark

- **GIVEN** a checklist whose first line has the mark `[ok]`, `[]`, `[?]`, `[xx]`, `[done by hand]`, `[[x]]` or `[x]]` and is otherwise a walked line, and whose second line is walked with `[x]`
- **WHEN** the converter runs
- **THEN** it names line 1 and its mark, writes no record, and exits with a code other than 0

##### Example: a date the converter refuses

- **GIVEN** a checklist with one walked line
- **WHEN** the converter runs with `--checked-at 2026-W01-1`, `2026-02-30` or `20260925`
- **THEN** it names the value, writes no record, and exits with 2

#### Scenario: Short prefix is never resolved

- **WHEN** a line carries only an 8-character prefix, even with a snippet equal to one ledger prop's whole text
- **THEN** the line is not resolved; the script reports that the checklist must be regenerated with full ids

#### Scenario: Ambiguous line aborts

- **WHEN** the line's full id appears on two ledger props whose texts both start with the snippet
- **THEN** the script exits non-zero, names the line, and writes no output, with or without `--allow-unmatched`

#### Scenario: Position never decides

- **WHEN** a line's snippet cannot be read, or two candidates remain and the line's `P<seq>` matches one of them
- **THEN** the script exits non-zero and writes no output; it does not pick a candidate by ordinal

#### Scenario: Rewritten text is skipped only on request

- **WHEN** a line's snippet matches no ledger prop because the text was rewritten after the checklist was generated
- **THEN** the script exits non-zero by default, and with `--allow-unmatched` skips that line, lists it on stderr, and writes the remaining records

##### Example: a line not walked yet that carries a note

- **GIVEN** a checklist whose first line begins `- [ ] [see the appendix] **P001**`, and whose second line is walked with `[x]`
- **WHEN** the converter runs
- **THEN** it exits with 0 and writes one record, for the second line

##### Example: white space in the text and on the line

- **GIVEN** a proposition whose text holds two spaces together, line breaks, a tab, a no-break space, U+2028 and a form feed, and is longer than 80 characters
- **WHEN** its walked line quotes the first 80 characters with the white space joined before the cut, joined after the cut, or with only the line breaks replaced
- **THEN** each of the three lines gives one record for that proposition, and a line whose snippet lacks one of the spaces gives none

##### Example: a character that is white space and no line end

- **GIVEN** a checklist whose first line quotes a snippet with U+2028, U+2029, a vertical tab, a form feed or U+0085 in it, and whose second line is walked
- **WHEN** the converter runs
- **THEN** it writes two records, whose `evidence_ref` end with `:L1` and `:L2`

##### Example: a line broken inside its quoted text

- **GIVEN** a walked line whose quoted text holds a line break, so that its closing quote is on the next line
- **WHEN** the converter runs, with or without `--allow-unmatched`
- **THEN** it names line 1 as a line without a quoted snippet, writes no record, and exits with 1
