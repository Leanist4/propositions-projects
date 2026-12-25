## ADDED Requirements

### Requirement: Every command prints its own help

For every command of `propositions`, a group of commands included, `propositions <command> --help`, `propositions <command> -h` and `propositions help <command>` SHALL print the help of that command on standard output and exit with 0. The command is looked up in the list of commands that the argument parser reads, never in a second list. The words before the first argument that starts with a hyphen name the command, as far as each names a command below the one before it; a word that names none, and the words after it, are ignored.

#### Scenario: A new command has its help

- **WHEN** a command is added to the parser's list of commands
- **THEN** its help is printed, and the test covers it, with no other change

##### Example: the help of every command

- **GIVEN** each command that the parser's list holds, at every level

| Arguments | The help that is printed |
|---|---|
| the command and `--help`, the command and `-h`, or `help` and the command | that of the command: its own description, and `USAGE: propositions <command>` |
| `--help`, `bogus --help` | that of `propositions` |
| `outline bogus --help` | that of the group `outline` |
| `outline check status --help` | that of `outline check` |

- **WHEN** `propositions` runs with the arguments
- **THEN** it prints that help on standard output and exits with 0
