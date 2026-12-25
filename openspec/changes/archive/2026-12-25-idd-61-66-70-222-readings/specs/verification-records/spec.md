## MODIFIED Requirements

### Requirement: A record says what it counts for

A record MAY have these further fields. A record without them stays valid, and `validate-verification.py` passes over them.

- `read_at`: the date of the reading, `YYYY-MM-DD`, not after `checked_at`. For a record that a converter makes, `checked_at` is the day of the conversion.
- `reader`: an object with `model`, a non-empty string, and optionally `run`, a non-empty string that names the session or the job.
- `covers`: a non-empty list of check ids, each once: the checks the reading did. A check id has the form `<source>:<name>`; one whose source is `proofread` is a layer of the proofread walk or one of the readings of the specification `obligation-readings`, which a record covers one at a time. The derivation walk and the empirical walk are told apart by it.
- `inputs`: a non-empty list of objects with `kind`, `ref` and `sha256`, no two with the same `kind` and `ref`. `kind` is `proposition` (`ref` is `prop_id` or an id in `concerns`), `cited_proposition`, `manuscript`, `artifact` or `sidecar`. For the last three `ref` is a path from the directory that holds the ledger, never absolute, and `sha256` that of the bytes of the file.
- `judges`: an object with `check`, a check id, and `finding`, a non-empty string: the warning that this record judges. A record with `judges` has no `covers`.
- `supersedes`: a non-empty list of record digests: the records this one replaces.
- `concerns`: a non-empty list of further proposition ids the verdict is about, without `prop_id`.

The digest of a JSON object SHALL be the SHA-256 of its canonical form in UTF-8: the keys of every object sorted by code point, a key written twice once with its last value, no white space outside strings, numbers as they are written, and in strings only `"`, `\` and the characters below U+0020 escaped (`\b`, `\t`, `\n`, `\f`, `\r`, `\u00xx`). The digest of a proposition is that of its row in the ledger without the keys `location`, `notes` and `cited_by_inferred`, which hold where the text stands, a note, and a list that other propositions fill. The digest of a record is that of the whole record, so a record written before these fields existed has one too.

The fields make a record comparable with the files, the reader and the run it names. They are no proof against forgery. A record is about one proposition: a verdict on an article or a section has no record, because `prop_id` is required and names a proposition of the ledger, and a reader of the earlier format would attach such a verdict to the proposition it names.

#### Scenario: Two walks of one proposition

- **WHEN** a proposition has a `proofread` record that covers `proofread:L1` to `proofread:L5` and one that covers `proofread:E1` to `proofread:E7`
- **THEN** each says which walk it comes from, and both are valid

##### Example: a check that no reading does

- **GIVEN** records that cover `proofread:contradiction`, `proofread:structure`, `proofread:interpretation`, `proofread:profile` and `proofread:data-class`, and one that covers `proofread:mood`
- **WHEN** `propositions validate verification` runs
- **THEN** it reports V1 for the last only, and the checks it accepts from the source `proofread` are those that the obligations table names

##### Example: the records of a reading, written by hand

- **GIVEN** the records that `docs/READINGS.md` shows, with all the fields
- **WHEN** `validate-verification.py` and `propositions validate verification` run on them
- **THEN** both exit with 0 and report none of V1 to V6

##### Example: the digest of a proposition

- **GIVEN** a ledger row whose keys stand in any order, with text outside ASCII, control characters, nested objects and the keys `location` and `notes`
- **WHEN** its digest is computed by the command and, from this description, by a program in another language
- **THEN** the two are the same, and they do not change with `location` or `notes`

##### Example: the digest of a proposition with standard tools

- **GIVEN** the `jq` command line that `docs/VERIFICATION.md` gives
- **WHEN** it runs on a ledger
- **THEN** the SHA-256 of what it prints is the digest of the proposition
