## MODIFIED Requirements

### Requirement: A rewrite may retire a passage moved to another document

When a passage moves from one document to another, the rewrites SHALL be run in two steps, each still writing one document: the document that receives the passage first, so that its ledger holds the new propositions, and then the document that gives it up, whose retirements name them as `{"ledger", "id"}` replacements (the capability `revise`). `write check` on a rewrite SHALL report, as a problem, each such replacement of a proposition the rewrite retires whose ledger, read from the directory of the original ledger (not of its staged copy), cannot be read, does not hold its id as exactly one live line, or is this ledger or its staged copy; an item of such a proposition that is neither an id nor a `{"ledger", "id"}` object is a problem too, and so is a `replaced_by` of such a proposition that is not a list. A retirement already in the original ledger is not judged again, unless the rewrite changed its `replaced_by`, as `propositions revise repoint` does when the rewrite retires the proposition it named: then `write check` SHALL report as a problem a `replaced_by` that was removed or is not a list, and each item of it that does not name exactly one live proposition, of the staged ledger or of the other ledger it names. `write check` and `write commit` each read the other ledger from disk when they run, and `prepare` records nothing about it; neither writes to it.

#### Scenario: A rewrite retires what replaced an earlier proposition

- **WHEN** the rewrite retires a proposition that an earlier retirement names in its `replaced_by`
- **THEN** `revise repoint` and then `revise retire`, on the staged ledger, lead to a ledger that `write check` accepts

##### Example: a rewrite retires what replaced an earlier proposition

- **GIVEN** the rewrite fixture, whose ledger also holds `earlier`, retired and replaced by the proposition the rewrite retires
- **WHEN** `revise retire` runs on the staged ledger, then `revise repoint` with the new proposition as what replaces `earlier`, then the first command again, and then `revise check`, `write check` and `write commit`
- **THEN** the first exits with 2 and names `revise repoint`; every other command exits with 0, and the ledger holds the new proposition in the `replaced_by` of `earlier`

##### Example: an earlier retirement changed in another way

| What changed in the retirement of `earlier` | `write check` exits with 1 and reports |
|---|---|
| its date | `earlier was retired, and its retirement changed in more than replaced_by` |
| `replaced_by` is `["zz"]`, an id the ledger does not hold | `earlier is replaced by zz, which is no proposition of the ledger` |
| `replaced_by` is `["earlier"]` | `earlier is replaced by earlier, which is retired` |
| `replaced_by` is `7` | `the replaced_by of earlier is not a list` |
| `replaced_by` was removed | `the replaced_by of earlier was removed` |
| `replaced_by` is `[7]` | `the replaced_by of earlier holds a value that is neither an id nor {"ledger", "id"}` |
| `replaced_by` names `s1` of `none.jsonl`, which is not there | `earlier is replaced by none.jsonl#s1, which is in a ledger that is not there, is no regular file or cannot be opened` |

#### Scenario: The second rewrite names the propositions the first one wrote

- **WHEN** a rewrite retires a proposition with a replacement in another ledger
- **THEN** `check` looks the replacement up in that ledger

##### Example: a rewrite retires a passage moved to another document

- **GIVEN** the rewrite fixture, and `paper/supp/supp.jsonl` holding the live proposition `s1`
- **WHEN** the retired proposition of the staged ledger names `{"ledger": "../supp/supp.jsonl", "id": "s1"}` instead of the new proposition, and `write check` runs; and then it names `s9` instead
- **THEN** the first `check` exits with 0; the second reports that it `is replaced by ../supp/supp.jsonl#s9, which is no proposition of that ledger` and exits with 1

---

##### Example: a retirement whose replaced_by is not a list

- **GIVEN** the rewrite fixture
- **WHEN** the `replaced_by` of the retired proposition of the staged ledger is `"x"`, `{}`, `null` or `7`, and `write check` runs
- **THEN** it reports that the `replaced_by` of that proposition `is not a list`, and exits with 1
