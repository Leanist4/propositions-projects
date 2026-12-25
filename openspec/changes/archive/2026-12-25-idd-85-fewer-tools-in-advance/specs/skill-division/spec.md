## ADDED Requirements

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
