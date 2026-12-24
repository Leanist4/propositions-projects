---
name: prop-next
description: >-
  Say what the next sentence is to do, for an author writing a manuscript that has a propositions
  ledger: from the structure at the end of the draft (the current section and its role, the
  right frontier, the clauses still waiting for their head, the open commitments) and the moves
  observed after the last one, propose at most three candidates for the next proposition, each
  with what it attaches to, which commitment it advances, its relation, claim type and move, and
  one draft sentence marked as a suggestion. It writes nothing. Use whenever a user asks what
  comes next ("下一句", "下一句要寫什麼", "接下來那段要寫什麼才接得上", "已知 prop_t，prop_{t+1} 該寫什麼", "what
  next", "next sentence", "what should the next sentence do") — even if they never name this
  skill. When it is unclear whether a suggestion or a written paragraph is wanted, it is this
  skill. Not for writing the next paragraph into the draft (/propositions:prop-write), splitting
  text into propositions (/propositions:prop-extract), how the sentences of one paragraph
  relate (/propositions:prop-structure), or planning the sections and paragraphs of the paper
  (/propositions:prop-outline-draft).
allowed-tools:
  - Read
  - Bash
  - AskUserQuestion
---

# Next — what the next sentence is to do

The user is writing; say what comes next. "下一句" / "what next" means this skill. When it is
unclear whether the user wants a suggestion or a written paragraph, it is this skill: it changes
no file, and a request to write the next paragraph into the draft ("寫進稿件", "write the next
paragraph") belongs to `/propositions:prop-write`.

## Resolve scripts and paths

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md` (the scripts, `LEDGER`
and `MAIN`, and what to do when there is no ledger). When it cannot be read, stop and name the
file that is missing; do not rebuild its text.

Resolve the plugin root, then run the lines of "The scripts" in `scripts-and-paths.md` in the
same call, with this skill's own line after them:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
# here the lines of "The scripts" in scripts-and-paths.md, then:
for f in "$VALIDATOR" "$VSTRUCT" "$STATE" "$LINKS"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
```

Establish `LEDGER` and `MAIN` as `scripts-and-paths.md` says.

Each Bash call is a new shell: begin every call below with the lines that "The lines that begin
every call" of `scripts-and-paths.md` names.

If `LEDGER/_meta.json` is missing, the manuscript has no ledger: point to
`/propositions:prop-onboard`, then `/propositions:prop-extract`.

## Next

### N1 — Preconditions: structure for the text written so far

The ledger must pass the validator (as A1 of `/propositions:prop-annotate` runs it) and its sidecars must pass:

```bash
python3 "$VSTRUCT" --jsonl "$LEDGER/main.jsonl" --partial
```

If the sidecars are missing or fail, run `/propositions:prop-annotate` on the text written so far first
(with `--partial`), then come back. Fingerprint every file this skill must leave alone:

```bash
RUN=$(mktemp -d "${TMPDIR:-/tmp}/prop-next-XXXXXX") && echo "RUN=$RUN"
shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl" > "$RUN/before.sha256"
```

### N2 — State at the end of the draft

```bash
python3 "$STATE" --jsonl "$LEDGER/main.jsonl" --at end --format json
```

It gives the current section and its role, the current paragraph and its root, the last
proposition's relation, the **right frontier** (the propositions, paragraphs and sections the
next proposition can attach to), the **pending** records (clauses still waiting for their
head), the open commitments in order of urgency (announcement, hypothesis, plan, question,
aim, setup; earliest first within a kind), the future-work list, and whether the thesis has
been stated. Read the propositions on the sentence part of the frontier as well.

### N3 — Say what the next proposition owes

Report, in this order: the current section and its role; the paragraph and its root; the
right frontier; the pending records; the open commitments as the state query ranks them.
Then the default answer:

1. If records are pending, the next proposition is their head (it completes the sentence they
   open).
2. Otherwise it advances the first open commitment, unless the section's role rules it out (a
   `discussion` does not open a new hypothesis except as `future_work`; `method` does not
   interpret results).
3. It attaches to a sentence node of the frontier, or starts a new paragraph when the
   paragraph's line is finished (its head paragraph is then on the paragraph part of the
   frontier).

### N4 — Read the move hint

The link catalog shows which moves have followed the last proposition's move. Use the top-level
`position` field of the N2 output to read that move:

```bash
python3 "$LINKS" sentence --jsonl "$LEDGER/main.jsonl" --at <position> --no-text --format json
```

Then, with the `move` it reports:

```bash
python3 "$LINKS" catalog --from <move> --kind next --format json
```

Use neither `--type` nor `--label`: the counts get too small to read, and tables from other
manuscripts still help.

Add up the rows by `to`: each row of `seen` has a `to` and a `total`, and there is one row per
relation, so one move can fill several rows. The hint is up to three values with the highest
totals. A tie keeps the order in which the values first appear in the listing, and `END` counts as
a value. Report the values with their totals, and say that these are observed paths, not a rule.

`END` is not a move: it says paragraphs often end after this move, which supports a candidate that
starts a new paragraph. The hint describes what follows inside the paragraph, so it says nothing
about the move of such a candidate, and no candidate's **Does** is `END`.

The hint only informs the **Does** item below. It does not change the order of the candidates or
the rule for the first one, and it does not choose the relation, because the catalog showed no lift
for relations. A candidate's move can be outside the hint, and nothing warns about that.

Skip the hint, say why in one line and go on to N5 in exactly three cases: the proposition has no
`move`; the catalog lists no `next` path from that move; or either query exits non-zero.

### N5 — Propose at most three candidates

Each candidate states:

- **Attaches to**: the frontier node it hangs on (`#n`), or the pending records it heads, or
  "new paragraph" with the paragraph it hangs on.
- **Advances**: the commitment id it opens, keeps or moves forward, if any.
- **Joins by**: the relation to that head and the connective that would show it.
- **Is**: the expected `claim_type` (and `evidence_class` for an empirical ledger).
- **Does**: the expected `move`, a value from `catalog/vocabulary.yaml`. If no value fits, write
  `none fits` and what the proposition does; never choose a near value.
- **Sentence**: one draft sentence, marked as a suggestion.

If records are pending, the first candidate is their head. Otherwise, if an `announcement` is
open, the first candidate keeps it — or, when keeping it needs facts the draft has not stated
yet, lays those facts down and says which announcement it prepares (the worked example in
`docs/STRUCTURE.md` keeps an announcement after laying down the counts it is about). Never invent results, numbers or
citations in a draft sentence: write a placeholder such as `[result of the test]`.

### N6 — Leave every file untouched

```bash
shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl" | diff "$RUN/before.sha256" - \
  || echo "a file changed in next mode, or the first fingerprint is gone — stop and report"
```

This skill writes nothing: not the manuscript, not the ledger, not the sidecars. Adding the
chosen sentence to the manuscript is the author's act; afterwards `/propositions:prop-extract`
and `/propositions:prop-annotate` bring the ledger and sidecars up to date.

## Report

- **Next**: the state (section, role, open commitments), the move hint or why it was skipped,
  the candidates, and the fingerprint check.
