---
name: prop-sync
description: >-
  Bring a propositions ledger up to a manuscript that changed: refresh the locations that drifted
  after lines were added or removed in the tex (refresh-prop-locations.py, dry-run gated), or,
  after a revision, run the revise commands of the plugin's tool (relocate, retire, redirect,
  reading order, the gates, a second reading of the claim types), each write shown as a dry run
  and made only on confirmation. Use when the manuscript changed after its ledger was extracted
  and its ledger entries exist and must follow the change:
  "改版了", "重抽", "the paper was rewritten", "the paper was revised", "bring the ledger up to
  the revision", "refresh the locations", "re-anchor the ledger", or when the R13 location-drift
  WARN spikes after editing the tex — even if they never name this skill. Not for checking a
  ledger (/propositions:prop-validate), or for splitting text that has no ledger entries yet into
  propositions (/propositions:prop-extract).
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - AskUserQuestion
---

# Sync — the manuscript changed; bring the ledger up to it

This skill has two procedures. A line shift only, where every proposition's text still stands in
the manuscript, is a refresh of drifted locations. A revision, where sentences were rewritten,
deleted or added, goes through the revise commands. The first sentence of each section below
says when it applies.

## Resolve scripts and paths

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md` (the scripts, `LEDGER`
and `MAIN`, and what to do when there is no ledger) and
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/command-line-tool.md` (the launcher and what its exit
status says). When either cannot be read, stop and name the file that is missing; do not rebuild
its text.

Resolve the plugin root, then run the lines of "The scripts" in `scripts-and-paths.md` in the
same call, with this skill's own lines after them:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$(ls -d "$HOME"/.claude/plugins/cache/propositions-projects/propositions/*/ 2>/dev/null | sort -V | tail -1)}"
# here the lines of "The scripts" in scripts-and-paths.md, then:
for f in "$VALIDATOR" "$COVERAGE" "$REFRESH"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
JSONL="$LEDGER/main.jsonl"
TEX="$MAIN"
META="$LEDGER/_meta.json"   # optional, schema v1.2+
```

`LEDGER` and `MAIN` are established as `scripts-and-paths.md` says. When the request gives no
path, the conventional layout is tried before asking: `manuscript/propositions/` for `LEDGER`
and `manuscript/main.tex` for `MAIN`; the report says which paths were used. When they are not
there, ask as `scripts-and-paths.md` says. This skill's own text says
what it does without `_meta.json`, in place of the stop of `scripts-and-paths.md`: a refresh of
drifted locations needs `main.jsonl` and the manuscript, not `_meta.json`, and runs on a ledger
directory without it; a revision stops there and points to `/propositions:prop-onboard`, as
`scripts-and-paths.md` says. Each Bash call is a new shell: begin every call below with these
lines, with `LEDGER` and `MAIN` written out.

## Refresh location drift

When R1 passes but R13 warns that N props' text sits outside their declared `location`
range (typical after adding/removing lines in main.tex). **Dry-run first — never write blind:**

```bash
python3 "$REFRESH" --jsonl "$JSONL" --tex "$TEX" --dry-run
```

The dry-run lists, per prop, `main.tex:L<old> → L<new>`, plus counts: `updated` (will change),
`R1 match failed` (text not in main.tex at all — refresh cannot help, fix R1 first), and
`anchor failed` (R1 passes but the windowed locator found no unique anchor — left untouched).

Show the dry-run output, then **AskUserQuestion** before writing:

> "Refresh will update M props' `location`. K are R1-fail (unfixable here), J are anchor-fail
> (left as-is). Apply?" → **apply** / **abort**

Only on explicit confirm:

```bash
python3 "$REFRESH" --jsonl "$JSONL" --tex "$TEX"   # idempotent — a second run reports 0 updated
```

Then run the validation of `/propositions:prop-validate` to confirm R13 dropped toward 0. The
locator is windowed with a degeneracy guard: if a prop's normalized text is not uniquely anchorable within `MAX_SPAN`, it
returns `anchor_failed` rather than guessing — any uncertainty is a loud failure, never a
silent mis-write. Residual un-anchorable props need to be split, or to use a range-form
`Lx-Ly` location.

Exit codes of the refresh script:

- `0` — all props refreshed (or already accurate)
- `1` — at least one prop is R1-unfixable
- `2` — usage / IO error (missing file, bad args)

## Revision — a manuscript revised after extraction

Use this when the manuscript was revised after its ledger was extracted ("改版了", "重抽",
"the paper was rewritten"): some sentences stayed word for word, some were rewrapped, some were
deleted or rewritten, and new text was added. The steps run the `revise` commands of the
plugin's `propositions` tool through the launcher, which runs only the pinned binary; when it
prints `propositions: NOT RUN` (exit 3), stop and say that a revision needs the tool (macOS).

```bash
CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")
```

Each step that writes the ledger is shown as a dry run first, and written only after the user
confirms it (AskUserQuestion), as everywhere in this plugin.

| Step | Command | Kind |
|------|---------|------|
| R1. Find every text again | `"${CLI[@]}" revise relocate --jsonl="$LEDGER/main.jsonl" --tex="$MAIN"`, then with `--write` | mechanical |
| R2. Look at what is missing | run the validator on the ledger; a missing proposition that R1 still matches after its normalisation (math, macros) stands in the paper and is not retired | judgment |
| R3. Extract the new text | for each range that the coverage check reports as uncovered, after the reference of the ledger's profile is loaded as Step 1 of `/propositions:prop-extract` says, Steps 3–9 of that skill on that range, the coverage check run on the ledger with the new propositions | judgment |
| R4. Retire what is gone | `"${CLI[@]}" revise retire --jsonl="$LEDGER/main.jsonl" --retire <old>=<new>,<new> … --since=<date> --reason=<text>`, then with `--write`: for each missing proposition, the new propositions that say what it said, or none when it was deleted; a new proposition in another document's ledger is written `<ledger>#<id>`, the path relative to this ledger's directory; that ledger has to hold it already (the receiving document is revised first), and on a staged copy `retire`, `redirect` and `check` get `--ledger-dir=<directory of the original ledger>` | judgment, then mechanical |
| R5. Follow the citations | `"${CLI[@]}" revise redirect --jsonl="$LEDGER/main.jsonl" --tex="$MAIN"`, then with `--write` (on a staged copy add `--ledger-dir`, as in R4); a citation of a proposition replaced only in another ledger is dropped | mechanical |
| R6. Put the ledger in reading order | `"${CLI[@]}" ledger-order --jsonl="$LEDGER/main.jsonl" --tex="$MAIN"`, then with `--write` | mechanical |
| R7. Gates | the validator, the coverage check over every revised range, and `"${CLI[@]}" revise check --jsonl="$LEDGER/main.jsonl"` | mechanical |
| R8. A second reading of the claim types | give the new propositions, without their `claim_type`, and a sample of earlier propositions with theirs, to a subagent; list where its `claim_type` differs from the first one, and let the user decide each | judgment |

Done means: the validator passes, the coverage check reports no uncovered text in the revised
ranges, `revise check` reports no problem, and every retirement made in R4 has a `replaced_by`
(empty for a deletion). Report the counts of `relocate` (in place, moved, rewrapped, ambiguous,
missing), the retirements, the redirected and dropped citations, and the claim types that the
second reading changed.

An ambiguous proposition (its text stands in several places outside the file its location names)
is not moved by R1: ask the user which place it is, and set its `location` by hand before R4.

## Cross-link

- `/propositions:prop-validate` — every mechanical check, on the files that exist
- `/propositions:prop-extract` — turn a paragraph / section / theorem into propositions
- Rule [`../../rules/manuscript-jsonl-sync.md`](../../rules/manuscript-jsonl-sync.md) — per-commit sync discipline that prevents most R1/R13 drift
