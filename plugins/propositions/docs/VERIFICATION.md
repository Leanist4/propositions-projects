# Verification records

The ledger (`main.jsonl`) decomposes a manuscript into propositions. It says
what the manuscript claims, not whether a claim is true. Verdicts from methods
outside the ledger are kept in a **sidecar**, `verification.jsonl`, next to it:

```
manuscript/propositions/
├── main.jsonl           # the ledger (unchanged by this format)
├── _meta.json
└── verification.jsonl   # one verdict per line
```

The ledger works as an index, and each verification method attaches to it
without changing its schema. One proposition can carry verdicts from several
methods side by side. Nothing in `validate-propositions.py` reads this file.

## Record format

One JSON object per line.

| Field | Required | Meaning |
|---|---|---|
| `prop_id` | ✅ | The ledger `id` (full UUID) this verdict is about |
| `method` | ✅ | How it was checked — see the vocabulary below |
| `status` | ✅ | The verdict — see the vocabulary below |
| `checked_at` | ✅ | `YYYY-MM-DD` date the check ran; for a record made by a converter, the day of the conversion, and `read_at` is the day of the reading |
| `evidence_ref` | ✅ unless `not_attempted` | Where the evidence lives: a file and line, a Lean constant, a commit, a URL |
| `evidence_snapshot` | — | A short copy of the evidence (a hash, a statement) in case the reference moves |
| `tool` | — | `{"name": "...", "version": "..."}` |
| `checker` | — | Who or what ran the check |
| `notes` | — | Free text |
| `read_at` | — | `YYYY-MM-DD` date of the reading; not after `checked_at` |
| `reader` | — | `{"model": "...", "run": "..."}`: the model that read, and optionally the session or job it read in |
| `covers` | — | The ids of the checks the reading did, such as `["proofread:L1", "proofread:L2"]` |
| `inputs` | — | What was read, each `{"kind", "ref", "sha256"}` — see [Inputs](#inputs) |
| `judges` | — | `{"check": "ledger:R4", "finding": "..."}`: the warning this record judges — see [A judgement on a warning](#a-judgement-on-a-warning) |
| `supersedes` | — | The digests of the records this one replaces — see [Which verdict counts](#which-verdict-counts) |
| `concerns` | — | The ids of further propositions the verdict is about, for instance the other side of a contradiction |

The fields from `read_at` on say what a record counts for (issue #62). A record
without them stays valid. The command that checks them and the converter that
writes them are in the source of the `propositions` command-line tool at 0.9.0,
which is not released. Until the plugin pins a binary that has them, its skills
write and check records without these fields, and `validate-verification.py`
passes over the fields without a word.

```json
{"prop_id": "019e2fbe-c7f3-77a7-be41-bfde9e052faf", "method": "lean", "status": "supported", "checked_at": "2026-09-25", "evidence_ref": "proofs/lean4/Proofs/FixedPoint.lean:unique_fixed_point", "tool": {"name": "lean", "version": "4.23.0"}}
{"prop_id": "019e2fbe-c7f3-77a7-be41-bfde9e052faf", "method": "proofread", "status": "partial", "checked_at": "2026-09-20", "evidence_ref": ".proofread/main.md:L42"}
{"prop_id": "019e2fbe-c7f3-77a7-be41-bfde9e052faf", "method": "proofread", "status": "supported", "checked_at": "2026-12-26", "evidence_ref": ".proofread/main.md:L42", "read_at": "2026-12-25", "reader": {"model": "example-model-a", "run": "session-31"}, "covers": ["proofread:L1", "proofread:L2", "proofread:L3", "proofread:L4", "proofread:L5"], "inputs": [{"kind": "proposition", "ref": "019e2fbe-c7f3-77a7-be41-bfde9e052faf", "sha256": "8f434346648f6b96df89dda901c5176b10a6d83961dd3c1ac88b59b2dc327aa4"}, {"kind": "manuscript", "ref": "../main.tex", "sha256": "2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae"}], "supersedes": ["2bb44f141b9fb6161664bccdbd624606af2617421c13d7718b4b91637c5a383e"]}
```

Records are appended, not edited. Re-running a method adds a new record, and
the older one stays in the file as history.

The fields make a record comparable, not proof against forgery: whoever can
edit the manuscript's repository can write any record. What they allow is to
hold a record against the files, the reader and the run that it names.

A record names one proposition. A verdict on the whole article or on a section
has no record yet: `prop_id` is required and has to be an id of the ledger, and
a tool that reads only the earlier fields would take such a record as a verdict
on whichever proposition it named. A verdict on several propositions is one
record for each, and each names the others in `concerns`. A `supported` that says a
proposition agrees with others names them there too, and lists them in `inputs`, so
that the record goes out of date when one of them changes.

### Inputs

| `kind` | `ref` | What `sha256` is taken of |
|---|---|---|
| `proposition` | The id of the proposition the record is about, or one in its `concerns` | The proposition's row in the ledger, as below |
| `cited_proposition` | The id of a proposition it cites | The same |
| `manuscript` | The path of a file of the manuscript | The bytes of the file |
| `artifact` | The path of a model, a table, a figure or a script | The bytes of the file |
| `sidecar` | The path of `structure.json`, `discourse.jsonl` or another file beside the ledger | The bytes of the file |

A path is written from the directory that holds the ledger, whatever directory
a command runs in, and it is never absolute.

The digest of a proposition is taken of one form of its row, so that it can be
computed again: the row without the keys `location`, `notes` and
`cited_by_inferred`, written as JSON in UTF-8 with the keys of every object
sorted by code point, no white space outside strings, and only `"`, `\` and the
characters below U+0020 escaped (`\b`, `\t`, `\n`, `\f`, `\r`, and `\u00xx` for the
rest). The three keys left out are where the text stands, a note, and a list
that other propositions fill; a change of any other key, also of one that a
later schema adds, is a change of the proposition. With `jq`, where `$id` is the
full id:

```bash
jq -jcS --arg id "$id" 'select(.id == $id) | del(.location, .notes, .cited_by_inferred)' main.jsonl | shasum -a 256
```

(`jq` stops at a ledger line that begins with `//`. It also escapes U+007F and
writes a number that has an exponent in its own way, `1e2` as `1E+2`, which the
form above does not.)

The validator computes each digest again. An input that differs, or a
proposition that is no longer in the ledger, makes the record `stale`: it is
about an earlier version. A file that cannot be read shows neither.

## Vocabulary

`method`:

| Value | Meaning |
|---|---|
| `proofread` | The proofread skill's per-proposition walk, or one of its readings for the obligations table (see below) |
| `lean` | A Lean 4 formal proof checked by the kernel |
| `exact_certificate` | An exact-arithmetic certificate (rational / interval computation) |
| `cas` | A computer-algebra recomputation |
| `cross_model` | An independent re-derivation by a different model |
| `human` | A human expert's review |
| `x-` prefix | Any other method, e.g. `x-monte-carlo`, before it earns a name here |

`status`:

| Value | Meaning |
|---|---|
| `supported` | The method confirms the proposition |
| `refuted` | The method shows the proposition is false |
| `partial` | Confirmed only in part, or the check found a problem short of refutation |
| `unresolved` | The method ran and could not decide |
| `not_attempted` | Deliberately not checked by this method (no evidence needed) |

### What proofread's `supported` means

The walk of the proofread skill has two modes, and `supported` means another thing
in each. `covers` tells which.

**The derivation walk** (Mode A, `proofread:L1` to `L5`). The proposition passed
all six reading checks: the asserts faithfully decompose the text, the claim type fits, nothing cited
in the text is missing from `cites`, the cited propositions imply this one, the
evidence class is consistent, and the location is right. It checks the ledger
entry and the argument's chain. **It is not a formal proof.** A disagreement
between `proofread` and `lean` is worth reading for exactly this reason.

**The empirical walk** (Mode B, `proofread:E1` to `E10`). After the empirical
walk, `supported` means that the proposition passed the layers E1 to E10. It
agrees with the data and models it rests on: its numbers are those the artifact
gives when it is run again (E1), and the data can give them at all (E2); the figure it
cites shows what it says (E3) and is drawn from a model or data, not from numbers
typed in (E4); the comparison it states was estimated (E5), and it claims no more
than its test returned (E6); the sample is the one the model used (E7); each
variable it names plays roles that fit together across the article (E8); what it
claims of a composite group holds for each component it names (E9), in direction
and by the claim's own criterion of support; and exposures it treats as separate
are not nested or collinear (E10). The location is right as well. The walk reads
the propositions of the classes `measured`, `tested`, `descriptive` and
`not_computable`; one of any other class is marked `[-]`, which makes a
`not_attempted`. A layer with nothing to look at in a proposition that is read is
clean for it. E6, E8 and E10 are read across propositions, and the record names
only its own among its inputs, so a later change of another proposition does not
make it outdated. Its inputs therefore have to name every file of the manuscript,
with `--input manuscript=<path>` for each: without them the obligations table does
not count the record for these three layers. The walk does not say that the
ledger states the sentence rightly: that is asked by a second walk of the same
section, whose records cover L1, L2, L3 and L5.

**The readings for the obligations table** (`proofread:contradiction`,
`proofread:structure`, `proofread:profile`, `proofread:data-class` and
`proofread:interpretation`, one to a record). Each asks one thing that the walk does
not, and its status is about that thing and not about the truth of the proposition:
a `refuted` of `proofread:structure` says that a sidecar is wrong.
[`READINGS.md`](READINGS.md) says what each asks, what each status stands for, and
how the record is written by hand until a tool writes it.

A `supported` counts only for the checks in `covers`. A record without `covers`
does not say which walk produced it. How a record counts toward an article being
sound is in `docs/OBLIGATIONS.md`, "Computing the outcomes".

### Records from a source-fidelity review

The `tschema-check` plugin gives each statement a `source_support`: what an
external source gives it. Written as a verification record, it is:

| `source_support` | `status` | What the record also says |
|---|---|---|
| `attested` | `supported` | `evidence_ref` names the primary source and the place in it |
| `doc` | `supported` | `evidence_ref` names the document, and `notes` says that it is not the primary source |
| `inferred` | `partial` | `notes` says what was inferred |
| `unsupported` | `unresolved` | `notes` says which source was searched: a source that is silent does not show the statement false, so it is not `refuted` |

By [the rule below](#which-verdict-counts) a `partial` stands against its
proposition, so a claim that its source only implies is one that `not-refuted`
names until a later verdict replaces the record.

`method` is a custom value, `x-source-check`. There is no exporter, because a
claim of `tschema.jsonl` does not say which proposition it is about. Its `id` is
the claim's own, not an id of a ledger, and its `text` and `location` belong to
the checked document. Matching the two by their text would hand a verdict to
another proposition, for the reasons given under
[proofread](#proofread). Write such a record only for a claim whose proposition
you name by its full id.

## Which verdict counts

This rule is applied by `propositions validate verification` and by
`propositions obligations`, which computes the outcomes of the obligations table. Verdicts are
kept apart by proposition, by method and by reading, that is, by the set of
checks in `covers`: a derivation walk that supports a proposition does not hide
what an empirical walk found. A record with `judges` is kept apart by the warning
it judges. Within one of these:

1. A record that another one names in `supersedes` is replaced. It stays
   replaced when that other record is itself replaced or goes out of date.
2. `unresolved` and `not_attempted` are no verdicts. They do not count, and
   they replace nothing.
3. A record that is `stale` does not count.
4. Of the records without `covers`, `inputs`, `supersedes` and `judges`, only
   the latest verdict counts: the greatest `checked_at`, and on the same day the
   later line. The latest is picked before the replaced records are left out, so
   an earlier one does not come back when the latest is replaced. Nothing else
   goes by date.
5. Of the verdicts that are left the unfavourable one stands: `refuted`, then
   `partial`, then `supported`.

So a proposition that was found wrong and read again on the same text needs a
record that names the earlier one; without that the earlier one stands. When the
text was corrected in between, the earlier record is stale and need not be named
when the new one lists in its `inputs` everything that the earlier one lists,
each in its present version. When the earlier one has no `inputs`, or lists
something that the new one leaves out, such as a model, nothing shows that what
was found wrong was read again: name the earlier one. Until then `not-refuted`
does not decide about the proposition, and the validator says so with `set-aside`.

`supersedes` names a record by its digest: the SHA-256 of the whole record in the
form described under [Inputs](#inputs), with no key left out. The order of the keys
and the space between them make no difference, and a record written before this
field existed has a digest too. The validator prints it for each record that
stands against a proposition. For another one, on line 12:

```bash
sed -n 12p verification.jsonl | jq -jcS . | shasum -a 256
```

A record can replace one of the same proposition and method whose checks it
covers all, or one that has no `covers`. A record with `judges` replaces a
judgement on the same warning. Anything else is an error, and so is a digest that
no record of the file has.

A verdict that does not show what it read counts when it is unfavourable. When it
is `supported` it stands, but nothing shows it to be about the present version.

### A second reading

A `cross_model` record is a second reading of the checks it `covers`, and has to
come from another model. The validator reports one whose `reader.model` is that
of a `proofread` record on the same proposition and a shared check. Write the
identifier of the model as its API has it, such as `claude-opus-5-6`, and the
same for every record: `propositions obligations` takes two names that differ only
in letter case, spaces and marks for one model, and cannot see that two other
names are one. A
`cross_model` record that names no model cannot be compared; the report of the
run says so.

### A judgement on a warning

Some checks report a warning that a person or a second reader has to judge. The
judgement is a record with `judges`: `check` is the id of the check, as
`docs/OBLIGATIONS.md` lists them, and `finding` is the message of the finding.
`method` is who judged: `human`, or `proofread` with a second judgement of the
method `cross_model` by another model. `prop_id` is the proposition the finding is
on. When it is on something else, such as the article or a paragraph of the text,
`prop_id` is any proposition that the finding concerns, because a record has to
name one, and `inputs` name a file that was read. `supported` says that the
criterion holds although the check warned, `refuted` that the warning is right.
Such a record is no verdict on the proposition's truth, so it has no `covers`
and does not count under `records:not-refuted`.

## Validator

```bash
python3 plugins/propositions/scripts/validate-verification.py \
  --records manuscript/propositions/verification.jsonl \
  --ledger  manuscript/propositions/main.jsonl
```

| Check | Severity | Condition |
|---|---|---|
| V1 | error | Malformed JSON, not an object, or a required key missing |
| V2 | error | `prop_id` is not an `id` in the ledger |
| V3 | error | `method` or `status` outside the vocabulary |
| V4 | error | `checked_at` is not a valid `YYYY-MM-DD` date |
| V5 | error | A verdict other than `not_attempted` with no non-empty `evidence_ref` |
| V6 | warning | Same `prop_id`, `method` and `evidence_ref` recorded twice |

Exit code: `0` no errors, `1` at least one error, `2` usage or I/O error. An
empty `verification.jsonl` is valid.

`propositions validate verification`, with the same two options, is the port of
this script. It is in the source of the command-line tool at 0.9.0, which is not
released, so no skill calls it yet. On records without the newer fields it prints
the same lines, except that `not-refuted` takes the place of the disagreement
warning below. It also reports:

| Check | Severity | Condition |
|---|---|---|
| V1 | error | A newer field that is not of the form given above, or a `supersedes` that names no record it can replace |
| V2 | error | An id in `concerns` that is not in the ledger |
| V4 | error | `read_at` is not a valid date, or is after `checked_at` |
| `stale` | note | An input has changed since it was read, or cannot be read |
| `same-model` | warning | A `cross_model` record names the model of the first reading |
| `not-refuted` | warning | By [the rule above](#which-verdict-counts), a verdict of `refuted` or `partial` stands on a proposition that is not retired |
| `set-aside` | note | A verdict of `refuted` or `partial` on a proposition that is not retired no longer counts, because something it read has changed, and no verdict on the present version that lists the same `inputs` stands instead. `not-refuted` does not decide about such a proposition, unless another verdict stands against it |

A `not-refuted` line names every verdict on the proposition, so two methods that
disagree are seen in it, and then the records that stand against it with their
digests:

```
[not-refuted] 019e2fbe-…: lean=supported, proofread (derivation)=partial; against it: L2 (2bb44f14…)
```

The last four do not change the exit code. `--report <file>` also writes the
report of [`CHECK-REPORT.md`](CHECK-REPORT.md): which records or propositions each
rule examined, which gave it nothing to compare, which it skipped and why, and the
SHA-256 of every file that was read.

### Cross-method disagreement

For each proposition, each method's **latest** record counts: the greatest
`checked_at`, and on the same day the later line in the file. When one method's
latest verdict is `supported` and another's is `refuted` or `partial`, the
validator prints

```
[WARN] disagreement 019e2fbe-…: lean=supported, proofread=partial
```

Disagreements are warnings, not errors. They show which verdicts need a human
to read them. `unresolved` and `not_attempted` never count as disagreement.

The latest-record rule of this section is for this warning only, which
`validate-verification.py` prints. It lets one walk hide what another found, and
an `unresolved` hide a `refuted`; the command that replaces the script goes by
[Which verdict counts](#which-verdict-counts). Whether an entry of the obligations
table passes is not decided by this rule; see `docs/OBLIGATIONS.md`.

## Connecting a method

Any method connects the same way: write records in this format and run the
validator. The first converter ships with this plugin.

### proofread

```bash
python3 plugins/propositions/scripts/proofread-to-verification.py \
  --checklist .proofread/main.md \
  --ledger manuscript/propositions/main.jsonl \
  --checker "your name" >> manuscript/propositions/verification.jsonl
```

An empirical section has a second checklist, `.proofread/ledger/<file>.md`, for
the layers L1, L2, L3 and L5 and the location: do not convert it with this
script. Its record would carry the same `prop_id` and `method` as the one of the
empirical walk and would not say which walk it came from. Of such records only
the latest counts, so an open finding of the empirical walk would drop out. What
the second walk finds stays in the § Findings table of its checklist. The script
refuses a checklist under `.proofread/ledger/`, with exit code 2, and so does
`propositions records proofread`, described below, when nothing names the walk.
With `--reading ledger` that command writes the walk into `covers`, and
`propositions validate verification` then keeps the two walks apart;
`validate-verification.py` does not read `covers`, and takes the latest record.

Checklist marks map to `[x]` (or `[X]`) → `supported`, `[~]` → `partial`, `[-]`
→ `not_attempted`; unwalked `[ ]` lines are skipped, and any other mark aborts
the run. `evidence_ref` is the checklist path and line. `--checked-at` defaults
to today in Taipei time (UTC+8) and must be exactly `YYYY-MM-DD`, the same rule
as V4.

Identity comes only from the **full** proposition id in backticks, which the
proofread skill writes. That proposition's text must still start with the quoted
snippet (straight or curly quotes, after the dash), so a verdict made on text
that has since been rewritten is not recorded as current.

In the comparison each run of white space, line breaks included, is one space, in the
text and in the snippet. It makes no difference whether the snippet was cut before
its white space was joined or after, so a checklist written before the skill had this
rule still converts, as long as each entry is one line. An entry that a line break in the
text cut in two has no closing quote on its first line, and once walked it aborts the
run: write its two halves as one line. The opposite aborts the run too: a second entry on
a line, after a character such as U+2028 that ends no line, would give no record.

A short id prefix (older checklists) is never resolved, with or without a
matching text: UUIDv7 ids minted in one extraction batch share their leading
characters, and every content-based way of picking among them — the `P{seq}`
ordinal, the prefix plus the truncated snippet, the prefix plus the whole text —
was shown in review to hand a verdict to another proposition after the ledger
changed. Content says what a proposition says now, not which proposition the
reviewer walked. Regenerate old checklists with full ids.

- A walked line with no quoted snippet, an unknown mark, or **more than one**
  matching proposition aborts the run; nothing is written.
- A line that matches **none** (the text was rewritten, or the ledger was
  re-extracted and the proposition got a new id), or a line with only a short
  id prefix, aborts by default. With `--allow-unmatched` it
  is skipped and listed on stderr, and the rest are written. A verdict is never moved to a new id by text alone: a re-extracted
  proposition may have different asserts and cites, so re-walk it instead.

`propositions records proofread`, with the same options, is the port of this
script; it is not released either. Without further options it prints the same
records. With them it fills in the newer fields:

| Option | Field |
|---|---|
| `--reading derivation`, `empirical` or `ledger` | `covers`: L1 to L5, E1 to E10, or L1, L2, L3 and L5. The empirical walk is taken only from lines that carry its note `[E6: …]`. Also `inputs`: the proposition, and in the first and the last the propositions it cites |
| `--input manuscript=<path>`, `artifact=<path>`, `sidecar=<path>` | `inputs`: a file that was read for every proposition; repeat it for each file |
| `--artifact-root <directory>` | `inputs`: in an empirical walk, the files in the `artifacts` of each proposition, whose paths are written from that directory |
| `--read-at <date>` | `read_at` |
| `--model <name>`, `--run <id>` | `reader` |

A checklist of an empirical walk made before the walk read E8, E9 and E10 has no
`[E6: …]` notes. `--reading empirical`, or a note that says so, is refused for a
walked line without one, because its mark says nothing about those three layers:
walk the section again. Without `--reading` such a checklist converts as before,
and its records name no layer.

The digests are those of the files at the conversion. To show that they are what
was read, the checklist can carry a note, on one line, that was written when it
was made; each key is optional, and an option that says something else stops the
run:

```
<!-- proofread-record: {"reading": "derivation", "read_at": "2026-12-25", "reader": {"model": "example-model-a"}, "ledger_sha256": "…", "inputs": [{"kind": "manuscript", "ref": "../main.tex", "sha256": "…"}]} -->
```

`ledger_sha256` is the SHA-256 of the ledger's bytes. When the ledger has changed
since, the run stops, and `--read-ledger <file>` gives it the one that was read,
for instance from the git history; the records then name the propositions in the
versions that were read, and the validator says which of them are stale. Without
the note and without `--read-ledger` the command says that nothing shows which
ledger was read. `--read-ledger` says nothing about other files: a file given with
`--input` or found through `--artifact-root` is recorded with its present digest,
and unless the note lists it the command names it on standard error, because
nothing shows that it is as it was read. The files in the note's `inputs` are
recorded for every proposition, so the note cannot state the version of an
artifact that belongs to one of them only. A line marked `[-]` was not read: its
record has no `inputs`, and its `covers` says only which walk left it out. The proofread skill does
not write the note yet: it writes what it writes today until the plugin pins a
binary with this command.

### Other methods

Lean, exact certificates, CAS and cross-model re-derivation have no converter
yet; each will get its own. Until then, append records by hand or from your own
script. `evidence_ref` is only checked for presence, and each method's
converter can check that its own evidence exists (for example, that a Lean
constant is defined). A record of a method that does no reading of the proofread
walk, such as `lean`, has no `covers`; its `inputs` name the proposition whose
statement was checked.
