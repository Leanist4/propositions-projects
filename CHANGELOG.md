# Changelog

All notable changes to this repository are recorded here. The format follows
[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/). Versions are those of the
`propositions` plugin (`plugins/propositions/.claude-plugin/plugin.json`); earlier versions are
recorded in the git history and the issues they name.

## [Unreleased]

## [0.23.0] - 2026-12-02

The nine skills of the `propositions` plugin are divided into eighteen, one for each request a user
makes (issue 165). `plugins/propositions/docs/SKILLS.md` lists them by what they work on.

### Added

- `propositions:prop-validate` also runs the validator of verification records,
  `validate-verification.py`, when the ledger directory holds `verification.jsonl`.

### Changed

- `propositions:prop-proofread` no longer fixes anything after the walk over the ledger: it records
  its findings, and fixing the ones the author names is `propositions:prop-fix`.
- The readability sweep of a section, now a procedure of `propositions:prop-proofread`, lists where a
  reader stalls and rewrites nothing; rewriting the stalls the author names is
  `propositions:prop-fix`.
- Reporting how far a manuscript has got and running its next steps are two skills:
  `propositions:prop-status` reports the state and invokes no skill, and `propositions:prop-all` runs
  the next steps.

### Removed

- The skill names `prop-ledger`, `prop-construct`, `prop-construct-batch`, `prop-outline`,
  `prop-analyze`, `prop-clarity-audit` and `prop-manuscript-audit`, and the labels Operation A,
  Operation B, Operation C and Operation D of the ledger skill. Typing a removed name gives no
  skill; there is no redirect. The table below gives, for each removed name and each of its modes
  or operations, the skill that now does it, together with the two parts that left skills that
  keep their names.

| Old skill | Mode or operation | New skill |
|---|---|---|
| `prop-ledger` | Operation A: validate the ledger (R1-R13), with the citation-direction check (`cite-order`) | `propositions:prop-validate` |
| `prop-ledger` | Operation B: refresh the locations that drifted | `propositions:prop-sync` |
| `prop-ledger` | Operation C: extract (it already pointed to the extraction skill) | `propositions:prop-extract` |
| `prop-ledger` | Operation D: onboard a manuscript that has no ledger | `propositions:prop-onboard` |
| `prop-construct` | annotate mode | `propositions:prop-annotate` |
| `prop-construct` | explain mode | `propositions:prop-structure` |
| `prop-construct` | next mode | `propositions:prop-next` |
| `prop-construct` | write mode, including writing from an approved outline record | `propositions:prop-write` |
| `prop-construct` | reorganize mode | `propositions:prop-reorganize` |
| `prop-construct-batch` | the batched path (reading order, split, subagents, merge) | `propositions:prop-annotate` |
| `prop-construct-batch` | moves only | `propositions:prop-annotate` |
| `prop-outline` | derive | `propositions:prop-outline-draft` |
| `prop-outline` | draft | `propositions:prop-outline-draft` |
| `prop-outline` | revise | `propositions:prop-outline-revise` |
| `prop-outline` | check (the premise check) | `propositions:prop-proofread`, and `propositions:prop-approve` before it shows an outline for approval |
| `prop-outline` | approve | `propositions:prop-approve` |
| `prop-outline` | status | `propositions:prop-status` |
| `prop-analyze` | determine the state, and the read-out | `propositions:prop-status` |
| `prop-analyze` | act on the state | `propositions:prop-all` |
| `prop-clarity-audit` | reactive: the passage the author points at | `propositions:prop-clarify` |
| `prop-clarity-audit` | proactive: sweep a section for stumbles | `propositions:prop-proofread` (the readability sweep lists them), then `propositions:prop-fix` for the ones the author names |
| `prop-clarity-audit` | organize: tidy a long passage | `propositions:prop-clarify` |
| `prop-manuscript-audit` | the audit: run it, read the report, triage each item | `propositions:prop-audit` |
| `prop-extract` | revision mode: bring the ledger up to a revised manuscript | `propositions:prop-sync` |
| `prop-proofread` | Step 5: ship the fixes | `propositions:prop-fix` |
