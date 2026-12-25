## ADDED Requirements

### Requirement: Commands do the rest of the work of the outline actions

Where the installed tool is version 0.9.0 or later, the skills of the outline actions SHALL use its commands in place of every command block of their shared file, except the one that copies the files of an earlier edit back; elsewhere they SHALL use the blocks and SHALL NOT stop for want of the tool. The question whether the tool is used is asked once in a session, before the first command, and does not need `jq`. The `jq` commands of the check after a write still run beside the tool inside status, check and approve, where they decide what stops the action; on a machine without a `jq` that serves, every line the tool prints there about the section file, the paragraph file or the file of choices stops it. The shared file SHALL name, for each block, the call that stands for it and the last line that call prints when it succeeds.

A command below SHALL give the answer the block it stands for gives, for the same repository and the same files. It prints an `ok` line last and exits with 0; where it stops, it prints one line that begins with `STOP`, says why, and exits with 2.

- `outline begin <directory>`: the root of the outermost repository, and a new stage directory. It SHALL stop at a repository whose root is the root of the file system before it makes anything. It SHALL stop when git is missing or older than 2.38, the first version that knows `safe.bareRepository`, and it SHALL pass on what git says when git finds no repository.
- `outline manuscript --root --stage <file>`: whether the file is one an outline may be written from, its real path and its path from the root.
- `outline ledgers --root [--manuscript]`: every `_meta.json` with the manuscript it names, whether that is this one, and every outline file.
- `outline root --root --stage --manuscript <directory>`: the repository that holds the outline directory, recorded in the stage directory, and the real path of the outline directory.
- `outline confirm --root --stage [--none] <directory>`: whether the three paths are the ones that were printed and still lead there; with `--none`, also that no outline file exists. It takes no other spelling of a path.
- `outline sources --root`: the `.tex` files derive may read, and apart from them the others that are there (a link, a file git ignores).
- `outline references --root [--copies] <directory>`: each reference to another outline that does not resolve, with its record; it exits with 1 when there is one.
- `outline place --stage <directory>`: the staged files copied to a directory without outline files. It SHALL refuse a staged outline that does not pass `outline check`. Each file SHALL be there whole or not at all.
- `outline ids <directory>`: every `id` no new record may take, those of the groups of choices included.
- `outline status --differences <directory>`: what differs from the approved copies.
- `outline keep --stage <directory>`: the copies an approval is shown from, and the list of the sections shown.
- `outline approve --stage <directory>`: the approval record added as a line of its own to the approvals file, for the sections and the words of `approval-input.txt`. Every line that is there SHALL keep its bytes, and the file SHALL be written in one step, so that a failure leaves it as it was. The input is removed whether or not it was used.

Paths SHALL be compared by the name the system gives them, byte by byte. Git SHALL be run without the environment variables that make it answer for another repository. Of the ten known limits, the third, the fifth, the seventh and the tenth then do not arise (the fifth still does in the block that copies an earlier edit back), and the eighth does not for the tool's own calls of git. A git that cannot be started SHALL stop a command; it is no answer about a file.

#### Scenario: The author approves on a machine with the tool

- **WHEN** the author's message approves what was shown and the outline has not changed since
- **THEN** `outline approve` adds one record with the author's words, and the skill runs status with the tool

#### Scenario: The tool stops being available in a session

- **WHEN** a call of the tool prints `propositions: NOT RUN` after earlier calls of the session succeeded
- **THEN** the skill runs the block of the shared file instead, with the stage directory the tool made

#### Scenario: A call that writes is cut short

- **WHEN** a call of `outline approve` ends with a status other than 0, 1, 2, 126 and 127
- **THEN** the skill looks at the approvals file before anything else, and records no second approval when the record is there

##### Example: the paths, by the blocks and by the tool

- **GIVEN** a repository with a submodule, a directory that is a symbolic link, files git ignores, and five `_meta.json` files of which one is not written as JSON
- **WHEN** the blocks and the commands are given six starting directories, twelve files as the manuscript, and thirteen outline directories
- **THEN** both name the same root, manuscript and ledgers, both record the same root, and both stop in the same cases

##### Example: references to another outline, by the blocks and by the tool

- **GIVEN** sixteen references: to a record, to a point, to the outline itself, to a submodule, to a directory outside the repository, to an `id` that is not there, and others not written as the format says
- **WHEN** the blocks and `outline references` read them
- **THEN** both report the same records

##### Example: approvals, by the blocks and by the tool

- **GIVEN** an outline of three sections whose approvals file ends without a line feed, and eleven inputs, five of which approve something
- **WHEN** the block and `outline approve` read each
- **THEN** the same five are added, with the same content; the lines that were there keep their bytes; and the other six change nothing

##### Example: ids and differences, by the blocks and by the tool

- **GIVEN** an outline as it was approved, and six changes of it
- **WHEN** the blocks and the commands list what differs and which ids are in use
- **THEN** both print the same lines, read as JSON; the tool lists the ids of the groups of choices too

##### Example: the table of the shared file

- **GIVEN** the table that names a call for each block
- **WHEN** each call is run on an outline
- **THEN** the tool knows it and ends with the line the table gives

## MODIFIED Requirements

### Requirement: Commands check an outline mechanically

The command-line tool SHALL have subcommands that read the outline files of a directory. The three below write nothing in it; the requirement "Commands do the rest of the work of the outline actions" names the others.

`propositions outline check <directory>` SHALL report what can be decided from the files alone, each finding with its file and line: a line that is not a JSON object; a key written twice in one object; a string with a control character (not in the approvals file, where a statement holds the author's line breaks); a number too large for a double; a missing or mistyped required key; an `id` used twice; a `role` or a `part` the format does not have; a `parent` that names no section record on an earlier line; a record that is not dropped under a dropped parent or section; a `section` that names no section record; paragraph records of one section that are not on consecutive lines, or groups that do not follow the section file; a `uses` entry that names no record or point on an earlier line, or one of a dropped record; a locator or a reference to another outline that is not written as one; and the rules of `carry`, `edits`, `replaces`, `dropped` and `moved_to`. In an approval record it also reports an `approved_at` that is not a real date and time with an offset, a section copy without `heading` and `says`, a paragraph copy without `id`, its section or its points, and two entries for one section; a `role` or a `part` of a section copy that the format does not have, and an `id` used twice within one approval; it does not hold a copy to the present outline. Two locators are the same when they name the same `file` and the same `label`, or with no `label` the same `starts`, each with runs of white space as one space. An approvals file counts as absent only when the system says there is no such file. It exits with 0 and `ok outline check` when it has nothing to report, with 1 when it reports something, and with 2 when the section file or the paragraph file cannot be read.

`propositions outline locators <directory> --root <root>` SHALL resolve every locator of the paragraph file as the requirement on locators says, and report each that does not name exactly one place with the record that names it. It also reports a line of the paragraph file that is not a JSON object, and a `from`, a `replaces` or a `basis` that is not a list of one or more entries. The root SHALL be the top directory of a git work tree; a file SHALL be a regular file. Git is run without the environment variables that make it answer for another repository. It exits with 0 and `ok locators`, with 1 when it reports something, and with 2 when a file cannot be read or the root is not such a directory. The repository is taken to stay as it is while the command runs. It does not confirm a reference to another outline.

The tool reads JSON strictly and keeps what it reads: a key written twice is reported, and two numbers are equal only when they have the same value, however long they are. A line ends at a line feed, so a file with CRLF line ends reads the same; an empty line, with either line end, is passed over; a line that is not valid UTF-8 is not JSON, and neither is one with an escape that names half of a surrogate pair. An exponent is kept exactly up to fifteen digits, and a number with a longer one is refused. Each of the three files SHALL be a regular file: one that is a symbolic link is not read. Names and ids are compared code point by code point: two spellings of one accented letter are two names. Four commands of the tool write outline files: `outline reorder`, which only moves whole lines; `outline edit`, which writes the records that a file of changes names; `outline place`, which copies the staged files of derive and draft where there is no outline; and `outline approve`, which adds one line to the approvals file.

The skills of the outline actions SHALL use these three commands, through the plugin's launcher, where the installed tool is version 0.9.0 or later: `outline check` in place of the check after a write, `outline locators` in place of the commands that count the locators, and `outline status` in place of the first command of status. Where the tool is not installed (it is a macOS program) or is older, they SHALL use their own commands and SHALL NOT stop for want of the tool (decided 2026-12-25). `outline check` and `outline locators` take `--copies <directory>` to read the copies the approve action keeps (`shown-sections.jsonl`, `shown-paragraphs.jsonl` and `shown-choices.jsonl`) in place of the files of the outline. `outline locators` takes `--list <file>` to write the files it read there, one JSON object a line with `file` and `path`, for the premise check; it writes over a list it made, an empty file included, and over no other file. The two write no file otherwise. For an outline that passes `propositions outline check`, `propositions outline status` SHALL print the lines the skill's status command prints, with one difference: in an id it writes the characters U+007F to U+009F, U+2028 to U+202E and U+2066 to U+2069 as escapes, so that a name cannot break or reorder a line of output; other characters that affect the direction of text are not escaped. A second difference concerns numbers alone: the tool compares them by their exact value, and `jq` cannot tell apart two numbers that differ only beyond what it keeps (an exponent of hundreds of digits' worth, such as `1e-999999999999999` and `2e-999999999999999`); for such numbers the tool's answer is the one this capability means. For files that do not pass the check the two can differ: the skill's command reads a record written across lines, and the tool does not. What the skill's check after a write reports, `outline check` SHALL report on the same line; it reports more. After a write of the skill to the section file, the paragraph file or the file of choices, a line of `outline check` about it is corrected, or told to the author when only the author can settle it. In status, check and approve only what the skill's own commands report stops the action, so that the same outline can be approved with the tool and without it: the skill runs its own commands too when `outline check` reports something, shows the other lines to the author, and goes on. A line about the approvals file stops none of them. `write prepare` refuses an outline that `outline check` reports, whichever way it was checked. The two find the same locators that do not resolve, with one difference: the tool takes the name of a file as it is on the disk, letter case included.

##### Example: the skill's commands and the tool on the same outlines

- **GIVEN** an outline that keeps the format, others that break one rule each that the skill's check after a write knows, and one whose locators resolve, are missing, occur twice, name a file git ignores, or are in `replaces` or a `basis`
- **WHEN** the skill's own commands and the tool read each
- **THEN** both accept the first; both report each of the others, on the same line; and both name the same records for the locators and give the premise check the same list of files

##### Example: the copies kept for an approval

- **GIVEN** an outline whose paragraph file changed after its copies were kept
- **WHEN** `outline check` and `outline locators` run with `--copies` naming them
- **THEN** they judge the copies; without it, the files; and `--list` that names a file with anything else in it is refused and the file stays as it was

##### Example: the tool that is too old or not there

- **GIVEN** a launcher that prints a version: 0.8.1, 0.9.0, 0.10.2 or 1.0.0; one that prints `propositions: NOT RUN` and exits 3; and none
- **WHEN** the shared file's question is asked
- **THEN** the tool is used from 0.9.0 on, and not in the other cases

##### Example: what the tool reports and the skill's commands do not

- **GIVEN** an outline whose approval holds a section with a `role` the format no longer has, and a paragraph record whose `uses` names no record
- **WHEN** the tool and the skill's own commands read it
- **THEN** the tool reports both, the skill's check prints its `ok` lines, and both print the same status, so the approval can be shown and recorded

##### Example: a missing file and a wrong argument

- **GIVEN** a directory with a section file and no paragraph file, and a directory whose two files hold a section record without `heading` and `says` and the line `[1]`
- **WHEN** the commands are run
- **THEN** `outline check` on the first exits with 2 and says which file it cannot read; on the second it reports three findings and exits with 1, and `outline status` exits with 2; `outline locators` without `--root`, or with a root that is not a directory, exits with 2

##### Example: an approvals file that cannot be read

- **GIVEN** an outline whose approvals file exists and cannot be read
- **WHEN** `propositions outline status` is run
- **THEN** it exits with 2 and says that it cannot read the file; it does not say that the sections were never approved
