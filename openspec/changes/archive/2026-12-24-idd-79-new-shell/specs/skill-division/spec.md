## ADDED Requirements

### Requirement: A command block of a skill runs in a new shell

Each Bash call of Claude Code is a new shell, so a variable that one call sets is gone in the next. A command block in a SKILL.md of the plugin `propositions`, or in the shared file `docs/skill-setup/article-state.md`, SHALL take each shell variable it uses, apart from those that Claude Code or the system sets, from one of these sources, and the skill SHALL say which lines begin every call:

- the block itself, where a value that the author, the request or an earlier step gives is written out in the place of a placeholder in single quotes (`ID='<paragraph id>'`);
- the lines that begin every call of the skill: the ones that set the plugin root and the script paths, `LEDGER` and `MAIN` written out, and the placeholders of earlier blocks;
- a line `NAME=<value>` that an earlier block printed. A block that makes a directory with `mktemp` SHALL print its path in this form.

The shared file `docs/skill-setup/outline-actions.md` has its own section on the lines that begin every call and is not covered here.

A skill that checks at its end that files are as they were SHALL keep the earlier fingerprint in a file of a scratch directory outside the repository, and SHALL compare the present fingerprint with that file. When the file is not there, the comparison SHALL report it, and SHALL NOT pass.

#### Scenario: A block uses a value of an earlier call

- **WHEN** a skill makes its stage directory in one Bash call and writes to it in a later one
- **THEN** the first call prints `STAGE=<path>`, and the later call begins with that line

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
