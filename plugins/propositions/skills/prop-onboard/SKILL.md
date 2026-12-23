---
name: prop-onboard
description: >-
  Onboard a LaTeX manuscript that has no propositions ledger yet: scaffold the ledger directory
  (pinned SCHEMA/EXTRACTION-PROMPT copies + _meta.json + empty main.jsonl + smoke-test skeleton,
  dry-run gated), then hand off to extraction. Use when the user wants to start using propositions
  on a manuscript ("onboard this manuscript", "scaffold a ledger", "set up propositions for this
  .tex", adopting the propositions workflow on a new .tex) — even if they never name this skill.
  Not for splitting manuscript text into propositions (/propositions:prop-extract) or checking a
  ledger that exists (/propositions:prop-validate).
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - AskUserQuestion
---

# Onboard a manuscript that has no ledger yet

When the target repo has a `.tex` manuscript but no `propositions/` ledger at the placement layer
chosen in step 2.
This skill scaffolds the ledger layout; extraction is `/propositions:prop-extract` (a large LLM job kept
separate so an extraction failure never pollutes a clean scaffold).

**Flow (dry-run gated — never write into a user's repo unconfirmed):**

1. **Locate the main file.** Ask the user for the main `.tex` path if not given.
   Multi-file manuscripts (`\input`/`\include`) are fine — name the MAIN file; the
   input tree resolves automatically (SCHEMA.md §Multi-file, v1.6).
2. **Pick the ledger placement layer.** Default: a *stable* place, by the rule the outline skills
   follow too: `propositions/` beside the main file, or, when the main file is in a directory
   that holds one version of the manuscript and is replaced by the next (`05xx-2026`, `v2`),
   beside the outermost such directory below the root of the outermost repository; a version
   directory that is a submodule counts. A date in the name of
   the paper's own directory (`20260502_A`) makes it no version directory. For
   `manuscript/<paper>/05xx-2026/main_new.tex` that is `manuscript/<paper>/propositions/`.
   When the ledger or the outline of another manuscript is there already, say so and do not
   propose it: the user names a directory. One that names a file of this paper in
   another version directory, or a file that is not there any more, may be this manuscript's own:
   ask before calling it another's. A ledger that is this manuscript's own stays
   where it is, and `/propositions:prop-sync` brings it to the new version.
   Before proposing, look for the files of an outline (`outline-sections.jsonl`,
   `outline-paragraphs.jsonl`) in the repository of the main file and, when that is a submodule, in
   the outermost repository. A `file` in their records is a path from the root of the repository that
   holds them. When a record names a file of this manuscript, name that directory to the user and
   offer it as the placement: the outline belongs in the ledger's directory. An outline drafted from
   a topic names no file: name its directory too, and ask whether it is the outline of this
   manuscript. When the user chooses another directory than the outline's, say that the outline
   files have to move there; this skill does not move them.
   Version-dir rotation later is a re-anchor with `/propositions:prop-sync` (or a re-extraction with
   `/propositions:prop-extract`), not a ledger move.
3. **Pick the ledger profile.** Ask the user (AskUserQuestion) which profile the manuscript
   uses — offer exactly `default` (mathematical manuscripts: theorems, derivations) and
   `empirical` (data-based manuscripts, e.g. psychology: Method / Results). The profile
   decides which `claim_type` / `evidence_class` values the validator accepts (SCHEMA.md
   §Profiles (v1.7+)); a mathematical manuscript keeps `default`.
4. **Refuse to overwrite.** If the chosen layer already contains `main.jsonl` or
   `_meta.json`, abort and point at `/propositions:prop-validate`, `/propositions:prop-sync` or `/propositions:prop-extract` instead.
   A `README.md` that is there already is kept: the scaffold does not write it. A `SCHEMA.md` or
   `EXTRACTION-PROMPT.md` that is there and differs from the copy to be made is replaced, since the
   new `_meta.json` names the schema version of that copy; when git does not hold the old file as
   it is, abort and tell the user to move it first.
5. **Dry-run listing.** Print every file that would be created with its target path:
   `README.md`, `SCHEMA.md`, `EXTRACTION-PROMPT.md`, `_meta.json`, `main.jsonl`, `_smoke_tests/README.md`.
   Mark each one that is there already as kept or replaced.
   Include the chosen profile in the listing. Then **AskUserQuestion**: apply / abort. On
   abort, write nothing.
6. **Scaffold on confirm.**
   - Copy templates from [`../../templates/ledger/`](../../templates/ledger/README.md), filling
     `{{TEX_PATH}}` (main file, relative to repo root), `{{ANCHOR_COMMIT}}`
     (`git -C <repo> rev-parse --short HEAD`), `{{SCAFFOLD_DATE}}`, `{{LEDGER_DIR}}`,
     `{{PROFILE}}` (`default` or `empirical`; the template is schema 1.9).
   - Copy **pinned snapshots** of the canonical contracts *at scaffold time*:
     [`../../docs/SCHEMA.md`](../../docs/SCHEMA.md) → ledger `SCHEMA.md`,
     [`../../docs/EXTRACTION-PROMPT.md`](../../docs/EXTRACTION-PROMPT.md) → ledger
     `EXTRACTION-PROMPT.md`. Both are in this plugin; when either is missing, stop and say which. The templates directory deliberately carries no copy of
     either — the pin is taken live from the canonical files so it can never lag them.
   - Create an empty `main.jsonl`. The validator, the coverage check and `/propositions:prop-extract`
     all read this file, and extraction merges into it, so a ledger without it cannot start (#41).
7. **Hand off.** Report the created files, then name the next step with the resolved
   `--jsonl` and `--tex` paths filled in: `/propositions:prop-extract` (section by section is
   fine), which ends with the ledger validator gate. This skill itself never extracts.

The full adoption arc — what day-to-day looks like after onboarding, pre-submission
cadence, new-draft re-anchoring, co-author correspondence — is in
[`../../docs/PLAYBOOK.md`](../../docs/PLAYBOOK.md); the scaffolded README carries the
short version.

## Cross-link

- `/propositions:prop-extract` — turn a paragraph / section / theorem into propositions
- Extraction discipline [`../../docs/EXTRACTION-PROMPT.md`](../../docs/EXTRACTION-PROMPT.md) · schema contract = the ledger's own `SCHEMA.md`
