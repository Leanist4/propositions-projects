# Setup text that several skills share

The files here hold text that more than one skill of this plugin needs before its own steps, or
in them: one copy, instead of one in each skill that would drift apart. No file here is a skill, and none
is read unless a skill names it.

| File | What it holds |
|---|---|
| `scripts-and-paths.md` | the plugin's scripts, the ledger and the manuscript, what to do when there is no ledger, and what `allowed-tools` does for every skill |
| `command-line-tool.md` | the plugin's `propositions` tool and its launcher: how a command runs, and what its exit status says |
| `reader-stumbles.md` | the nine reader stumbles and the fix of each: read by the readability sweep of `prop-proofread`, by `prop-clarify` and by `prop-fix` |
| `rewriting-method.md` | how a stumble is rewritten (procedure, where an added sentence goes, voice and honesty, examples): read by `prop-clarify` and `prop-fix`, and by `prop-write` for where an added sentence goes |
| `outline-actions.md` | the procedure of the six outline actions, with the outline's command blocks, which by exception 4 of the repository's Swift rule are in this one file: read by `prop-outline-draft`, `prop-outline-revise`, `prop-approve`, by `prop-proofread` for the premise check, and by `prop-status` for the outline's status |
| `article-state.md` | how far a manuscript has got: the seven states and the commands that decide them, the reading of the coverage check, the fingerprints of the files, and the read-out and the report of a manuscript that is `ready`: read by `prop-status` and `prop-all` |

## How a skill uses a file here

The skill's first step names the file it reads, written in its SKILL.md as
`${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/<file>`, and says that it stops when it cannot read it.
When only one procedure of a skill uses the file, that procedure's first step does this.
When the file cannot be read, the skill stops and names the missing file. It does not rebuild
the text from memory or from another skill.

## What a file here cannot rely on

Claude Code replaces `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_PLUGIN_DATA}` only in the text of a
SKILL.md (and of an agent or command file) when it loads it. The Bash tool's environment holds
neither, and a file that a skill reads later, such as the files here, is not changed. So no
command in a file here writes either name:

- The skill sets the plugin root in its own text, with the line the skills of this plugin use,
  `PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"`, and the files here use `$PLUGIN_ROOT`. Run from a file here,
  that line would give an empty root. The line is written without a default value: Claude Code
  replaces only the exact text `${CLAUDE_PLUGIN_ROOT}`, so a line with a default would always run
  the default (#216).
- The call of the launcher is in the skill's own text, because it names the data directory:
  `bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}" <subcommand> …`, or the array
  `CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")` used as
  `"${CLI[@]}" <subcommand> …`. Run from a file here, the data directory would be empty, and the
  launcher would run nothing.
- Each Bash call is a new shell. The lines of a file here run in the same call as the skill's
  `PLUGIN_ROOT` line, after it. "The lines that begin every call" of `scripts-and-paths.md` says
  what a later call begins with; `tests/PropositionsKitTests/SkillShellTests.swift` checks that
  every variable of a command block has a source.

`tests/PropositionsKitTests/SkillDivisionTests.swift` checks that every file here is tracked by git (a file
that is not never reaches an installed copy, and every skill that names it stops) and that no
command in a file here names either variable.
