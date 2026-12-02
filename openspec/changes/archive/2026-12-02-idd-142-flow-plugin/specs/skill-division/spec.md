## MODIFIED Requirements

### Requirement: The plugin ships one skill for each request

The propositions plugin SHALL ship exactly the eighteen skills of the table below, each under `plugins/propositions/skills/<name>/SKILL.md` with frontmatter `name` equal to `<name>`. Each skill SHALL answer the one request of its row and no request of another row. An operation that a user does not ask for by itself, and that runs only inside another operation (a gate before a write, the premise check before approval, the reading of a written paragraph against its outline record), SHALL NOT be a skill.

| Skill | The request it answers |
| ----- | ---------------------- |
| `prop-onboard` | start using propositions on this manuscript (scaffold a ledger where none exists) |
| `prop-extract` | split this passage into propositions |
| `prop-sync` | the manuscript changed; bring the ledger up to it (revision through the revise commands, and locations that drifted) |
| `prop-validate` | check that these files are well formed |
| `prop-audit` | audit the whole manuscript before submission |
| `prop-proofread` | examine this section, outline, flow or ledger item by item and record a judgment for each |
| `prop-fix` | fix the findings of an examination or an audit |
| `prop-clarify` | this passage is hard to read; rewrite it |
| `prop-annotate` | annotate how the sentences of this manuscript relate |
| `prop-structure` | say how the sentences of this paragraph relate |
| `prop-next` | say what the next sentence is to do |
| `prop-write` | write the next paragraph |
| `prop-reorganize` | rewrite the whole manuscript from its approved outline |
| `prop-outline-draft` | make an outline (derived from a manuscript, or drafted for one not yet written) |
| `prop-outline-revise` | change the outline |
| `prop-approve` | record that I approve this outline |
| `prop-status` | say how far this manuscript has got |
| `prop-all` | run the next step for me |

#### Scenario: The skills directory holds the eighteen names

- **WHEN** the directories under `plugins/propositions/skills/` that hold a `SKILL.md` are listed
- **THEN** their names are exactly the eighteen of the table, and each `SKILL.md` declares the name of its directory

##### Example: a name outside the table

- **GIVEN** a directory `plugins/propositions/skills/prop-check/` with a `SKILL.md`
- **WHEN** the test of this requirement runs
- **THEN** it fails and names `prop-check`

#### Scenario: A step that runs only inside another is not a skill

- **WHEN** `propositions:prop-write` runs its gates before it asks for confirmation
- **THEN** the gates are run by scripts and commands of the plugin, and no skill is invoked for them

---

### Requirement: A skill that judges does not fix

`propositions:prop-proofread` SHALL examine and record judgments, and SHALL NOT change the manuscript, the ledger, the structure sidecars or the outline files, nor `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md` of a flow. It SHALL host these five procedures and no other: the walk over the propositions of a ledger (its derivation and empirical modes); the premise check of an outline, whose first five kinds of finding the agent `propositions:outline-checker` judges; the readability sweep of a section against the nine stumble categories; the sequential reading of a flow, done by the agent `propositions:flow-reader`; the sentence check of a flow, done by the agent `propositions:flow-sentence-checker`. Each of the first three procedures SHALL keep the output it had before the division into eighteen skills. The two procedures for a flow SHALL save their reports under `readers/` of the flow, as the specification `flow-skills` states, and SHALL write no other file of the flow.

`propositions:prop-fix` SHALL change files only for findings that the author names from an examination by `propositions:prop-proofread` or from a report of `propositions:prop-audit`. For each finding it SHALL choose the edit (the ledger, the manuscript, or the manuscript's sibling files) by the routes that Step 5 of the proofread walk used, show the change, and write it only after the author confirms. A finding whose repair changes what the article claims SHALL be put to the author with the evidence and the options, and SHALL NOT be decided by the skill. It SHALL NOT produce findings of its own.

`propositions:prop-clarify` SHALL, for a passage the author points at, diagnose what stalls a reader and rewrite the passage in one request. It SHALL run without a ledger.

#### Scenario: An examination leaves the files as they were

- **WHEN** `propositions:prop-proofread` finishes any of its five procedures
- **THEN** the manuscript, the ledger, the structure sidecars, the outline files and the five files of a flow named above are byte-identical to what they were, and the findings are in the output of that procedure

#### Scenario: Fixing starts from findings the author names

- **WHEN** the author asks `propositions:prop-fix` to fix two findings of a walk
- **THEN** it proposes an edit for each of the two, shows them, writes each only after confirmation, and reports no finding beyond the two

#### Scenario: A passage is rewritten in one request

- **WHEN** the author quotes a paragraph and says it is hard to read
- **THEN** `propositions:prop-clarify` names what stalls the reader and gives the rewritten paragraph, without asking for a ledger

##### Example: who does what after a sweep

| Request | Skill | Files changed |
| ------- | ----- | ------------- |
| read section 3 and tell me where a reader stalls | `propositions:prop-proofread` | none |
| fix the stalls you found in section 3 | `propositions:prop-fix` | the manuscript, after confirmation |
| this paragraph is hard to read | `propositions:prop-clarify` | the passage in the manuscript, rewritten as the rewriting method says (explained first, then edited and compiled) |

---
