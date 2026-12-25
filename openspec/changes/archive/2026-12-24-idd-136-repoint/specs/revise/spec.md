## MODIFIED Requirements

### Requirement: A replacement may be a proposition of another ledger

A `replaced_by` item SHALL be either a string, an id of the same ledger, or an object with exactly the keys `ledger` and `id`, each a non-empty string, naming a live proposition of another ledger; `ledger` is a path relative to the directory of the ledger that holds the retirement, not absolute (schema v1.9). Ledgers written before v1.9 need no migration.

`propositions revise retire` SHALL take such a replacement written `<ledger>#<id>` after `=` (the last `#` splits the two, so an id of this ledger that holds `#` cannot be named on the command line), record it as that object, and refuse, with exit 2 and nothing written, one whose ledger cannot be read, whose id is not exactly one live line of that ledger, whose path is absolute or empty, or whose ledger is this ledger: the same path, or the same file (device and inode after symlinks are resolved, so a hard link counts, reached directly or through a symlink). `--ledger-dir <directory>` gives the directory the paths are relative to when `--jsonl` names a copy that keeps the original's file name (a copy under another name is not recognised as this ledger); without it they are relative to the ledger's own directory.

`propositions revise check` SHALL read each ledger an object names, once, and report as a problem an object whose ledger cannot be read, whose id is not exactly one live line of that ledger, or whose ledger is this ledger, and an item that is neither a string nor such an object. It takes `--ledger-dir` as `retire` does, and so does `redirect`.

Another ledger larger than 64 MiB SHALL NOT be read, since the path may lead to any file; a replacement in it is refused, or reported, as one in a ledger that is not read.

`propositions revise redirect` SHALL NOT carry a citation into another ledger, and SHALL refuse, with exit 2, an object item of a cited retirement that `check` would report (a retirement nothing cites is not judged): a citation of a retired proposition whose replacements are all in other ledgers is dropped, and the line that reports it names them; when some replacements are in this ledger, the citation follows those, and a line notes the others.

#### Scenario: A passage moved to another document

- **WHEN** a proposition is retired with a replacement in the supplement's ledger
- **THEN** the retirement records the ledger and the id, `check` finds the proposition there, and `redirect` does not cite it

##### Example: a retirement names a proposition of another ledger

- **GIVEN** the ledger of the retirement example, and `supp/supp.jsonl` holding the live proposition `s1`
- **WHEN** `revise retire --retire old=b,supp/supp.jsonl#s1 --write` runs, and then `revise check`
- **THEN** `retire` prints `retire old: replaced by b, supp/supp.jsonl#s1`, the line of `old` ends with `"replaced_by": ["b", {"ledger": "supp/supp.jsonl", "id": "s1"}]}}`, and `check` prints `1 replaced, 0 deleted, 0 without replaced_by, 0 problem(s)` and exits with 0

##### Example: another ledger that is too large

- **GIVEN** a file `supp/large.jsonl` of one byte more than 64 MiB
- **WHEN** `revise retire --retire old=supp/large.jsonl#s1` runs
- **THEN** it exits with 2 and says that `s1` `is in a ledger larger than 64 MiB, which is not read`

##### Example: a citation is not carried into another ledger

- **GIVEN** the same ledgers, `old` retired with the only replacement `supp/supp.jsonl#s1`, and `c` citing `old`
- **WHEN** `revise redirect` runs
- **THEN** it prints `drop c: old is replaced only in another ledger (supp/supp.jsonl#s1), which a citation cannot cross` and exits with 1

## ADDED Requirements

### Requirement: What replaces a retired proposition can be changed

A replacement can stop being live after the retirement was written: it is retired in turn, in this ledger or in the other one it was moved to. `propositions revise repoint --jsonl <ledger> --repoint <id>[=<id>,<id>] … [--ledger-dir <directory>] [--write]` SHALL give each named proposition, which has to be exactly one retired line of the ledger, the replacements written after `=`, in the place of its `replaced_by`; the bare id says that the passage was deleted. Every new replacement is judged as `propositions revise retire` judges one. Only `replaced_by` changes: the date, the reason and every other key of the retirement and of the line keep their values, and every other line keeps its bytes.

It SHALL print `repoint <id>: <old> -> <new>` for each retirement it changes, where a list that is not there reads `not recorded`, one that is not a list `not a list`, an empty one `deleted`, and an item that is no replacement `not an item`; and `nothing to change` when no list differs. Without `--write` it writes nothing. It exits with 0 when it wrote the ledger or there is nothing to change, with 1 for a dry run that would change it, and with 2, with nothing written, when an argument is wrong, an id does not name one retired proposition, its `retired` is not an object, a replacement is refused, or the ledger cannot be read.

A ledger SHALL NOT be expected to know which other ledgers name its propositions: `revise retire` on the ledger that received a passage gives no warning about them, and `revise check` on the ledger that gave the passage up finds the replacement that is no longer live.

When `revise retire` refuses a proposition because it replaces one that is retired already, the message SHALL name `revise repoint` as the step to do first.

#### Scenario: A replacement was retired later

- **WHEN** `revise check` reports a replacement that is no longer live, and `revise repoint` names a live one instead
- **THEN** `revise check` finds no problem, without an edit by hand

##### Example: a stale replacement is repaired

- **GIVEN** `old`, retired with the replacement `supp/supp.jsonl#s1`, and a supplement whose ledger has retired `s1` and holds `s3`
- **WHEN** `revise repoint --repoint old=supp/supp.jsonl#s3` runs, and then again with `--write`
- **THEN** both print `repoint old: supp/supp.jsonl#s1 -> supp/supp.jsonl#s3`; the first exits with 1 and writes nothing, the second exits with 0; the line of `old` differs from before in that id only, and `revise check` exits with 0

##### Example: a proposition that replaces another is retired in two steps

- **GIVEN** the ledger of the retirement example, with `old` retired and replaced by `b`
- **WHEN** `revise retire --retire b=c --write` runs, then `revise repoint --repoint old=c --write`, and then the first command again
- **THEN** the first exits with 2, writes nothing and says to `change what replaces it with revise repoint first`; the other two exit with 0, and `revise check` finds no problem

##### Example: what repoint refuses

- **GIVEN** a ledger where `old` is retired and replaced by `b`, `gone2` is retired, `a` and `b` are live, `s2` of the supplement is retired, and the `retired` of `list` is the list `[1]`

| `--repoint` | Message |
|---|---|
| `b=a` | `b is not retired; use revise retire` |
| `zz=a` | `no proposition zz` |
| `old=supp/supp.jsonl#s2` | `supp/supp.jsonl#s2, named to replace old, is retired` |
| `old=old` | `old cannot replace itself` |
| `old=gone2` | `gone2, named to replace old, is retired` |
| `list=a` | `the retired block of list is not an object; correct it by hand` |
| `old=` | `--repoint old= has an empty id after` `` `=` ``; it says to write the bare id for a deletion |
