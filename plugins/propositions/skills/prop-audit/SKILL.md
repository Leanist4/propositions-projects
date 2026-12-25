---
name: prop-audit
description: >-
  Audit the whole manuscript before submission. Cross-document drift audit for a math manuscript via run-audit.sh: R1 working-file path leaks (a working filepath accidentally typeset in main.tex), R2 citation/bib drift and orphans, R3 code-vs-manuscript symbol drift, R4 proposition-iso bijection. Checks consistency across main.tex + propositions/*.jsonl + analysis/*.py + refs.bib. Use after a large rewrite, before submission, or entering a new stage (submission / major revision / camera-ready) — NOT per-PR (that's a hook + CI). Use when the user says "audit the manuscript", "manuscript audit", "run the audit", "cross-document drift", "check main.tex, the ledger, the code and the bib agree". The cross-artifact axis — distinct from /propositions:prop-validate (in-file JSONL gate) and /propositions:prop-proofread (per-prop semantic walk). R2 compares keys and labels only: whether the cited works say what the manuscript takes from them is /cite-check:cite-check. Fixing the items of the report is /propositions:prop-fix.
allowed-tools:
  - Read
  - Write
  - Bash
  - Grep
  - Glob
  - AskUserQuestion
---

# Manuscript Audit — Cross-Doc Drift Detection

Full SOP (triggers, known patterns, report contract):
[`../../rules/manuscript-consistency-audit.md`](../../rules/manuscript-consistency-audit.md).

## Resolve the bundled orchestrator

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
RUNNER="$PLUGIN_ROOT/scripts/run-audit.sh"
[ -f "$RUNNER" ] || { echo "run-audit.sh not found under $PLUGIN_ROOT/scripts/"; exit 2; }

MANUSCRIPT_ROOT='manuscript/'      # or the directory the request names: it holds main.tex + propositions/, not a single file
[ -d "$MANUSCRIPT_ROOT" ] || { echo "manuscript root not found at $MANUSCRIPT_ROOT — name the directory"; exit 2; }
```

Each Bash call is a new shell: begin every call below with this block. A `'` in
the name of the directory is written `'\''`.

## R1-R4 coverage (frozen contract)

| Rule | Detects | Auto-allowlist |
|------|---------|----------------|
| **R1** symbols | `\texttt{path/to/working/file.ext}` working-file leak in main.tex; `note (<date>).tex` working-note refs | `\bibliography{refs.bib}`, commented `% …` lines |
| **R2** citations | `\cite{X}` where X not in refs.bib; cite-label leak (`\citet[Theorem~\texttt{main_thm_ess}]{Foo2020}` citing an internal LaTeX label as if it were a published theorem number); bib orphans | `@article{X,…}` keys auto-scanned; sibling working notes via `--latex-source-root` |
| **R3** code↔manuscript | backtick code refs `` `foo_func` `` in `manuscript/docs/*.md` not found in `analysis/*.py` AST | LaTeX `\label{}` / `\cite{}` keys, `@article` bib keys, sibling `references/**/*.tex` |
| **R4** proposition-iso | prop-jsonl bijection failure (feeds the R1-R13 validator; PATTERN-A boundary-axiom contradiction) | active only when `propositions/main.jsonl` exists; legacy `main.json` accepted as fallback |

R2 does not read the cited works. Whether an entry says what the work prints, whether a work was
withdrawn or retracted, and whether a citation says what the work says is the request that
`cite-check:cite-check` answers, a skill of the plugin `cite-check` in the same marketplace.

R1/R2/R4 are blocking (they gate the PR CI in the manuscript repo); R3 is informational.

## Excluded paths (frozen audit trail — never modified retroactively)

- `manuscript/docs/rounds/` — review-round audit log
- `manuscript/docs/legacy/` — retired drafts
- `correspondence/` — email archive
- `references/*.tex` — historical reference papers
- `archive/` / `archived/` (also guarded by the archive-first plugin)

## Procedure

### Step 1: Pre-flight — clean working tree

Concurrent editing races produce phantom drift. Confirm the tree is clean first:

```bash
( cd "$MANUSCRIPT_ROOT" && git status --short )     # expect empty
( cd "$MANUSCRIPT_ROOT" && git submodule status )   # manuscript pointer correct
```

If dirty, ask whether to commit/stash before running.

### Step 2: Run the orchestrator

First decide which directory R3 reads. Look at the files of the repository, and ask the author when
they do not settle it. The cases are these four:

| The analysis code is | R3 reads |
|---|---|
| all in `analysis/` | that directory; no option is needed |
| all in another directory | that directory: add `--code-root path/to/code` |
| in more than one directory | the closest directory that holds all of it, with `--code-root` |
| none, in any language | an empty directory made for the run (the second command below) |

R3 reads only `.py` files. Scripts in another language and notebooks are analysis code too: a
manuscript that has them is not one without code. Name those files in the report as not checked, not
as clean.

```bash
# R1 and R2 run on the plugin's pinned propositions binary (fetched at session start, macOS),
# through the launcher only: an inherited PROPOSITIONS_CLI is dropped, so no other binary is used.
env -u PROPOSITIONS_CLI PROPOSITIONS_PLUGIN_DATA="${CLAUDE_PLUGIN_DATA}" bash "$RUNNER" "$MANUSCRIPT_ROOT"   # R3 defaults --code-root to analysis/
# If code lives elsewhere: add --code-root path/to/code after "$MANUSCRIPT_ROOT".
```

A manuscript with no analysis code in any language, instead of the command above:

```bash
EMPTY="$(mktemp -d)" && mkdir "$EMPTY/no-analysis-code" || exit 2
env -u PROPOSITIONS_CLI PROPOSITIONS_PLUGIN_DATA="${CLAUDE_PLUGIN_DATA}" bash "$RUNNER" "$MANUSCRIPT_ROOT" --code-root "$EMPTY/no-analysis-code"; RC=$?
rmdir "$EMPTY/no-analysis-code" "$EMPTY"
(exit $RC)
```

Say in the report that the code pass ran on an empty directory because the manuscript has no
analysis code. R3 still reports the names that `docs/**/*.md` writes alone in backticks and that have
an underscore or a capital letter after the first character (`fit_model`, not `simulate` or
`fit_model()`), as FYI when the TeX or the bibliography has the name as a label or a key. A clean
result says that the documents hold no such name; it does not say that they refer to no code.

When the pinned binary is not installed (another system than macOS, a session that could not
fetch it), the run stops with exit 2 and names R1 and R2 as not run: report the audit as not run,
not as clean.

`run-audit.sh` runs R1+R2+R3+R4 in order, writes a merged report to
`$MANUSCRIPT_ROOT/docs/audit/audit-YYYY-MM-DD.md`, and exits `0` clean / `1` ≥1 finding /
`2` tool error. The directory that R3 reads has to exist: without it nothing runs and the exit
code is 2.

### Step 3: Review findings

Read `$MANUSCRIPT_ROOT/docs/audit/audit-YYYY-MM-DD.md`:

- **Definite / Likely** → must fix, or make a conscious decision not to and record why
- **Suspicious / FYI** → review; most are ignorable

### Step 4: Per-finding triage (AskUserQuestion when the batch ≥ 10)

First look for the name of each Definite R3 finding in the analysis code that R3 did not read (the
files named as not checked in Step 2). A name defined there is not a finding: list it with those
files and file no issue for it.

| Severity | Action |
|----------|--------|
| Definite + Likely | file an `audit-finding` issue (`scope:manuscript` label) in the manuscript repo |
| Suspicious | audit report only, no issue |
| FYI | audit report only |

Items of the report that are to be fixed go to `propositions:prop-fix`.

False-positive suppression (per the SOP): LaTeX `\label{}` / `\cite{}` / bib keys and sibling
`references/*.tex` are auto-allowlisted; add more dirs with `--latex-source-root <path>`.

## Report format (frozen, per SOP §7)

The orchestrator emits a dated report headed by the manuscript git snapshot and per-pass exit
codes, a Summary table (Definite / Likely / Suspicious / FYI counts across R1-R3, plus R4
error/warning counts), then the full per-pass findings. Each Definite/Likely finding carries
Rule, `file:line` location, ±2 lines of context, a proposed fix, and a tracking-issue number
if filed.

## Trigger cadence

| Stage | Trigger | Frequency |
|-------|---------|-----------|
| after a large rewrite | manual `bash run-audit.sh manuscript/` | episode-based |
| before submission | manual | episode-based |
| per-PR touching main.tex / analysis / refs.bib | pre-commit hook (manuscript repo) | per-commit |
| per-PR, any change | GitHub Actions CI (manuscript repo) | per-PR |

The hook and CI layers live in the manuscript repo (not this plugin); this skill is the
manual full-audit entry point that the same `run-audit.sh` backs.

## When NOT to use

- Per-line edit → the `/propositions:prop-validate` R1-R13 validator + sync rule is faster
- Pure code-only change (no manuscript edit) → CI auto-skips via a paths filter
- Pre-extraction phase (no `propositions/main.jsonl`) → R4 auto-skips, but R1/R2/R3 still useful

## Cross-link

- `/propositions:prop-validate` — in-file JSONL R1-R13 validation (R4 here reuses that validator)
- `/propositions:prop-proofread` — per-prop L4 semantic walk
- Rule [`../../rules/manuscript-consistency-audit.md`](../../rules/manuscript-consistency-audit.md) — full SOP
- Rule [`../../rules/code-and-manuscript-sync.md`](../../rules/code-and-manuscript-sync.md) — the per-PR hook/CI discipline this complements
