## MODIFIED Requirements

### Requirement: A guard checks the table

The repository SHALL have automated tests that fail when the data file or the document breaks one of the following: the closed keys, the two classes and their prefixes, the groups, applicability, the inventory and owners, the accounting of checks and vocabulary values, `verified_by` and `on_warning`, the entries that need an outside source, the entries the maintainer reviewed, the limit on entry ids in the document, the four outcomes, the issue numbers, the key `external_source` and the four statements that the document has to carry (why the layers E8 to E10 are gaps, what the `owner` of a gap is, how the audit's code pass runs on a manuscript without analysis code, and what that pass does not read), and what `docs/VERIFICATION.md` has to say. What else the requirements above ask of the document is not checked by the guard. A key that is present SHALL hold what the key requires: the guard SHALL refuse `applies` or `axiom` written with no value. When the file is not a mapping, or a value has a type its key does not allow, the guard SHALL report a problem that says so and SHALL NOT end in an unhandled error. The guard SHALL refuse a data file in which one mapping holds the same key twice, because a reader that keeps the last value drops the first without a message. Each failure message SHALL name the entry, value or check concerned. The guard is `tests/PropositionsKitTests/ObligationGuard.swift` and its cases are `ObligationGuardTests.swift` beside it; a change to this capability SHALL add no other test file for the guard and no script module. A change is accepted only when these cases pass; a skipped case does not count.

In the document the guard SHALL look for an entry id, an outcome, an issue number and the statement on the layers E8 to E10 as whole terms, not as parts of longer ones: `#210` does not name issue 21, `E1-E8` does not say why the layer E8 is a gap, `E100` is not the layer E10, and the word `owner` alone does not say what the `owner` of a gap is.

Each thing that the guard refuses SHALL have a name, SHALL be reported in one place, and SHALL have a case that changes the committed table or document in memory and fails when that refusal is no longer reported: the unchanged one gives no problem of that name with the case's words, and the changed one exactly one. A test SHALL compare the names with those that the cases try. Each check of the inventory, each entry that this specification pins and each key that it pins of it SHALL have a case of its own.

The guard SHALL take the vocabularies from the lists by which `propositions validate ledger` and `propositions validate structure` judge, and hold no copy of them, and SHALL read the data file with the reader of `propositions obligations`. It is written in Swift and is part of the tests of the package.

#### Scenario: The guard runs with the suite

- **WHEN** the repository's test suite runs
- **THEN** the cases of the guard run and pass on the committed data file and documents; none of them needs a package that the toolchain does not bring, and only the one that runs `validate-verification.py` on the records in `docs/READINGS.md` needs a Python of 3.10 or later: it is skipped, with that reason, where there is none

#### Scenario: The guard reads the vocabularies from their source

- **WHEN** the structure validator gains a section role
- **THEN** the guard fails until an entry names the new role or `unconstrained` lists it, without the guard itself being edited

##### Example: a table that is not a mapping

- **GIVEN** a data file that parses to nothing, to a list, or to a mapping whose `entries` is a string
- **WHEN** the guard's checks run on it
- **THEN** each returns its problems, and one of them says what is not a mapping or not a list

##### Example: a value of the wrong type

- **GIVEN** a table in which the first entry has a list as its `id`
- **WHEN** the format check runs
- **THEN** it reports a problem that names `entry 1` and says that `id` is not of the required form, and the same check reports no such problem for the unchanged table

##### Example: an issue number inside a longer one

- **GIVEN** a document that mentions `#210` and never `#21`
- **WHEN** the document check runs
- **THEN** it reports that the document does not name issue `#21`

##### Example: an entry with the same key twice

- **GIVEN** the text of a data file in which one entry has two `check:` lines
- **WHEN** the guard loads it
- **THEN** loading fails and the message names `check`

##### Example: a section role added to the structure validator

- **GIVEN** the vocabulary of `section_role` with one more value, `afterword`, that no entry names and `unconstrained` does not list
- **WHEN** the accounting check runs
- **THEN** it reports a problem that names `section_role` and `afterword`

##### Example: a refusal without a case

- **GIVEN** a refusal that is added to the guard and that no case tries
- **WHEN** the tests run
- **THEN** one of them fails and gives the name of the refusal
