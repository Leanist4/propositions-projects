## MODIFIED Requirements

### Requirement: Evidence containment in the external source

For every claim record without a T1 finding whose `source_locator` has a `path`, the validator SHALL report T4 (error) when `evidence` is not a substring of that source file under the same normalization. When the source file ends in `.srt`, timing lines and the digits-only cue number directly above each timing line SHALL be removed before matching, so evidence spanning two cues matches while a spoken number on its own subtitle line is kept. Paths SHALL resolve relative to the `tschema.jsonl` file; an absolute `path`, a `path` containing `..`, or one that resolves outside that directory SHALL be rejected (T1 for the first two, T4 for the last). A missing, non-regular, or over-50-MB source file, a `path` that leads into a loop of symbolic links, and a `path` that holds a NUL character, SHALL be reported as T4. A claim naming a source `path` with no `evidence` SHALL be reported as T4, and `evidence` shorter than 4 characters after normalization SHALL be reported as T4. When `source_locator` has no `path`, T4 SHALL NOT apply and the claim SHALL be counted as not machine-checked in the summary.

#### Scenario: Quote spans two subtitle cues

- **WHEN** a claim's `evidence` runs from the end of one `.srt` cue into the next and `source_locator.path` points at that file
- **THEN** the validator reports no T4 finding

#### Scenario: Fabricated quote

- **WHEN** a claim's `evidence` does not occur in the source file
- **THEN** the validator reports T4 and exits 1

#### Scenario: Unverifiable source is reported, not passed silently

- **WHEN** an `attested` claim has a `source_locator` without `path`
- **THEN** the summary counts it under "not machine-checked" for its source type

#### Scenario: A loop of symbolic links

- **WHEN** a `path` names a symbolic link that leads back to itself
- **THEN** the validator reports T4 and exits with 1

#### Scenario: A path the system would cut short

- **WHEN** a `path` holds a NUL character after the name of a file that exists
- **THEN** the validator reports T4 and does not read that file

##### Example: a path with a NUL character

- **GIVEN** a claim whose `path` is `sources/meeting.srt`, a NUL character and `.none`, and the file `sources/meeting.srt`, which holds the claim's evidence
- **WHEN** the validator runs
- **THEN** it reports T4 and exits with 1

---

### Requirement: The Swift command and the Python validator answer alike

The checks of this capability are written twice until the plugin calls the published binary: in `plugins/tschema-check/scripts/validate-tschema.py`, which the skill runs, and in the executable `tschema-check` of the Swift package (specification `citation-order`). For the same files the two SHALL print the same bytes on standard output and exit with the same code. A test SHALL run both on the same cases and compare them. The Python validator takes no new feature; a bug fixed in one is fixed in the other in the same change.

These are the differences, and the list is closed:

1. For a line that is not JSON, the Swift command says `malformed JSON` and does not add the parser's own words.
2. `NaN`, `Infinity` and an escaped surrogate that has no partner are not JSON for the Swift command.
3. A `location` and an `id` hold ASCII digits only for the Swift command, and no line end after them. A number in a `location` may have any count of digits; the Python validator stops with a traceback at more than 4,300, there and in any other number of a record.
4. For a file that cannot be read, the Swift command names the path and does not add the system's own words.
5. The words of the help and of a message about a wrong argument differ, and an option of the Swift command cannot be shortened. `--version` and `--help` are answered only when they are the whole command line; beside another argument the Swift command exits with 2.
6. A value nested more than 512 deep, or a number whose exponent has more than 15 digits, is not JSON for the Swift command.
7. Each follows the version of Unicode it was built with, so a character added to Unicode later than one of them can be normalized, or written in a message, in two ways.
8. On a disk that ignores the case of letters, the Swift command takes a path in the case the disk has, and the Python validator in the case that is written. When one of the two, `--records` or a symbolic link that names the records' directory (as an absolute link does), writes that directory in another case than the disk has, and the other does not write it in the same way, the Swift command reads the source and the Python validator reports T4.
9. An argument that begins with `-` and is a negative number, as in `--document -5`, or holds a space, is the name of a file for the Python validator; the Swift command exits with 2. Both take `--document=-5`. A trailing `--` after the two files changes nothing for the Swift command; the Python validator exits with 2.
10. A source behind a chain of more symbolic links than the system follows is T4 for the Swift command; the Python validator, which follows the links one by one, reads it.

#### Scenario: A change to one validator

- **WHEN** a change alters what one of the two prints for a case of the test and leaves the other as it was
- **THEN** the test fails

##### Example: the two validators print the same

- **GIVEN** a record whose `id` is `x'y`, whose `source_support` is `derived` and whose `semantic_distance` is the number 3
- **WHEN** both validators run on it
- **THEN** both print `[T1] L1: id "x'y" is not a UUID v7`, `[T1] L1: source_support 'derived' not in attested/doc/inferred/unsupported` and `[T1] L1: semantic_distance 3 not in verbatim/near/far`, and exit with 1

##### Example: a document read from a pipe

- **GIVEN** a record file whose one claim holds, and its checked document written to a named pipe
- **WHEN** the Swift command runs with the pipe as `--document`
- **THEN** the last line is `✓ NO ERRORS — 1 of 1 claim(s) checked against their source`, and it exits with 0

##### Example: where the two validators differ

- **GIVEN** a record file with the lines `{oops` and `{"kind": NaN}`
- **WHEN** the Swift command runs on it
- **THEN** it prints `[T1] L1: malformed JSON` and `[T1] L2: malformed JSON`, and exits with 1

##### Example: a file that cannot be read

- **GIVEN** `--records none.jsonl`, a file that does not exist
- **WHEN** the Swift command runs
- **THEN** it prints nothing on standard output, says `✗ cannot read input: none.jsonl` on standard error, and exits with 2

##### Example: arguments the two validators read differently

- **GIVEN** a directory with a record file `tschema.jsonl` whose one claim holds, and its checked document under the names `minutes.md`, `-5` and `-a b`

| Arguments after `--records tschema.jsonl` | Exit code of the Swift command | Exit code of the Python validator |
|---|---|---|
| `--document -5` | 2 | 0 |
| `--document "-a b"` | 2 | 0 |
| `--document=-5` | 0 | 0 |
| `--document minutes.md --` | 0 | 2 |
