---
name: prop-validate
description: >-
  Check that the files of a propositions ledger are well formed, and change none of them: run, on
  the files that exist, the R1-R13 mechanical validator on the propositions JSONL side-file
  (prop↔tex subset match, cite DAG, UUID v7 uniqueness, claim_type/evidence_class enums,
  file-aware location anchoring incl. multi-file \input trees), the citation-direction check, the
  structure-sidecar validator (S1-S9), the format check of the outline files, and the
  verification-record validator (V1-V6), and report each finding. Use when the user wants to
  "validate the ledger", "check the ledger", "run the validators", "run the mechanical gate"
  before an audit or submission, or asks why the R13 location-drift WARN spiked after editing the
  tex — even if they never name this skill. Not for fixing location drift or bringing a ledger up
  to a revised manuscript (/propositions:prop-sync), splitting manuscript text into propositions
  (/propositions:prop-extract), the L4 semantic walk (/propositions:prop-proofread), or cross-doc
  drift (/propositions:prop-audit).
allowed-tools:
  - Read
  - Bash
  - AskUserQuestion
---

# Validate — every mechanical check, on the files that exist

A propositions JSONL is a structural side-file: each declarative unit of `main.tex` becomes
one atomic prop carrying `text` (verbatim), `location` (line range), `cites` (internal UUID
dependency DAG), `asserts` (atomic claims), `claim_type`, and `evidence_class`. This skill
runs the **mechanical** checks on that file and on the files beside it; extraction is its own
skill, `/propositions:prop-extract`. The semantic question "does each cited
prop actually imply this one" is the sister skill `/propositions:prop-proofread`.

Full schema contract: your ledger's own `SCHEMA.md` — the spec travels with the data, so
each manuscript carries the copy pinned to its ledger version. The copy in this plugin is only what `/propositions:prop-onboard`
copies into a new ledger.

**This skill changes no file.** It reads the ledger directory and the manuscript and reports
what each validator reports. It does not write the ledger, `_meta.json` (the validator only
reads it), the structure sidecars, the outline files or the verification records; a finding is
fixed by the skill or the edit its route names, not here.

## Resolve the bundled scripts

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md` (the scripts, and
`LEDGER` and `MAIN`) and `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/command-line-tool.md` (the
launcher and what its exit status says). When either cannot be read, stop and name the file
that is missing; do not rebuild its text.

Every validator below runs a bundled script or a command of the plugin's tool. Resolve the
plugin root, then run the lines of "The scripts" in `scripts-and-paths.md` in the same call,
with this skill's own lines after them:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
# here the lines of "The scripts" in scripts-and-paths.md, then:
VERIFY="$SCRIPTS/validate-verification.py"
for f in "$VALIDATOR" "$VSTRUCT" "$VERIFY"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
```

Then establish `LEDGER` and `MAIN` as `scripts-and-paths.md` says, and name the ledger's files.
When the request gives no path, the conventional layout is tried before asking:
`manuscript/propositions/` for `LEDGER` and `manuscript/main.tex` for `MAIN`; the report says
which paths were used. When they are not there, ask as `scripts-and-paths.md` says.

```bash
JSONL="$LEDGER/main.jsonl"
TEX="$MAIN"
META="$LEDGER/_meta.json"   # optional, schema v1.2+
```

Each Bash call is a new shell: begin every call below with `LEDGER` and `MAIN`, written out,
and then the lines of these two blocks, which use them.

This skill's own text says what it does without a ledger, in place of the stop of
`scripts-and-paths.md`: a ledger directory without `_meta.json` is still validated (the ledger
validator runs without `--meta`), and each validator whose input file is not there is reported
as not run, as the next section says.

## What runs, for which files

List the ledger directory, and run each validator, in this order, only when all of its input
files are there:

```bash
ls -1 -- "$LEDGER"
```

| Validator | Its input files |
|---|---|
| 1. the ledger validator `validate-propositions.py` | `main.jsonl` and `MAIN` |
| 2. the citation direction, `propositions cite-order` | `main.jsonl` and `MAIN` |
| 3. the structure validator `validate-structure.py` | `main.jsonl`, `structure.json` and `discourse.jsonl` |
| 4. the format check of the outline, `propositions outline check` | `outline-sections.jsonl` and `outline-paragraphs.jsonl` |
| 5. the verification validator `validate-verification.py` | `verification.jsonl` and `main.jsonl` |

A validator one of whose input files is not there is not run, and the report says
`not run: <file> absent`, naming each missing file. The other validators still run. A
validator that was not run, or that did not finish, is never reported as passed.

## The ledger validator (R1-R13)

Run the validator; it prints per-rule PASS / WARN / FAIL.

```bash
if [ -f "$META" ]; then
  python3 "$VALIDATOR" --jsonl "$JSONL" --meta "$META" --tex "$TEX"
else
  python3 "$VALIDATOR" --jsonl "$JSONL" --tex "$TEX"
fi
```

Report by exit code:

| Validator output | Action |
|------------------|--------|
| `✓ ALL VALIDATION CHECKS PASSED` (exit 0) | report PASS; this validator is done |
| `[WARN]` lines only (exit 0) | report PASS with N informational warnings — list them |
| `[FAIL]` line (exit 1) | report FAIL; surface the failing rule + offending prop IDs, then triage below |
| crash / exit 2 | tool error — show stderr |

### Citation direction (`order:cites`)

After the validator, run the citation-direction check. It is a command of the `propositions`
command-line tool, which the plugin's session-start hook fetches on macOS (a signed release,
checked against the SHA-256 and the signing team pinned in `hooks/cli.lock`). `run-cli.sh` runs
that binary only when it is the pinned one, and otherwise prints `propositions: NOT RUN` with the
reason and exits 3. The pinned binary can be missing on another system, when the session that
would have fetched it started without a network, or when the plugin was loaded without its hooks;
once it is installed, none of these keeps the check from running. The two paths are written as
`--jsonl=` and `--tex=` so that a path is never read as an option.

```bash
bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}" cite-order --jsonl="$JSONL" --tex="$TEX"
```

Only exit 0 means that the citation direction was checked.

| Result | Action |
|--------|--------|
| exit 0, no warning | report that no forward citation is left to judge, with the counts the command printed |
| exit 0, warnings | list them. A warning does not fail the validation: a roadmap or a promissory note may point forward, and so may the abstract; the author judges each one |
| exit 0, a `[warn]` line on standard error | show that line too: `structure.json` could not be used to tell the abstract's citations apart |
| exit 1 | the check is incomplete: show what it could not read, and report the citation direction as **not checked** |
| exit 3 (`NOT RUN`) | report the citation direction as **not checked**, with the reason printed |
| exit 2, or any other result (the command could not start, or was stopped) | report the citation direction as **not checked**, and show what was printed |

### R1-R13 coverage (the validator's contract)

| Rule | Invariant |
|------|-----------|
| R1 | `prop.text` ⊆ `main.tex` (normalize-aware substring match) |
| R1.5 | every top-level section has ≥1 prop (informational coverage WARN) |
| R2 | every `cites` UUID resolves to an existing prop |
| R3 | cite graph is a DAG — no cycles + orphan detection (structural leaves exempt) |
| R4 | mechanical-contradiction patterns (boundary-axiom + Track A/B) |
| R7 | every `id` is canonical UUID v7 (RFC 9562 §5.7; schema v1.2+) |
| R8 | `id` unique across the file |
| R9 | `containing_block` env boundaries match `location` line ranges |
| R10 | `connective` / `reference` claim_types have empty `asserts` |
| R11 | `evidence_class` in the 5-element canonical enum (schema v1.2+) |
| R12 | `claim_type` in the 12-element canonical enum (schema v1.2+) |
| R13 | single-line `location` anchors to the text's actual starting line |

`R3` being a DAG is structural, not logical: a valid DAG is not the same as "each edge is a
real implication" — that needs the L4 walk in `/propositions:prop-proofread`.

### Triage a FAIL → fix route

| Finding | Likely cause | Route |
|---------|--------------|-------|
| R1 fail (text drift) | wording changed in main.tex — update `prop.text` verbatim | inline edit (sync rule scenario 1) |
| R1 PASS but R13 stale | line shift only — run the location refresh of `/propositions:prop-sync` | refresh script |
| R2 dangling | a cited UUID was deleted — strip the dead cite | inline edit (scenario 4) |
| R3 cycle | circular dependency in a newly added prop | escalate — structural error |
| R4 pattern | boundary-axiom contradiction | escalate to an `audit-finding` issue |
| R7 / R8 / R10-R12 | schema violation | re-extract the affected section (`/propositions:prop-extract`) |

## The structure validator (S1-S9)

The article-structure sidecars, `structure.json` and `discourse.jsonl` beside the ledger, are
checked by `validate-structure.py`:

```bash
python3 "$VSTRUCT" --jsonl "$LEDGER/main.jsonl"        # add --partial for a draft
```

Add `--partial` only when the manuscript is unfinished, and say so in the report. The check
without `--partial` asks whether the finished article has kept what it promised. Exit 1 is a
finding about the article, for example a commitment that was never discharged: it goes into
the report. An S8 warning means the ledger lacks a `cites` entry; report it so that the ledger
is fixed (`/propositions:prop-extract` or a ledger edit).

| Exit | What it says (the script's own exit codes) |
|---|---|
| 0 | no rule fails (warnings and information allowed): report PASS, and list the warnings |
| 1 | at least one rule fails: report each failing rule with its position |
| 2 | an input file is missing, unreadable or not valid JSON, `structure_version` is not `"2.0"` (version 1.0 sidecars are converted by `migrate-structure-v2.py`, which this skill does not run), or moves or types are present and the vocabulary cannot be loaded: show what it printed, and report the structure sidecars as **not checked** |

## The format check of the outline

The outline is three files in the directory that holds the ledger (`docs/OUTLINE.md`):
`outline-sections.jsonl`, `outline-paragraphs.jsonl` and `outline-approvals.jsonl`; the check
runs without the approvals file. It reads `outline-choices.jsonl` too when the outline has one, from
version 0.9.0 of the tool on. `propositions outline check` reports
what can be decided from the files alone: lines that are not JSON objects, keys written
twice, required keys and their types, ids, the order of the paragraph records, parent and uses,
and the shape of locators. It does not resolve a locator and does not judge a sentence.

It is a command of the same tool, run through the same launcher as the citation direction. Its
one argument is the directory, written after `--` so that a directory whose name starts with a
hyphen is not read as an option.

```bash
bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}" outline check -- "$LEDGER"
```

Only exit 0 means that the outline files were checked and hold no finding.

| Result | Action |
|--------|--------|
| exit 0 (nothing to report) | report that the outline files pass the format check |
| exit 1 | list every finding it printed; this skill does not correct the outline files |
| exit 2 | a file is missing or an argument is wrong: show what it printed, and report the outline as **not checked** |
| exit 3 (`NOT RUN`) | report the outline as **not checked**, with the reason printed |
| any other result (the command could not start, or was stopped) | report the outline as **not checked**, and show what was printed |

## The verification records (V1-V6)

Verdicts of external methods (proofread, Lean, exact certificates, CAS, cross-model
re-derivation, human review) live in `verification.jsonl` next to the ledger
(`docs/VERIFICATION.md`). They are checked by `validate-verification.py` against the ledger's
ids:

```bash
python3 "$VERIFY" --records "$LEDGER/verification.jsonl" --ledger "$JSONL"
```

| Check | Severity | Condition |
|---|---|---|
| V1 | error | Malformed JSON, not an object, or a required key missing |
| V2 | error | `prop_id` is not an `id` in the ledger |
| V3 | error | `method` or `status` outside the vocabulary |
| V4 | error | `checked_at` is not a valid `YYYY-MM-DD` date |
| V5 | error | A verdict other than `not_attempted` with no non-empty `evidence_ref` |
| V6 | warning | Same `prop_id`, `method` and `evidence_ref` recorded twice |

| Result | Action |
|--------|--------|
| exit 0, `✓ ALL VERIFICATION CHECKS PASSED` | report PASS; list every `[V6]` line and every `[WARN] disagreement` line as a warning |
| exit 1, `=== N ERROR(s) ===` | report FAIL; list each error line with its rule and line number |
| exit 2, `✗ cannot read input` | tool error — show stderr, and report the verification records as **not checked** |

A disagreement (one method's latest verdict `supported`, another's `refuted` or `partial`) is a
warning, not an error: it shows which verdicts need a human to read them. An empty
`verification.jsonl` is valid.

## The report

Report the five validators in the order they ran, each with its result as the validator
reports it: PASS with its warnings, or the failing rules with the offending ids or lines,
**not checked** with the reason, or `not run: <file> absent`.

## Exit codes (all scripts)

- `0` — all PASS (the validation may include informational WARN)
- `1` — at least one rule FAILed
- `2` — usage / IO error (missing file, bad args)

## Cross-link

- `/propositions:prop-extract` — turn a paragraph / section / theorem into propositions
- `/propositions:prop-sync` — refresh drifted locations, and bring the ledger up to a revised manuscript
- `/propositions:prop-proofread` — the L4 semantic walk (does each cited prop *imply* this one)
- `/propositions:prop-audit` — cross-artifact drift (R1-R4) across tex / jsonl / code / bib
- Rule [`../../rules/manuscript-jsonl-sync.md`](../../rules/manuscript-jsonl-sync.md) — per-commit sync discipline that prevents most R1/R13 drift
- Extraction discipline [`../../docs/EXTRACTION-PROMPT.md`](../../docs/EXTRACTION-PROMPT.md) · schema contract = the ledger's own `SCHEMA.md`
