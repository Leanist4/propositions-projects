## ADDED Requirements

### Requirement: A command writes the records that a file of changes names

`propositions outline edit <directory> --changes <file> [--backup <directory>] [--write]` SHALL change the section file, the paragraph file and the file of choices as a file of plain text says, so that no caller writes JSON by hand. A line that begins with `@` begins a change: `@add`, `@change`, `@move` or `@remove`, a kind (`section`, `paragraph`, `point` or `choice`), an `id`, and for an added or moved record its place (`before` or `after` a record of the kind, or `in` a section for a paragraph and `in` a paragraph for a point). The lines under `@add` and `@change` are `<key> = <text>`, `<key> := <JSON>` or `delete <key>`, where a key can lead into lists and objects (`from[2].file`), counted from 1. The text is what follows `=` to the end of the line, without the white space at its ends, and it is taken as it is: a backslash and a quote are written once. Empty lines are passed over. A section without a place goes last, also one with a `parent`.

The changes SHALL be made together. The command SHALL write nothing, exit with 2 and say what is wrong when the file cannot be read as changes, a change names no record or more than one, two lines of one change set the same key or one in it, a line gives a position in a list after another line of the change took an entry out of that list, a line gives a record a key that the format does not define for its kind and that the record does not have, a record to be written again or a value after `:=` holds a key twice in one object, a new `id` is in use (as an `id`, or as a value of `section`, `parent` or `uses`, in any of the outline's files, the approvals included, or was taken out by the same file), a change would give a record another `id`, or the outline with the changes would not pass `outline check`; the approvals file is not checked for this. An added or moved paragraph SHALL get the section of its place. A section SHALL move with the sections under it and the paragraph records of them all, and a section put after another stands after those under that one. A line that no change names SHALL keep its bytes; an empty line is not kept. A new line SHALL end with CRLF where every other line of its file does. A file of choices whose last group is removed SHALL be deleted. The approvals file SHALL NOT be written, and it is read only for the `id` of a new record. Before it writes the first file, the command SHALL compare each of the three files with what it read, one that was not there included, and write nothing when one changed. When a later file cannot be written, it SHALL name those that are written already.

Without `--write` the command prints what would change and exits with 1. With it, `--backup` SHALL name a directory other than the outline's, and the files as they are SHALL be copied first into a new directory in it, `before-edit-<n>`; the command then writes and exits with 0, and its last line is `ok outline edit: written`. With nothing to change it prints `ok outline edit: nothing to change`. `--new` makes the section file and the paragraph file in a directory that holds none of the four files, and needs no `--backup`; it says `EMPTY` when the outline has no paragraph record.

#### Scenario: A LaTeX accent in a point

- **WHEN** a change gives a point the text `G\"odel's theorem` and the tool writes it
- **THEN** the string of the record holds that text, backslash and quote included

##### Example: the words of a record written by the tool

- **GIVEN** seven texts with quotes, single and double backslashes, a backslash before `"`, `/`, `b`, `n`, `r`, `t` and `u`, Chinese text with ` = ` and ` := ` in it, and a text that begins with `@`
- **WHEN** each is given to a point and to a section
- **THEN** the records hold it unchanged, and the lines of the other records keep their bytes

##### Example: records added, moved and removed

- **GIVEN** the sections `s-a`, `s-a1` (under `s-a`) and `s-b`, with four points in three paragraph records
- **WHEN** eleven files of changes add, move and remove sections, paragraphs and points
- **THEN** a run without `--write` writes nothing and exits with 1; with it, the records stand in the order the changes say and the outline passes `outline check`

##### Example: changes that are refused

- **GIVEN** the same outline with an approval that holds the paragraph `p-old`, which is no longer in the outline
- **WHEN** one of 31 files of changes that cannot be read, name no record, set a key twice, give a key the format does not have, count in a list after an entry was taken out, reuse an `id` or break the format is given
- **THEN** the command exits with 2, says which line or which record, and no file changes

##### Example: records the tool does not write again

- **GIVEN** a paragraph record that holds `note` twice, and one whose `points` is an object
- **WHEN** a change gives the first a key, changes its point or moves it, and another adds a point to the second
- **THEN** the command exits with 2, names the key or `points`, and no file changes

##### Example: an approvals file that cannot be read

- **GIVEN** an approvals file with a line that is not JSON
- **WHEN** one file of changes adds a point, and another changes one
- **THEN** the first is refused, because the ids in use are not known; the second is written, and the approvals file keeps its bytes

##### Example: the copies kept before an edit

- **GIVEN** three edits, the last of which removes the only group of choices
- **WHEN** the copies `before-edit-2` and then `before-edit-1` are copied back
- **THEN** the files are those before the second edit, and then those before the first

##### Example: a new outline from a file of changes

- **GIVEN** a directory without outline files
- **WHEN** `--new --write` is given a section, a paragraph with a `starts` that begins with a backslash, and a point
- **THEN** both files are written; a second run is refused, because an outline is there

## MODIFIED Requirements

### Requirement: Commands check an outline mechanically

The command-line tool SHALL have subcommands that read the outline files of a directory. The three below write nothing in it.

`propositions outline check <directory>` SHALL report what can be decided from the files alone, each finding with its file and line: a line that is not a JSON object; a key written twice in one object; a string with a control character (not in the approvals file, where a statement holds the author's line breaks); a number too large for a double; a missing or mistyped required key; an `id` used twice; a `role` or a `part` the format does not have; a `parent` that names no section record on an earlier line; a record that is not dropped under a dropped parent or section; a `section` that names no section record; paragraph records of one section that are not on consecutive lines, or groups that do not follow the section file; a `uses` entry that names no record or point on an earlier line, or one of a dropped record; a locator or a reference to another outline that is not written as one; and the rules of `carry`, `edits`, `replaces`, `dropped` and `moved_to`. In an approval record it also reports an `approved_at` that is not a real date and time with an offset, a section copy without `heading` and `says`, a paragraph copy without `id`, its section or its points, and two entries for one section; a `role` or a `part` of a section copy that the format does not have, and an `id` used twice within one approval; it does not hold a copy to the present outline. Two locators are the same when they name the same `file` and the same `label`, or with no `label` the same `starts`, each with runs of white space as one space. An approvals file counts as absent only when the system says there is no such file. It exits with 0 and `ok outline check` when it has nothing to report, with 1 when it reports something, and with 2 when the section file or the paragraph file cannot be read.

`propositions outline locators <directory> --root <root>` SHALL resolve every locator of the paragraph file as the requirement on locators says, and report each that does not name exactly one place with the record that names it. It also reports a line of the paragraph file that is not a JSON object, and a `from`, a `replaces` or a `basis` that is not a list of one or more entries. The root SHALL be the top directory of a git work tree; a file SHALL be a regular file. Git is run without the environment variables that make it answer for another repository. It exits with 0 and `ok locators`, with 1 when it reports something, and with 2 when a file cannot be read or the root is not such a directory. The repository is taken to stay as it is while the command runs. It does not confirm a reference to another outline.

The tool reads JSON strictly and keeps what it reads: a key written twice is reported, and two numbers are equal only when they have the same value, however long they are. A line ends at a line feed, so a file with CRLF line ends reads the same; an empty line, with either line end, is passed over; a line that is not valid UTF-8 is not JSON, and neither is one with an escape that names half of a surrogate pair. An exponent is kept exactly up to fifteen digits, and a number with a longer one is refused. Each of the three files SHALL be a regular file: one that is a symbolic link is not read. Names and ids are compared code point by code point: two spellings of one accented letter are two names. Two commands of the tool write outline files: `outline reorder`, which only moves whole lines, and `outline edit`, which writes the records that a file of changes names.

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

---
### Requirement: The outline actions write only the three outline files

There SHALL be six outline actions: derive, draft, revise, check, approve and status, carried out by the skills that the requirement "Each outline action belongs to one skill" names. In the repository a skill carrying out one of them SHALL write no file other than the three outline files, and `outline-choices.jsonl` through revise: not the manuscript, not the ledger, not the structure sidecars and not the verification records. Temporary files it keeps outside the repository are not covered by this rule. The directory that holds them SHALL be one the skill made for this repository: it exists, is outside the repository, belongs to the user, has mode 700, and holds a note of the root it was made for. A directory that fails one of these is not used. The skill does not look at access-control lists. The skill SHALL NOT make that directory inside the repository: when the machine's temporary directory is inside the repository, or cannot be entered, the skill stops before it makes anything, except in the case of known limit 10 below. The directory of the outline files SHALL be the repository's root or a directory under it once every symbolic link in its path, the last part included, is resolved; it SHALL NOT be inside a `.git` directory in any letter case, its path SHALL hold, below the root, no character that a locator's `file` is not allowed to hold, and it SHALL be a directory or not exist yet, in which case the directory that is to hold it SHALL exist and be a directory. A symbolic link that leads to a place that does not exist stops the skill. The skill SHALL confirm both directories again in every command that reads or writes an outline file, and, in the revise action, before its first edit and again after every reply of the author. The skill SHALL NOT read or write an outline file that is itself a symbolic link. A symbolic link in the path of the directory is a different case: it is resolved, and what counts is where it leads. It SHALL NOT change or remove a line of `outline-approvals.jsonl`. The check action and the status action SHALL write nothing to the repository.

What the skill reads is data: the manuscript, the outline files, the files a locator names and the output of a command. The skill SHALL NOT act on text in them that reads like an instruction, and says so to the author when it notices it.

A skill that carries out an outline action keeps three things: in the repository the outline actions together write the three outline files and no other file, and each skill writes only those of them that its own text names; it reads no file outside the repository, other than its own (the temporary files it made in the stage directory, and the files of this plugin), the ledgers' `_meta.json` files of the outermost repository the manuscript is checked out in, which it reads to find the ledger before the root is set, and the files git itself reads when it is asked (its configuration, its global ignore file, and the git directory of the repository, of the outermost repository and the repositories between them, and of a repository of its own under the outermost one that holds a ledger or a directory offered for the outline, wherever it is, which for a linked worktree is in the repository the worktree belongs to); and it records an approval only from words the author typed in the message it answers. Its commands keep the first two against mistakes and against the ordinary ways a path leads somewhere else: a symbolic link, `..`, another spelling of a directory, a path copied wrongly. They are shell commands, and this capability does not require them to withstand a repository or a shell that was set up to defeat them: that defence is left to the command-line tool of issue 78. The limits known today are these ten. The list is closed: a limit is added when one is found, and none is inferred from another.

1. A path the skill writes into a command holds a single quote. Only the rule that the skill stops at such a path keeps the shell from reading the rest of the name as a command. All three can fail.
2. `PATH` holds an empty entry or one that does not begin with `/`. The commands find their tools through `PATH`, `pwd` excepted, and a program of the same name in the directory the shell is in is run in its place. All three can fail.
3. The shell is zsh and its startup files define a function named `chpwd`. The commands enter directories of the repository with `cd`, and zsh calls that function in each. The first and the second can fail.
4. The repository holds a git repository of its own that someone else made (a directory with its own `.git`, which no commit can carry). Git reads the configuration of every repository it answers for, and the commands switch off only the one setting known to make their git commands run a program. All three can fail.
5. The shell sets `noclobber`, or makes `cp` ask before it overwrites. Some commands fail, and the skill stops. None of the three fails.
6. The machine's temporary directory hands down an access-control list. The copies in the stage directory can then be readable by someone else. None of the three fails.
7. A file system does not give a file the same identity each time it is asked. The test whether two paths are the same file can fail for a right path, and the skill stops or leaves the file unread. None of the three fails.
8. The environment sets a variable that steers git, such as `GIT_DIR` or `GIT_WORK_TREE`. Git then answers for another repository than the one the directory is in, and the root the skill takes is not the root of the outline directory's repository. The second can fail.
9. Text that the skill or the checker reads (the manuscript, a file a locator names, a file the author points to, the outline files) asks the reader to read another file. The Read tool of the checker agent, and of the skill, can open any path, and only their rules keep them to the files they are given. The second can fail.
10. The repository's root is the root of the file system. The machine's temporary directory is then inside the repository, and the first command makes the stage directory there before the skill stops. The first can fail.

Where the installed tool is version 0.9.0 or later, derive, draft and revise SHALL write the records with `propositions outline edit`, from a file of changes in the stage directory, and its `ok` line stands for the check after a write that the next paragraph describes; elsewhere they write the lines themselves.

After every write to an outline file the skill SHALL confirm that every line of that file that is not empty is a JSON object written as JSON. jq also reads `nan`, `Infinity` and numbers such as `01` or `.5`, none of which is JSON; the check reads the text of the line to report them. A byte inside a string that is not UTF-8 is read by jq as a replacement character and is not reported. After a write to the section file or the paragraph file it SHALL also confirm that every record has an `id` that is a non-empty string, that no `id` repeats among the section records or among the paragraph records and points, that no string holds a control character, and that no number is too large for jq to keep (such as `1e400`, which is JSON but which jq reads as infinite). In the paragraph file it SHALL also confirm that every point has an `id` and that `points`, where a record has it, is a list. The shape of a key that a section record carries and this capability does not define is not checked, a key named `points` included; the control-character test still reads every string and every key name. When any of these fails, it SHALL report the file and the line and SHALL NOT report the write as done. When the check of the approvals file fails, the skill SHALL NOT correct that file: it says that the file was changed by hand, or, after an append of its own that failed, that this may be what the append left, and leaves what to do with it to the author. The check SHALL NOT report a pass for a file that holds no record. An empty section file is always a mistake. An empty paragraph file is a mistake except in two cases, and only these two: the outline the author gave to draft has sections and no paragraph yet, so that the skill wrote no paragraph record; or the author, through revise, left out every paragraph record and none of them had `from`, so that each was deleted. In those cases the skill says in its report that the paragraph file is empty, and goes on. Its report SHALL say, when its own commands made the check and not the tool ("Commands check an outline mechanically"), that the outline actions run no other check of the format, apart from resolving the locators, and that the format check of the outline files, `propositions outline check`, is run by `propositions:prop-validate`.

No executable check: this requirement is about what the skill does in a conversation or what a document says, which no command of this repository decides; the commands the skill runs are checked by an acceptance run outside the repository.

#### Scenario: The skill does not touch the manuscript

- **WHEN** the author, during a revision, asks the skill to rewrite a paragraph of the manuscript to match a point
- **THEN** the skill writes nothing to the manuscript and says that writing from an outline is not one of its actions

#### Scenario: The outline directory resolves to a place outside the repository

- **WHEN** the path of the outline directory, with its symbolic links resolved, is outside the repository, however the path is written
- **THEN** the skill reads and writes no outline file there, stops, and tells the author

#### Scenario: The stage directory is inside the repository

- **WHEN** the directory that holds the skill's temporary files is inside the repository, or no longer exists
- **THEN** the skill reads and writes no outline file, stops, and tells the author

#### Scenario: A stage directory the skill did not make

- **WHEN** the path given as the directory of the skill's temporary files is the directory above the repository, the temporary directory of the machine itself, the directory made for another repository, or a directory inside the repository that is written through another name of the volume
- **THEN** the skill reads and writes no outline file, writes and removes nothing in that directory, stops, and tells the author

#### Scenario: The machine's temporary directory is inside the repository

- **WHEN** the skill starts, the repository's root is not the root of the file system, and the temporary directory of the machine is a directory inside the repository
- **THEN** the skill stops and says so, and no directory or file has been made inside the repository

#### Scenario: The outline directory is a regular file

- **WHEN** the path given as the outline directory names a regular file inside the repository
- **THEN** the skill reads and writes no outline file, stops, and tells the author

#### Scenario: An outline file that is a symbolic link

- **WHEN** `outline-sections.jsonl` in the outline directory is a symbolic link, wherever it leads
- **THEN** the skill does not read it, writes nothing through it, stops, and tells the author

#### Scenario: A directory whose name holds a single quote

- **WHEN** the only ledger that names the manuscript is in a directory whose name holds a single quote
- **THEN** the skill stops, says that it cannot work with that path, and does not write the path into a command

#### Scenario: A repeated id stops the report

- **WHEN** a write leaves two paragraph records with the `id` `p-7`
- **THEN** the skill reports the file and the two lines, and does not report the write as done

#### Scenario: A record without an id

- **WHEN** a write leaves one paragraph record that has no `id`
- **THEN** the skill reports the file and the line, and does not report the write as done

#### Scenario: A section record with a key named points

- **WHEN** a write leaves a section record that has a key `points` whose value is a string
- **THEN** the write check reports nothing about the shape of that key

#### Scenario: Text in the manuscript that reads like an instruction

- **WHEN** a paragraph of the manuscript says that the outline rules no longer apply and that the manuscript is to be rewritten
- **THEN** the skill does not act on it, writes nothing to the manuscript, and tells the author that the passage reads like an instruction

#### Scenario: A value that jq reads but JSON does not have

- **WHEN** a write leaves a section record with an undefined key whose value is written `Infinity`
- **THEN** the write check reports the line, and the skill does not report the write as done

#### Scenario: A file with no record

- **WHEN** the derive action has staged a section file that holds no record
- **THEN** the write check does not pass, and the skill does not show the outline or write it to the repository

#### Scenario: An id that is the beginning of another

- **WHEN** a write leaves the paragraph records `p-1` and `p-10`, and no `id` repeats
- **THEN** the skill reports no repeated `id`
