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
| `checked_at` | ✅ | `YYYY-MM-DD` date the check ran |
| `evidence_ref` | ✅ unless `not_attempted` | Where the evidence lives: a file and line, a Lean constant, a commit, a URL |
| `evidence_snapshot` | — | A short copy of the evidence (a hash, a statement) in case the reference moves |
| `tool` | — | `{"name": "...", "version": "..."}` |
| `checker` | — | Who or what ran the check |
| `notes` | — | Free text |

```json
{"prop_id": "019e2fbe-c7f3-77a7-be41-bfde9e052faf", "method": "lean", "status": "supported", "checked_at": "2026-09-25", "evidence_ref": "proofs/lean4/Proofs/FixedPoint.lean:unique_fixed_point", "tool": {"name": "lean", "version": "4.23.0"}}
{"prop_id": "019e2fbe-c7f3-77a7-be41-bfde9e052faf", "method": "proofread", "status": "partial", "checked_at": "2026-09-20", "evidence_ref": ".proofread/main.md:L42"}
```

Records are appended, not edited. Re-running a method adds a new record, and
the older one stays in the file as history.

## Vocabulary

`method`:

| Value | Meaning |
|---|---|
| `proofread` | The proofread skill's per-proposition reading (see below) |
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

A proofread `supported` means the proposition passed all six reading checks:
the asserts faithfully decompose the text, the claim type fits, nothing cited
in the text is missing from `cites`, the cited propositions imply this one, the
evidence class is consistent, and the location is right. It checks the ledger
entry and the argument's chain. **It is not a formal proof.** A disagreement
between `proofread` and `lean` is worth reading for exactly this reason.

That describes the derivation walk of the proofread skill. A record does not
say which walk produced it. How a record counts toward an article being sound
is not settled yet: `docs/OBLIGATIONS.md` says why no record can make an entry
pass today and which issues own what is missing.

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

The latest-record rule of this section is for this warning only. Whether an
entry of the obligations table passes is not decided by this rule; see
`docs/OBLIGATIONS.md`.

## Connecting a method

Any method connects the same way: write records in this format and run the
validator. `proofread` has a converter that ships with this plugin; the other
methods share one recipe, below.

### proofread

```bash
python3 plugins/propositions/scripts/proofread-to-verification.py \
  --checklist .proofread/main.md \
  --ledger manuscript/propositions/main.jsonl \
  --checker "your name" >> manuscript/propositions/verification.jsonl
```

Checklist marks map to `[x]` (or `[X]`) → `supported`, `[~]` → `partial`, `[-]`
→ `not_attempted`; unwalked `[ ]` lines are skipped, and any other mark aborts
the run. `evidence_ref` is the checklist path and line. `--checked-at` defaults
to today in Taipei time (UTC+8) and must be exactly `YYYY-MM-DD`, the same rule
as V4.

Identity comes only from the **full** proposition id in backticks, which the
proofread skill writes. That proposition's text must still start with the quoted
snippet (straight or curly quotes, after the dash), so a verdict made on text
that has since been rewritten is not recorded as current.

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

### Other methods

`lean`, `exact_certificate`, `cas`, `cross_model` and `human` have no checklist
to convert: what each one produces is a verdict on propositions you name. Write
the verdicts of one run in a tab-separated file, one proposition per line:

| Column | Content |
|---|---|
| 1 | the **full** proposition id, copied from the ledger |
| 2 | the status, by the rules of the method below |
| 3 | `evidence_ref` (may be empty only for `not_attempted`) |
| 4 | notes (optional) |

Save it as UTF-8 and turn it into records. The five settings of the first line
hold for the whole file; `CHECKED_AT` is the day the check ran. `VALIDATOR` is
the path of `validate-verification.py` in this plugin. The command needs `jq`.

```bash
METHOD=lean TOOL=lean VERSION=4.23.0 CHECKER='your name' CHECKED_AT=2026-12-21
VERDICTS=verdicts.tsv
RECORDS=manuscript/propositions/verification.jsonl
LEDGER=manuscript/propositions/main.jsonl
VALIDATOR=plugins/propositions/scripts/validate-verification.py
STAGE=$(mktemp -d) &&
iconv -f UTF-8 -t UTF-8 "$VERDICTS" > "$STAGE/verdicts.tsv" &&
jq -Rnac --arg method "$METHOD" --arg tool "$TOOL" --arg version "$VERSION" \
  --arg checker "$CHECKER" --arg date "$CHECKED_AT" '
  [ inputs | rtrimstr("\r") | select(. != "") | . as $line | split("\t")
    | if (length < 3 or length > 4) then error("not 3 or 4 columns: \($line | @json)")
      elif (.[0] | test("^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$") | not) then error("not a full proposition id: \($line | @json)")
      elif (.[2] == "" and .[1] != "not_attempted") then error("a verdict with no evidence: \($line | @json)")
      elif (.[1] == "not_attempted" and (.[3] // "") == "") then error("not_attempted with no reason: \($line | @json)")
      else {prop_id: .[0], method: $method, status: .[1], checked_at: $date}
        + (if .[2] == "" then {} else {evidence_ref: .[2]} end)
        + {tool: {name: $tool, version: $version}, checker: $checker}
        + (if (.[3] // "") == "" then {} else {notes: .[3]} end)
      end ] | if length == 0 then error("no verdicts") else .[] end
' "$STAGE/verdicts.tsv" > "$STAGE/new.jsonl" &&
[ ! -L "$RECORDS" ] &&
if [ -e "$RECORDS" ]; then cat "$RECORDS"; fi > "$STAGE/old.jsonl" &&
{ [ -z "$(tail -c 1 "$STAGE/old.jsonl")" ] || echo; cat "$STAGE/new.jsonl"; } > "$STAGE/add.jsonl" &&
cat "$STAGE/old.jsonl" "$STAGE/add.jsonl" > "$STAGE/all.jsonl" &&
python3 "$VALIDATOR" --records "$STAGE/all.jsonl" --ledger "$LEDGER" &&
if [ -e "$RECORDS" ] || [ -s "$STAGE/old.jsonl" ]; then cmp "$STAGE/old.jsonl" "$RECORDS"; fi &&
cat "$STAGE/add.jsonl" >> "$RECORDS" &&
rm -r "$STAGE" || { echo "stopped; the copies are in $STAGE" >&2; false; }
```

One bad line stops the whole file and nothing is written: a verdict on the
wrong proposition is worse than a missing one. The records are validated in a
copy, so an unknown id or status is also refused before `verification.jsonl`
changes. A sidecar that is a symbolic link is refused, because it may belong to
another manuscript.

Do not write the sidecar from anywhere else while the command runs. It compares
the file with its copy just before it appends, but it takes no lock. When the
command stops, it prints the folder with its copies; if the append itself failed
(a full disk), `old.jsonl` there is the sidecar as it was. For `human`, `TOOL`
can be `none` and `VERSION` empty.

Four rules hold for every method:

- **Identity comes from the full id.** Whoever ran the check says which
  proposition it was about. Never match a verdict to a proposition by its text,
  its position or a short id prefix, for the reasons given under `proofread`.
- **The verdict is on the proposition as the manuscript states it.** When the
  thing that was checked is narrower (an extra assumption, a special case, one
  of two assertions), the status is `partial`, and the notes say what is missing.
- **A failed check is not a refutation.** `refuted` needs something that shows
  the proposition as a whole false: one side of an "or" that fails, or a gap in
  a proof, does not. A run that ended without an answer is `unresolved`.
- **`not_attempted` is a decision, not a gap.** Use it when whoever ran the
  check says that this proposition was left out on purpose, and put the reason
  in the notes. A proposition nobody considered gets no line.

In the tables below, read the rows from the top: the first one that fits gives
the status.

#### lean

Keep the pairs of proposition id and Lean constant yourself; a similar name is
not evidence that the constant states the proposition. For each constant, build
the project and read `#print axioms <constant>`.

| Status | When |
|---|---|
| `unresolved` | `sorryAx` is listed, the constant does not build, or it proves the negation from an axiom other than `propext`, `Classical.choice` and `Quot.sound` |
| `refuted` | the constant proves the negation of the proposition |
| `partial` | the statement is weaker or has an extra hypothesis, or an axiom other than those three is listed; the notes say which |
| `supported` | the statement says what the proposition says |

The axiom that `native_decide` adds is one of the others. Its name depends on the
Lean version (`Lean.ofReduceBool`, or `<constant>._native.native_decide.ax_…`),
so go by the three names in the first row, not by a name to look for.

`evidence_ref` is the file and the constant with its namespace, such as
`proofs/lean4/Proofs/FixedPoint.lean:FixedPoint.unique_fixed_point`. Lean checks
the proof. That the statement says what the proposition says is a reading, so
put who compared them in `CHECKER`.

#### exact_certificate

The computation uses rationals, or intervals whose ends are rounded outward,
from the input to the comparison. A floating-point run without such bounds is
another method (`x-…`).

| Status | When |
|---|---|
| `refuted` | what is decided makes the proposition false |
| `supported` | what is decided makes the proposition true, over the whole claimed range; an enclosure `[1, 2]` decides `x ≥ 1`, although it touches the bound |
| `partial` | only some of its assertions are decided, or only part of the claimed range |
| `unresolved` | nothing is decided, or the run did not finish |

`evidence_ref` is the certificate or the saved output, not only the script.

#### cas

| Status | When |
|---|---|
| `refuted` | an exact evaluation at a point the proposition covers contradicts it, or an exact decision procedure proves its negation |
| `supported` | the computation settles the proposition symbolically, under assumptions no stronger than its own: the difference of the two sides reduces to zero, or an exact decision procedure proves the inequality |
| `partial` | it does so only under stronger assumptions, or for some of the assertions; the notes give the assumptions |
| `unresolved` | neither happened, or the two sides only agree numerically |

`evidence_ref` is the script or notebook and the line of the check.

#### cross_model

Give another model the proposition and the propositions it cites, and not the
manuscript's own proof or any earlier verdict: a model that sees them reviews an
argument instead of deriving one.

| Status | When |
|---|---|
| `refuted` | it gave a counterexample, and the counterexample was checked |
| `supported` | it derived the whole proposition from what it was given, and the derivation was read |
| `partial` | it derived some of the assertions, or needed a premise the proposition does not cite; the notes say which |
| `unresolved` | anything else: it did not finish, its derivation has a gap, or its counterexample fails |

`evidence_ref` is the saved reply. `TOOL` and `VERSION` are the model.

#### human

The reviewer knows the subject of the propositions; the author checking their
own text is `proofread`. Record only the propositions the reviewer spoke about. Silence about a
proposition gets no line; a reviewer who says "I did not check this one" gives
`not_attempted`.

| Status | When |
|---|---|
| `supported` | the reviewer says it is right |
| `refuted` | the reviewer says the proposition is false, and says why |
| `partial` | the reviewer accepts it with a correction or a condition, or objects to its proof and not to the proposition |
| `unresolved` | the reviewer read it and could not decide, or calls it false without saying why |

`evidence_ref` is where the reviewer wrote it: a file, a dated note, a review
report. `CHECKER` is the reviewer.
