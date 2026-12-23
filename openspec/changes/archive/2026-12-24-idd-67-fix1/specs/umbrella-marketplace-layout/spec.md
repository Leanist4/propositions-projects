## ADDED Requirements

### Requirement: A trace note names files that implement its requirement

A trace note, the comment `<!-- @trace … -->` after a requirement of a main specification, SHALL name at least one file that is in the repository, and SHALL NOT name an editor workspace file (`*.code-workspace`). A requirement may have no trace note.

`spectra archive` fills the note from the files recorded for the tasks of the change; when none are recorded, it takes the files that `git status` lists at that moment, which are not the implementation when that is committed already. `CLAUDE.md` SHALL therefore tell contributors to mark each task done with `spectra task done --change <change> <task> --file <file>`, one `--file` for each file of the task, before the change is archived, and to leave the record of the change under `.spectra/touched/` in place until the archive has run.

#### Scenario: The specifications are checked

- **WHEN** the repository's test suite runs
- **THEN** it fails for a trace note that names no file of the repository, for one that names an editor workspace file, and when `CLAUDE.md` does not hold the instruction
