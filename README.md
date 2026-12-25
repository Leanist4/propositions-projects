# manuscript-tools

**Plugins for writing and checking academic manuscripts. The core is `propositions`, author-claim infrastructure for LaTeX manuscripts.**

Line-addressable propositions (JSONL) extracted from `main.tex` + R1-R13 mechanical validator + audit tooling + extraction discipline. Originally developed as the "Locke project" for `PsychQuantHsu/psychophysical_representations` and packaged as a reusable Claude Code plugin.

## What it does

Solves three problems that LaTeX-heavy academic manuscripts run into:

1. **"What did I claim in §4?"** — every declarative claim has a UUID + verbatim text + line range. Grep `prop.text` is faster than re-reading.
2. **"Does my proof actually use what it cites?"** — `cites` UUID chain + R3 DAG validation surface orphans and circular references.
3. **"Did I just silently break the manuscript by reformulating Theorem 3?"** — R1 substring containment + R13 line-anchoring fire LOUD when the propositions JSONL drifts from `main.tex`.

## Install

This repo is a **self-hosted marketplace** (`manuscript-tools`) with a `plugins/` monorepo layout. It publishes four plugins: the core `propositions` plugin (validator + audit chain + manuscript-QA skills), `tschema-check` (source-fidelity review of a document against the external material it was written from — R1 generalized from the manuscript itself to an outside source), `flow` (the flow of an article, below), and `cite-check` (the citations of a manuscript against the cited works, below). Domain packs get their own `plugins/<domain>/` directory only when domain-specific content actually lands — never as an empty placeholder.

The `flow` plugin (`plugins/flow/`) works on the flow of an article: its plan written as the sequence of steps a reader takes, the ideas in reading order, each with one point and the positions that carry it. Its six skills lay out a flow (`flow:flow-draft`), make its next version from the author's comments (`flow:flow-revise`), record the author's approval (`flow:flow-approve`), say which version a flow is at and what it still lacks (`flow:flow-status`), write the sentences of the article from it (`flow:flow-write`), and bring a flow into line with its manuscript after the text was edited (`flow:flow-sync`). Judging a flow — a reading from the top by a reader who has not seen it, a check of every sentence, and the check of whether a manuscript written from it still says what it says — is not one of them: it is done by `propositions:prop-proofread`, which the `flow` plugin depends on. The plugin ships no executable code, so its skills check the files of a flow by reading them, and each says in its output that no command checked it. It is installed from this marketplace like the others, after `propositions`; the format of a flow is in `plugins/flow/docs/FLOW.md`, and which skill answers which request in `plugins/flow/docs/SKILLS.md`.

The `cite-check` plugin (`plugins/cite-check/`) checks the citations of a LaTeX manuscript before it is submitted or posted as a preprint, and needs no ledger. Its one skill, `cite-check:cite-check`, reads the full text of each cited work and lists the entries that differ from the work, the works that were withdrawn, retracted or corrected, the citations the work does not bear out, the works readers cannot get, and the entries and citations that do not match. `propositions:prop-audit` compares the keys and labels only and reads none of the works. The records of a check are described in `plugins/cite-check/docs/RECORDS.md`. The plugin is not released yet, so its version is 0.0.0, and the command it uses, the executable `cite-check` of the Swift package, is in no release either: `plugins/cite-check/README.md` says how to install it from a checkout, and what the skill does without it.

```bash
# Add the marketplace from GitHub
claude plugin marketplace add ManuscriptTools/manuscript-tools

# Install the core plugin
claude plugin install propositions@manuscript-tools

# Source-fidelity review (minutes vs transcript, notes vs recording)
claude plugin install tschema-check@manuscript-tools

# The flow of an article (depends on propositions)
claude plugin install flow@manuscript-tools

# The citations of a manuscript against the cited works
claude plugin install cite-check@manuscript-tools
```

## Migration notes

### 2026-12 rename: propositions-projects → manuscript-tools

The repository and the marketplace have been called `manuscript-tools` since December 2026 (#216). The plugins and their skills keep their names. What follows was measured on 2026-12-22 with Claude Code 2.1.354.

- **Already installed from `propositions-projects`?** Nothing has to be done. The install keeps working and keeps updating under its old id, `propositions@propositions-projects`: `claude plugin marketplace update` does not change the name of a marketplace that is already registered. GitHub redirects the old address for as long as no other repository takes that name.
- **To move to the new name**, remove the old marketplace and install again. The first command uninstalls every plugin that came from it and deletes their data directories; the command-line tool in there is fetched again at the start of the next session.

  ```bash
  claude plugin marketplace remove propositions-projects
  claude plugin marketplace add ManuscriptTools/manuscript-tools
  claude plugin install propositions@manuscript-tools
  # and the others you had installed:
  claude plugin install flow@manuscript-tools
  claude plugin install tschema-check@manuscript-tools
  ```

- **A project's `.claude/settings.json` may name the marketplace too.** After the move, look for the old name in its `enabledPlugins` and `extraKnownMarketplaces`.
- **Registered before the 2026-08 rename, as `propositions`?** The same commands apply, with the name that `claude plugin marketplace list` shows in the first one.

### Coming from math-tools

- **Coming from the deprecated psychquant-claude-plugins `math-tools` plugin?** The four manuscript-QA skills (clarity-audit / proofread / manuscript-audit / propositions) now live in the core `propositions` plugin here, divided among the skills that `plugins/propositions/docs/SKILLS.md` lists. **Remove the old plugin before or right after installing the core plugin** — running both leaves two copies of the same-named skills installed:

  ```bash
  claude plugin uninstall math-tools@psychquant-claude-plugins
  claude plugin install propositions@manuscript-tools
  ```

  After migrating, invoke the skills as `propositions:<skill>` — e.g. `/propositions:prop-proofread`, `/propositions:prop-audit`. `CHANGELOG.md` says which skill replaces each name the plugin used up to version 0.22.2. **This marketplace does not publish a `math-tools` plugin**; the name is reserved for genuinely math-only content (sympy substitution verification, Lean bridging) and will only appear here once such content exists.

### Coordinated changes tracked elsewhere (#2)

| Where | What | When |
|---|---|---|
| psychquant-claude-plugins | math-tools entry → deprecation pointer to this marketplace | after core-plugin parity is announced (it is, as of this rename) |
| downstream manuscript-repo CI | workflow `repository:` ref → `ManuscriptTools/manuscript-tools` + tag pin bump | after the vNext tag that includes retired-field support (#1) |

## Quick start

```bash
# Inside your manuscript repo (with manuscript/main.tex + manuscript/propositions/main.jsonl)

/propositions:prop-status       # the whole article: says how far it has got and which skill
                                 # does the next thing. Writes nothing to the repository (its
                                 # scratch files go to a stage directory), invokes no skill.
/propositions:prop-all          # runs the next unfinished steps through the skills below, and
                                 # reports. Stops at every write. prop-proofread, prop-audit and
                                 # prop-clarify run only when asked.

# Or run any one step directly:
/propositions:prop-onboard      # start on a manuscript with no ledger (scaffold, dry-run gated)
/propositions:prop-extract      # split a passage into propositions
/propositions:prop-validate     # the mechanical axis: R1-R13 gates and the other validators
/propositions:prop-sync         # the manuscript changed: fix location drift, or bring the
                                 # ledger up to a revision (each write dry-run gated)
/propositions:prop-proofread    # per-prop L1-L5 semantic walk (is each claim true & faithful?);
                                 # also the readability sweep, the outline's premise check, and
                                 # the sequential reading and sentence check of a flow, and
                                 # whether a manuscript still says what its flow says
/propositions:prop-fix          # fix the findings you name, after confirmation
/propositions:prop-audit        # cross-artifact drift across tex / jsonl / code / bib
/propositions:prop-clarify      # this passage is hard to read: rewrite it
/propositions:prop-outline-draft  # plan before writing: one sentence per section
                                 # (outline-sections.jsonl), at least one per paragraph
                                 # (outline-paragraphs.jsonl). Needs no ledger.
/propositions:prop-approve      # record the author's approval (outline-approvals.jsonl)
```

The eighteen skills, by what they work on (the manuscript, the ledger, the structure sidecars,
the outline, a flow, verification records, the whole article), are listed in
[`plugins/propositions/docs/SKILLS.md`](plugins/propositions/docs/SKILLS.md).

## Architecture

| Layer | Lives where | Purpose |
|-------|-------------|---------|
| **Discipline** | `plugins/propositions/rules/` (ships with the plugin) | per-commit sync + audit-time SOP |
| **Tooling** | `plugins/propositions/scripts/` (root `scripts/` = forwarding shims for the pinned CI contract) | validator + locator + audit suite |
| **Data** | `manuscript/propositions/main.jsonl` (your repo) | the actual propositions |

## Validator rules (R1-R13)

| Rule | What |
|------|------|
| R1 | every `prop.text` is a substring of `main.tex` (normalize-aware) |
| R1.5 | every `\section{}` has ≥1 prop (informational coverage) |
| R2 | every `cites` UUID resolves |
| R3 | no cite cycles + orphan detection |
| R4 | mechanical-contradiction patterns |
| R7 | UUID v7 ID format (schema v1.2+) |
| R8 | unique IDs |
| R9 | `containing_block` env line range consistency |
| R10 | `connective`/`reference` claim_types have empty `asserts` |
| R11 | `evidence_class` enum membership (schema v1.2+) |
| R12 | `claim_type` enum membership (schema v1.2+) |
| R13 | single-line `location` anchors to actual text start |

See `docs/SCHEMA.md` for the canonical schema contract.

## Project history

The infrastructure was built from 2026-05-12 onward through a marathon of 30+ issues in `PsychQuantHsu/psychophysical_representations` (#69 onward). The Locke / John Locke reference encodes the epistemological discipline behind the project: every author-level claim must be authoritatively addressable, not buried in LaTeX bytes.

See `docs/locke-project.md` in `PsychQuantHsu/psychophysical_representations` for the full origin narrative.

## Layout

```
manuscript-tools/
├── .claude-plugin/
│   └── marketplace.json     # marketplace catalog (propositions, tschema-check, flow, cite-check)
├── plugins/
│   ├── propositions/        # the published plugin — everything below ships to installers
│   │   ├── .claude-plugin/plugin.json
│   │   ├── README.md
│   │   ├── skills/          # user-invocable slash commands, one for each request (docs/SKILLS.md)
│   │   │   ├── prop-onboard/SKILL.md        # scaffold a ledger for a manuscript without one
│   │   │   ├── prop-extract/SKILL.md        # text → propositions
│   │   │   ├── prop-sync/SKILL.md           # bring the ledger up to a changed manuscript
│   │   │   ├── prop-validate/SKILL.md       # run every validator; changes nothing
│   │   │   ├── prop-audit/SKILL.md          # cross-artifact drift
│   │   │   ├── prop-proofread/SKILL.md      # per-prop semantic walk, readability sweep, outline premise check, judging a flow
│   │   │   ├── prop-fix/SKILL.md            # fix the findings the author names
│   │   │   ├── prop-clarify/SKILL.md        # rewrite one hard-to-read passage
│   │   │   ├── prop-annotate/SKILL.md       # article structure (in batches for long manuscripts)
│   │   │   ├── prop-structure/SKILL.md      # how the sentences of a paragraph relate
│   │   │   ├── prop-next/SKILL.md           # what the next sentence is to do
│   │   │   ├── prop-write/SKILL.md          # write the next paragraph
│   │   │   ├── prop-reorganize/SKILL.md     # rewrite the manuscript from its approved outline
│   │   │   ├── prop-outline-draft/SKILL.md  # derive or draft an outline
│   │   │   ├── prop-outline-revise/SKILL.md # change the outline
│   │   │   ├── prop-approve/SKILL.md        # record the author's approval
│   │   │   ├── prop-status/SKILL.md         # how far the manuscript has got
│   │   │   └── prop-all/SKILL.md            # run the next steps
│   │   ├── agents/          # subagents that skills start
│   │   │   ├── outline-checker.md         # judges seven of the eight kinds of the outline's premise check; its only tool is Read
│   │   │   ├── outline-point-reader.md    # reads a paragraph written from an outline record against its points; its only tool is Read
│   │   │   ├── flow-reader.md             # the sequential reading of a flow, for prop-proofread; its only tool is Read
│   │   │   ├── flow-sentence-checker.md   # the sentence check of a flow, for prop-proofread; its only tool is Read
│   │   │   └── flow-agreement-checker.md  # the agreement check of a manuscript with its flow, for prop-proofread; its only tool is Read
│   │   ├── scripts/         # validator, audit, extraction and structure tooling
│   │   │   ├── validate-propositions.py
│   │   │   ├── refresh-prop-locations.py
│   │   │   ├── assign-prop-ids.py, check-extraction-coverage.py
│   │   │   ├── audit-theorem-boundaries.py
│   │   │   ├── audit-{citations,symbols,code-manuscript}.py
│   │   │   ├── run-audit.sh
│   │   │   ├── validate-structure.py      # S1-S9
│   │   │   ├── structure-{state,explain,links,metrics,batch}.py
│   │   │   ├── build-link-catalog.py; derive-paragraphs.py, reorder-ledger.py, audit-{symbols,citations}.py (retired)
│   │   │   ├── validate-verification.py, proofread-to-verification.py
│   │   │   ├── migrate-{prop-id-to-uuid,json-to-jsonl,structure-v2}.py
│   │   │   └── _lib/          # shared parsers and helpers
│   │   ├── catalog/         # vocabulary.yaml (moves, paragraph types), links.csv (generated),
│   │   │                    #   obligations.yaml (what a sound article has to satisfy)
│   │   ├── rules/           # discipline rules (the skills link to these)
│   │   │   ├── manuscript-jsonl-sync.md
│   │   │   ├── manuscript-consistency-audit.md
│   │   │   └── code-and-manuscript-sync.md
│   │   ├── templates/ledger/  # the scaffold that prop-onboard copies
│   │   └── docs/
│   │       ├── SKILLS.md          # the skills by what they work on
│   │       ├── EXTRACTION-PROMPT.md
│   │       ├── STRUCTURE.md, VERIFICATION.md, OBLIGATIONS.md, READINGS.md, CHECK-REPORT.md, OUTLINE.md, vocabulary.md
│   │       ├── PLAYBOOK.md
│   │       └── skill-setup/       # text several skills read first (one copy, not one in each)
│   ├── tschema-check/       # source-fidelity review (migrated from truth-conditions, #4)
│   │   ├── .claude-plugin/plugin.json
│   │   ├── README.md
│   │   ├── skills/tschema-check/SKILL.md
│   │   ├── scripts/validate-tschema.py
│   │   └── docs/SCHEMA.md
│   ├── flow/                # the flow of an article; depends on propositions, holds no executable code
│   │   ├── .claude-plugin/plugin.json
│   │   ├── README.md
│   │   ├── skills/          # flow-draft, flow-revise, flow-approve, flow-status, flow-sync, flow-write
│   │   ├── docs/
│   │   │   ├── FLOW.md      # the format of a flow
│   │   │   └── SKILLS.md    # which skill answers each request about a flow
│   │   └── templates/flow/  # a small fictional flow in that format
│   └── cite-check/          # the citations of a manuscript against the cited works (#220); not released, needs no ledger
│       ├── .claude-plugin/plugin.json
│       ├── README.md
│       ├── skills/cite-check/SKILL.md
│       ├── agents/          # source-reader.md, verdict-challenger.md; their only tools are Read and Grep
│       └── docs/RECORDS.md  # the format of the records, and what the command checks in them
├── CHANGELOG.md             # changes by version; the skills that replace the old names
├── CLAUDE.md                # repo-level instructions
├── README.md                # this file
├── scripts/                 # forwarding shims into the plugin (pinned-CI entry points)
├── tests/                   # pytest test suite (730+ tests)
└── docs/                    # repo-level docs, NOT plugin payload
    ├── SCHEMA.md            # canonical schema; each ledger carries its own copy
    ├── MIGRATION-propositions-projects.md
    ├── REFERENCE-MANUSCRIPTS.md  # the two reference manuscripts and their measurements
    ├── NOTES-proposition-representation-and-ai.md
    └── RELEASE-FLOW.md
```

Anything a shipped skill links to has to live **inside** the plugin that ships the skill
(`plugins/propositions/`, `plugins/flow/`, …) — that is what an installer receives. `docs/SCHEMA.md` at the repository root is the
canonical schema contract, and `plugins/propositions/docs/SCHEMA.md` is a copy with the same bytes, because
`prop-onboard` copies it into a new ledger; a test compares the two. Change both in one commit.

## Compatibility

- Python 3.10+
- pytest 7+
- `jq` and `realpath`, for the commands of the outline actions only (`plugins/propositions/docs/skill-setup/outline-actions.md`, which `/propositions:prop-outline-draft`, `/propositions:prop-outline-revise`, `/propositions:prop-approve`, the premise check of `/propositions:prop-proofread` and the outline status of `/propositions:prop-status` follow), which also need `git`, as `/propositions:prop-audit` and `/propositions:prop-onboard` already do (the commands were run with jq 1.7.1 and 1.8.2 and git 2.54 and 2.55; they test for the three tools before anything else, and stop when `jq` cannot tell two long numbers apart, as versions before 1.7 cannot, when `git` is older than 2.38, or when the system's `pwd` is in neither `/usr/bin` nor `/bin`)
- `shasum`, for `/flow:flow-approve` and `/flow:flow-status`, which compute the SHA-256 of `FLOW.md` and `SOURCES.md` with `shasum -a 256 FLOW.md SOURCES.md`
- LaTeX manuscript with `manuscript/main.tex` + `manuscript/propositions/main.jsonl` layout (paths configurable via skill args)
- Schema versions v1.0 / v1.1 / v1.2 / v1.3

## License

MIT
