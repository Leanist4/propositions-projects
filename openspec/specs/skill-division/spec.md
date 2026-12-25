# skill-division Specification

## Purpose

The division of the propositions plugin into skills: which skills the plugin ships, the one request each of them answers, and the rules that keep a skill to one kind of action. It exists so that a name tells a user what the skill does, and so that a new check or step has one place to go.

## Requirements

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


<!-- @trace
source: idd-142-flow-plugin
updated: 2026-12-02
code:
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-annotate/SKILL.md
  - plugins/propositions/skills/prop-approve/SKILL.md
  - plugins/propositions/skills/prop-audit/SKILL.md
  - plugins/propositions/skills/prop-clarify/SKILL.md
  - plugins/propositions/skills/prop-extract/SKILL.md
  - plugins/propositions/skills/prop-fix/SKILL.md
  - plugins/propositions/skills/prop-next/SKILL.md
  - plugins/propositions/skills/prop-onboard/SKILL.md
  - plugins/propositions/skills/prop-outline-draft/SKILL.md
  - plugins/propositions/skills/prop-outline-revise/SKILL.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
  - plugins/propositions/skills/prop-reorganize/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
  - plugins/propositions/skills/prop-structure/SKILL.md
  - plugins/propositions/skills/prop-sync/SKILL.md
  - plugins/propositions/skills/prop-validate/SKILL.md
  - plugins/propositions/skills/prop-write/SKILL.md
tests:
  - tests/PropositionsKitTests/SkillDivisionCase.swift
  - tests/PropositionsKitTests/SkillDivisionTests.swift
-->

---
### Requirement: Retired skill names are not used

The names `prop-ledger`, `prop-construct`, `prop-construct-batch`, `prop-outline`, `prop-analyze`, `prop-clarity-audit` and `prop-manuscript-audit` SHALL NOT appear in a tracked file of the repository, as a skill directory, in a `SKILL.md`, in a description, in a test, in documentation or in a specification, except in these places and no others: `CHANGELOG.md`; the directory `openspec/changes/archive/`; the `@trace` comment blocks of the files under `openspec/specs/`, which record the paths of past changes; and this specification, `openspec/specs/skill-division/spec.md`, which names them in order to retire them. A specification under `openspec/specs/` for which an open change under `openspec/changes/` holds a delta is searched in the form that delta gives it, that is, once the change is archived; until then that specification and the open change's directory are left out of the search. The operation labels `Operation A`, `Operation B`, `Operation C` and `Operation D` of the retired skill `prop-ledger` SHALL NOT appear either, with the same exceptions. `CHANGELOG.md` SHALL hold a table that gives, for each retired name and each of its modes or operations, the skill that replaces it.

#### Scenario: A search finds no retired name

- **WHEN** the tracked files are searched for each of the seven names as a whole word and for the four operation labels, with the four excepted places left out
- **THEN** nothing is found

##### Example: names that only begin like a retired name

| Text in a tracked file | Counts as the retired name | Notes |
| ---------------------- | -------------------------- | ----- |
| `propositions:prop-outline` | yes | the retired skill |
| `prop-outline-draft` | no | a new skill; the retired name is followed by a hyphen |
| `prop-construct-batch` | yes | retired |
| `prop-audit` | no | a new skill |

#### Scenario: A specification with a pending delta is searched after the archive

- **GIVEN** an open change under `openspec/changes/` that holds a delta for the specification `article-analysis`
- **WHEN** the tracked files are searched before that change is archived
- **THEN** `openspec/specs/article-analysis/spec.md` and the change's directory are left out, and a specification without a delta in that change is searched
- **WHEN** the change has been archived
- **THEN** `openspec/specs/article-analysis/spec.md` is searched like any other file

#### Scenario: The change log maps every retired name

- **WHEN** `CHANGELOG.md` is read
- **THEN** it has one row for each of: the four operations of `prop-ledger`; the five modes of `prop-construct`; the two paths of `prop-construct-batch`; the six actions of `prop-outline`; the state determination and the run of `prop-analyze`; the three uses of `prop-clarity-audit`; `prop-manuscript-audit`; the revision mode of `prop-extract`; and Step 5 of `prop-proofread`; and each row names the replacing skill


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - CHANGELOG.md
tests:
  - tests/PropositionsKitTests/SkillDivisionTests.swift
-->

---
### Requirement: A skill that judges does not fix

`propositions:prop-proofread` SHALL examine and record judgments, and SHALL NOT change the manuscript, the ledger, the structure sidecars or the outline files, nor `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md` of a flow. It SHALL host these seven procedures and no other: the walk over the propositions of a ledger (its derivation and empirical modes); the premise check of an outline, of whose eight kinds of finding the agent `propositions:outline-checker` judges all but the sixth; the readability sweep of a section against the nine stumble categories; the sequential reading of a flow, done by the agent `propositions:flow-reader`; the sentence check of a flow, done by the agent `propositions:flow-sentence-checker`; the agreement check of a manuscript with its flow, done by the agent `propositions:flow-agreement-checker`; the readings for the obligations table, each done by a fresh reader as the specification `obligation-readings` states. Each of the first three procedures SHALL keep the output it had before the division into eighteen skills, apart from the kinds of finding added since. The two procedures for a flow and the agreement check SHALL save their reports under `readers/` of the flow, as the specification `flow-skills` states, and SHALL write no other file of the flow.

`propositions:prop-fix` SHALL change files only for findings that the author names from an examination by `propositions:prop-proofread`, from a report of `propositions:prop-audit`, or from a list of the body paragraphs that hold one sentence (the capability `single-sentence-paragraphs`, or the author's own list). For each finding it SHALL choose the edit (the ledger, the manuscript, or the manuscript's sibling files) by the routes that Step 5 of the proofread walk used, show the change, and write it only after the author confirms. A finding whose repair changes what the article claims SHALL be put to the author with the evidence and the options, and SHALL NOT be decided by the skill. It SHALL NOT produce findings of its own.

`propositions:prop-clarify` SHALL, for a passage the author points at, diagnose what stalls a reader and rewrite the passage in one request. It SHALL run without a ledger.

#### Scenario: An examination leaves the files as they were

- **WHEN** `propositions:prop-proofread` finishes any of its seven procedures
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

<!-- @trace
source: idd-190-flow-sync
updated: 2026-12-08
code:
  - plugins/propositions/agents/flow-agreement-checker.md
  - plugins/propositions/agents/flow-reader.md
  - plugins/propositions/agents/flow-sentence-checker.md
  - plugins/propositions/agents/outline-checker.md
  - plugins/propositions/skills/prop-clarify/SKILL.md
  - plugins/propositions/skills/prop-fix/SKILL.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
tests:
  - tests/PropositionsKitTests/CheckingSkillsTests.swift
  - tests/PropositionsKitTests/OutlineSkillsTests.swift
  - tests/PropositionsKitTests/FlowSyncTests.swift
-->

---
### Requirement: One skill runs every validator

`propositions:prop-validate` SHALL run, on the files that exist, the ledger validator `validate-propositions.py` followed by `propositions cite-order`; the structure validator `validate-structure.py`; the commands that check an outline mechanically; and the validator of verification records `validate-verification.py`. It SHALL report each rule as the validator reports it, and SHALL change no file. No other skill SHALL be the place a user is sent to validate a file; a skill that needs a validator before it writes SHALL run that validator itself as a gate.

#### Scenario: The verification records are validated

- **WHEN** `propositions:prop-validate` runs in a ledger directory that holds `verification.jsonl`
- **THEN** `validate-verification.py` is run on it and its result is in the report

#### Scenario: A missing file is reported as not present

- **WHEN** `propositions:prop-validate` runs in a ledger directory with no `structure.json`
- **THEN** the report says that the structure sidecars are not present, the structure validator is not run, and the other validators still run

##### Example: what runs for which files

| Files in the ledger directory | Validators run |
| ----------------------------- | -------------- |
| `main.jsonl`, `_meta.json` | ledger validator, `cite-order` |
| the above and `structure.json`, `discourse.jsonl` | the above and the structure validator |
| the above and `verification.jsonl` | the above and the verification validator |


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/skills/prop-validate/SKILL.md
tests:
  - tests/PropositionsKitTests/LedgerSkillsTests.swift
-->

---
### Requirement: A lookup table lists the skills by what they work on

`plugins/propositions/docs/SKILLS.md` SHALL hold one table whose rows are the things the plugin works on (the ledger, the structure sidecars, the outline, the manuscript, the whole article) and whose cells name the skills that act on each. Every one of the eighteen skills SHALL appear in at least one cell, and no other skill name SHALL appear. The document SHALL say that `propositions:prop-status` is where to start from a manuscript when the next skill is not known.

#### Scenario: The table and the skills directory agree

- **WHEN** the skill names in the table of `plugins/propositions/docs/SKILLS.md` are collected
- **THEN** they are exactly the names of the skill directories

##### Example: a skill missing from the table

- **GIVEN** the table with every skill but `prop-fix`
- **WHEN** the test of this requirement runs
- **THEN** it fails and names `prop-fix`


<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/docs/SKILLS.md
tests:
  - tests/PropositionsKitTests/SkillDivisionCase.swift
  - tests/PropositionsKitTests/SkillDivisionTests.swift
-->

---
### Requirement: Descriptions carry the words of the request

The description of each skill SHALL state the request of its row in the table of the requirement "The plugin ships one skill for each request" and SHALL list the words a user says for that request, among them the mode or operation word the skill had under its retired name where there was one (for example "explain", "next sentence", "reorganize", "onboard", "revision"). A description SHALL NOT contain a retired skill name.

Planning the paper and putting the lines of its ledger in reading order are two requests with similar words. The descriptions of these five skills and no others SHALL send a request to plan or reorder the paper, each in its words of the table below, to `/propositions:prop-outline-draft`: `prop-annotate`, `prop-next`, `prop-status`, `prop-all` and `prop-reorganize`. The descriptions of `prop-outline-draft` and `prop-outline-revise` SHALL send the order of the ledger's lines to `/propositions:prop-annotate`. These sentences SHALL stand within the first 1,536 characters of the description, the part that the skill listing of Claude Code shows.

#### Scenario: A mode word reaches its skill

- **WHEN** the description of `propositions:prop-structure` is read
- **THEN** it contains the word "explain" and does not contain `prop-construct`

#### Scenario: Reordering the paper is not reordering its ledger

- **WHEN** a user asks to reorder the paper, or says that the lines of the ledger are not in reading order
- **THEN** the description of the skill that does not answer the request names the one that does

##### Example: which description names which skill

- **GIVEN** the part of each description that the skill listing shows
- **WHEN** it is read
- **THEN** it holds:

| Skill | Request it sends away | Named skill |
|---|---|---|
| `prop-annotate` | outlining the paper or reordering its sections and paragraphs | `/propositions:prop-outline-draft` |
| `prop-next` | planning the sections and paragraphs of the paper | `/propositions:prop-outline-draft` |
| `prop-status` | outlining the paper or reordering it | `/propositions:prop-outline-draft` |
| `prop-all` | outlining the paper or reordering it | `/propositions:prop-outline-draft` |
| `prop-reorganize` | reordering a paper that has no approved outline yet | `/propositions:prop-outline-draft` |
| `prop-outline-draft` | putting the lines of its ledger in reading order | `/propositions:prop-annotate` |
| `prop-outline-revise` | putting the lines of the ledger in reading order | `/propositions:prop-annotate` |

<!-- @trace
source: idd-82-fix1
updated: 2026-12-24
code:
  - CHANGELOG.md
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-annotate/SKILL.md
  - plugins/propositions/skills/prop-next/SKILL.md
  - plugins/propositions/skills/prop-outline-draft/SKILL.md
  - plugins/propositions/skills/prop-outline-revise/SKILL.md
  - plugins/propositions/skills/prop-reorganize/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
  - tests/PropositionsKitTests/OutlineSkillsTests.swift
-->

---

<!-- @trace
source: idd-165-prop-skills-by-action
updated: 2026-12-02
code:
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-annotate/SKILL.md
  - plugins/propositions/skills/prop-approve/SKILL.md
  - plugins/propositions/skills/prop-audit/SKILL.md
  - plugins/propositions/skills/prop-clarify/SKILL.md
  - plugins/propositions/skills/prop-extract/SKILL.md
  - plugins/propositions/skills/prop-fix/SKILL.md
  - plugins/propositions/skills/prop-next/SKILL.md
  - plugins/propositions/skills/prop-onboard/SKILL.md
  - plugins/propositions/skills/prop-outline-draft/SKILL.md
  - plugins/propositions/skills/prop-outline-revise/SKILL.md
  - plugins/propositions/skills/prop-proofread/SKILL.md
  - plugins/propositions/skills/prop-reorganize/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
  - plugins/propositions/skills/prop-structure/SKILL.md
  - plugins/propositions/skills/prop-sync/SKILL.md
  - plugins/propositions/skills/prop-validate/SKILL.md
  - plugins/propositions/skills/prop-write/SKILL.md
tests:
  - tests/PropositionsKitTests/ConstructionSkillsTests.swift
  - tests/PropositionsKitTests/SkillDivisionCase.swift
  - tests/PropositionsKitTests/SkillDivisionTests.swift
-->

---
### Requirement: A command block of a skill runs in a new shell

Each Bash call of Claude Code is a new shell, so a variable that one call sets is gone in the next. A command block in a SKILL.md of the plugin `propositions`, or in the shared file `docs/skill-setup/article-state.md`, SHALL take each shell variable it uses, apart from those that Claude Code or the system sets, from one of these sources, and the skill SHALL say which lines begin every call:

- the block itself, at a place before the use, where a value that the author, the request or an earlier step gives is written out in the place of a placeholder in single quotes (`ID='<paragraph id>'`);
- the lines that begin every call of the skill, in this order: `LEDGER` and `MAIN`, written out; the skill's own block that sets the plugin root and the script paths; the values that earlier calls printed; and the placeholders of earlier blocks. Each value is written between single quotes;
- a line `NAME=<value>` that an earlier block printed. A block that makes a directory with `mktemp` SHALL print its path in this form. A skill that runs steps of other skills SHALL NOT print a name that those steps print.

The shared file `docs/skill-setup/outline-actions.md` has its own section on the lines that begin every call and is not covered here.

A skill that checks at its end that files are as they were SHALL keep the earlier fingerprint in a file of a scratch directory outside the repository, and SHALL compare the present fingerprint with that file. When either fingerprint cannot be read, the comparison SHALL report it, and SHALL NOT pass.

#### Scenario: A block uses a value of an earlier call

- **WHEN** a skill makes its stage directory in one Bash call and writes to it in a later one
- **THEN** the first call prints `STAGE=<path>`, and the later call begins with that line

#### Scenario: A skill runs steps of another skill

- **WHEN** `propositions:prop-write` or `propositions:prop-reorganize` runs steps of `propositions:prop-extract` or `propositions:prop-annotate`
- **THEN** its own stage directory is printed as `WRITE_STAGE`, a name that neither of them prints

#### Scenario: The opening lines use the paths

- **WHEN** the block of `propositions:prop-sync` or `propositions:prop-validate` that names the files of the ledger runs after `LEDGER` and `MAIN`
- **THEN** it names the files in those paths

##### Example: what the opening lines set

- **GIVEN** `LEDGER='/a b/it'\''s'` and `MAIN='/a b/main.tex'`
- **WHEN** the lines run after them
- **THEN** `JSONL` is `/a b/it's/main.jsonl`, `TEX` is `/a b/main.tex` and `META` is `/a b/it's/_meta.json`

#### Scenario: The comparison is run in a later call

- **WHEN** `propositions:prop-next`, `propositions:prop-structure` or `propositions:prop-annotate` compares the fingerprint of the files with the one taken at its start
- **THEN** the comparison reads the earlier fingerprint from the file, in a shell that never saw the first call

##### Example: what the comparison prints

- **GIVEN** a manuscript and its ledger with sidecars, a fingerprint taken in one shell, and the comparison run in another
- **WHEN** the files are as follows
- **THEN** the comparison prints:

| State before the comparison | Printed |
|---|---|
| nothing changed | nothing |
| a line was added to `main.jsonl` | the message that tells to stop and report |
| the scratch directory is gone | the message that tells to stop and report |
| the scratch directory and `main.jsonl` are gone | the message that tells to stop and report |

<!-- @trace
source: idd-79-fix1
updated: 2026-12-24
code:
  - CHANGELOG.md
  - plugins/propositions/docs/skill-setup/README.md
  - plugins/propositions/docs/skill-setup/article-state.md
  - plugins/propositions/docs/skill-setup/scripts-and-paths.md
  - plugins/propositions/skills/prop-all/SKILL.md
  - plugins/propositions/skills/prop-annotate/SKILL.md
  - plugins/propositions/skills/prop-audit/SKILL.md
  - plugins/propositions/skills/prop-extract/SKILL.md
  - plugins/propositions/skills/prop-next/SKILL.md
  - plugins/propositions/skills/prop-reorganize/SKILL.md
  - plugins/propositions/skills/prop-status/SKILL.md
  - plugins/propositions/skills/prop-structure/SKILL.md
  - plugins/propositions/skills/prop-sync/SKILL.md
  - plugins/propositions/skills/prop-validate/SKILL.md
  - plugins/propositions/skills/prop-write/SKILL.md
  - tests/PropositionsKitTests/CheckingSkillsTests.swift
  - tests/PropositionsKitTests/ConstructionSkillsTests.swift
  - tests/PropositionsKitTests/SkillShellTests.swift
-->

---
### Requirement: The description of prop-proofread is shown whole

The skill listing of Claude Code shows the first 1,536 characters of a description. The whole description of `prop-proofread` SHALL be at most that long. It SHALL hold the phrases a user says for each of its seven procedures, and SHALL send each request of the table below to the skills named there.

#### Scenario: A passage that is hard to read is not a sweep

- **WHEN** a user points at one passage, says that it is hard to read and asks to have it changed
- **THEN** the part of the description of `prop-proofread` that the listing shows names `/propositions:prop-clarify` for it

##### Example: what the description of prop-proofread sends away

| Request it sends away | Named skill |
|---|---|
| fixing the findings | `/propositions:prop-fix` |
| rewriting one passage the author points at | `/propositions:prop-clarify` |
| laying out, revising, approving or reporting on a flow | `/flow:flow-draft`, `/flow:flow-revise`, `/flow:flow-approve` or `/flow:flow-status` |
| bringing a flow into line with its manuscript | `/flow:flow-sync` |

---
### Requirement: No skill lists a tool that writes files or starts an agent

The `allowed-tools` of a SKILL.md names the tools that Claude Code runs without asking the user. It restricts no tool. The `allowed-tools` of every SKILL.md under `plugins/`, in each plugin of the repository, SHALL NOT name `Write`, `Edit` or `Agent`, with or without a pattern in parentheses, nor the other tools of the same kinds: `NotebookEdit`, `MultiEdit`, and `Task`, the former name of `Agent`. A skill is allowed to list `Bash`, which most skills use at nearly every step.

`plugins/propositions/docs/skill-setup/scripts-and-paths.md` SHALL say what `allowed-tools` does and that it restricts nothing, that no skill lists the three tools, that a question for each written file follows where the user's settings ask, what a run with nobody to answer meets, and that a Bash command can write files, so that the shorter list blocks no write. Another document of the `propositions` plugin that speaks of the list SHALL point to that section.

The guard reads the frontmatter only. What the document says is checked by review.

#### Scenario: A skill lists a tool that writes files

- **WHEN** a SKILL.md of any plugin names `Write`, `Edit`, `Agent` or another of these tools in its `allowed-tools`
- **THEN** a test fails and names the skill and the tools

##### Example: lists of tools

| `allowed-tools` | Reported |
|---|---|
| a YAML list of `Read` and `Bash` | nothing |
| a YAML list of `Read`, `Write` and `Agent` | `Write`, `Agent` |
| a YAML list of `Edit(/notes/**)` | `Edit` |
| `Read, Edit` on one line | `Edit` |
| `Read Write` on one line | `Write` |
| `[Read, Agent]` | `Agent` |
| `NotebookEdit, MultiEdit, Task` on one line | `NotebookEdit`, `MultiEdit`, `Task` |
| a YAML list of `Bash(git log -- Write)` and `TaskCreate` | nothing |
| no `allowed-tools` | nothing |

#### Scenario: The user's settings ask before a file is written

- **WHEN** a skill writes a file with the Write tool in a session whose settings ask before a write
- **THEN** Claude Code asks the user, also after the confirmation that the skill itself asked for
