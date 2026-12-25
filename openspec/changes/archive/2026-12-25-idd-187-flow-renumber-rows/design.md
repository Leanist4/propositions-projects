# Refusals and messages of the flow commands, and the sentences that state them

Requirements of `flow-renumber`: **F** reads FLOW.md, **S** reads SOURCES.md, **A** approved state, **W** writing,
**P** a write is prepared in full, **C** the check, **I** `flow id`, **X** exit codes, **N** a name that holds `.renumber-`.
"words" says whether the specification gives the words of the message; where it does not, X fixes only the
file, the line number and the exit code.

| Where | Message or refusal | Requirement | Words |
| ----- | ------------------ | ----------- | ----- |
| FlowFile | `cannot read FLOW.md`, `cannot read SOURCES.md` | X | yes |
| FlowFile | `cannot list the directory` | X | yes |
| FlowFile | `<name> is left by a flow renumber --write that did not finish` | N; **the list of exit code 2 in X lacked it (row 7)** | yes |
| FlowFile | the first line is not the title line; not a line of the format | F; **an empty file was not stated (row 1)** | yes |
| FlowFile | not an idea id; not a position id; not one of the nine roles; a source after `\|\|` | F | yes |
| FlowFile | an id already on an earlier line | F; **which ids are compared with which was not stated (row 8)** | yes |
| FlowFile | a position under no idea; an idea without a point; a continuation line that follows no position | F | yes |
| FlowFile | a point line that follows no idea line | F | no |
| FlowFile | the first line is not the version line | S; **an empty file was not stated (row 1)** | yes |
| FlowFile | a section note not directly under a section line | S | no |
| FlowFile | a source line FLOW.md lacks, a second one, a missing one, one at another place | S | yes |
| FlowFile | not the section line FLOW.md has here; a section line is missing | S | yes |
| FlowRun | `cannot read APPROVALS.md` (renumber, renumber-check) | A, C | yes |
| FlowRun | not written: not approved; no next version; a mapping file is there; read-only; does not go back | W | yes |
| FlowWrite | not written and left unfinished, for each of the six steps and the last removal | P | yes |
| FlowRun | `no RENUMBER_v<integer>.tsv in the directory` | C; **the list in X lacked it (row 7)** | yes |
| FlowRun | the mapping file cannot be read (renumber-check, id) | C, I | no |
| FlowMapping | the lines `renumber-check` prints with exit code 1 | C | yes |
| FlowRun | `<id> is not a position id` | I, X | yes |
| FlowRun | `the flow is at version <N>` | I | yes |
| FlowRun | `--from-version` below 1 | I | no |
| FlowRun | `RENUMBER_v<M>.tsv is of version <M>; the flow is at version <N>` | I; **the list in X lacked it (row 7)** | yes |
