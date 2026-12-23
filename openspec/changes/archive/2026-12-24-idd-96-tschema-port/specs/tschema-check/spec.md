## ADDED Requirements

### Requirement: The Swift command and the Python validator answer alike

The checks of this capability are written twice until the plugin calls the published binary: in `plugins/tschema-check/scripts/validate-tschema.py`, which the skill runs, and in the executable `tschema-check` of the Swift package (specification `citation-order`). For the same files the two SHALL print the same bytes on standard output and exit with the same code. A test SHALL run both on the same cases and compare them. The Python validator takes no new feature; a bug fixed in one is fixed in the other in the same change.

These are the differences, and the list is closed:

1. For a line that is not JSON, the Swift command says `malformed JSON` and does not add the parser's own words.
2. `NaN`, `Infinity` and an escaped surrogate that has no partner are not JSON for the Swift command.
3. A `location` and an `id` hold ASCII digits only for the Swift command, and no line end after them.
4. For a file that cannot be read, the Swift command names the path and does not add the system's own words.
5. The words of the help and of a message about a wrong argument differ, and an option of the Swift command cannot be shortened.

#### Scenario: A change to one validator

- **WHEN** a change alters what one of the two prints for a case of the test and leaves the other as it was
- **THEN** the test fails

##### Example: the two validators print the same

- **GIVEN** a record whose `id` is `x'y`, whose `source_support` is `derived` and whose `semantic_distance` is the number 3
- **WHEN** both validators run on it
- **THEN** both print `[T1] L1: id "x'y" is not a UUID v7`, `[T1] L1: source_support 'derived' not in attested/doc/inferred/unsupported` and `[T1] L1: semantic_distance 3 not in verbatim/near/far`, and exit with 1

##### Example: where the two validators differ

- **GIVEN** a record file with the lines `{oops` and `{"kind": NaN}`
- **WHEN** the Swift command runs on it
- **THEN** it prints `[T1] L1: malformed JSON` and `[T1] L2: malformed JSON`, and exits with 1

##### Example: a file that cannot be read

- **GIVEN** `--records none.jsonl`, a file that does not exist
- **WHEN** the Swift command runs
- **THEN** it prints nothing on standard output, says `✗ cannot read input: none.jsonl` on standard error, and exits with 2
