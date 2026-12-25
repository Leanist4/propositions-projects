## MODIFIED Requirements

### Requirement: Commands check an outline mechanically

The command-line tool SHALL have subcommands that read the outline files of a directory. The three below write nothing.

`propositions outline check <directory>` SHALL report what can be decided from the three files alone, each finding with its file and line: a line that is not a JSON object; a key written twice in one object; a string with a control character (not in the approvals file, where a statement holds the author's line breaks); a number too large for a double; a missing or mistyped required key; an `id` used twice; a `role` or a `part` the format does not have; a `parent` that names no section record on an earlier line; a record that is not dropped under a dropped parent or section; a `section` that names no section record; paragraph records of one section that are not on consecutive lines, or groups that do not follow the section file; a `uses` entry that names no record or point on an earlier line, or one of a dropped record; a locator or a reference to another outline that is not written as one; and the rules of `carry`, `edits`, `replaces`, `dropped` and `moved_to`. In an approval record it also reports an `approved_at` that is not a real date and time with an offset, a section copy without `heading` and `says`, a paragraph copy without `id`, its section or its points, and two entries for one section; a `role` or a `part` of a section copy that the format does not have, and an `id` used twice within one approval; it does not hold a copy to the present outline. Two locators are the same when they name the same `file` and the same `label`, or with no `label` the same `starts`, each with runs of white space as one space. An approvals file counts as absent only when the system says there is no such file. It exits with 0 and `ok outline check` when it has nothing to report, with 1 when it reports something, and with 2 when the section file or the paragraph file cannot be read.

`propositions outline locators <directory> --root <root>` SHALL resolve every locator of the paragraph file as the requirement on locators says, and report each that does not name exactly one place with the record that names it. It also reports a line of the paragraph file that is not a JSON object, and a `from`, a `replaces` or a `basis` that is not a list of one or more entries. The root SHALL be the top directory of a git work tree; a file SHALL be a regular file. Git is run without the environment variables that make it answer for another repository. It exits with 0 and `ok locators`, with 1 when it reports something, and with 2 when a file cannot be read or the root is not such a directory. The repository is taken to stay as it is while the command runs. It does not confirm a reference to another outline.

The tool reads JSON strictly and keeps what it reads: a key written twice is reported, and two numbers are equal only when they have the same value, however long they are. A line ends at a line feed, so a file with CRLF line ends reads the same; an empty line, with either line end, is passed over; a line that is not valid UTF-8 is not JSON, and neither is one with an escape that names half of a surrogate pair. An exponent is kept exactly up to fifteen digits, and a number with a longer one is refused. Each of the three files SHALL be a regular file: one that is a symbolic link is not read. Names and ids are compared code point by code point: two spellings of one accented letter are two names. One command of the tool writes outline files, `outline reorder`, and it only moves whole lines; the words of a record are written by the skill (issue 102).

The skill does not call these commands yet: the binary the plugin fetches is the one its lock file names, version 0.1.0, which does not have them (issue 102). Until it does, the skill's own commands stay as they are. For an outline that passes `propositions outline check`, `propositions outline status` SHALL print the lines the skill's status command prints, with one difference: in an id it writes the characters U+007F to U+009F, U+2028 to U+202E and U+2066 to U+2069 as escapes, so that a name cannot break or reorder a line of output; other characters that affect the direction of text are not escaped. A second difference concerns numbers alone: the tool compares them by their exact value, and `jq` cannot tell apart two numbers that differ only beyond what it keeps (an exponent of hundreds of digits' worth, such as `1e-999999999999999` and `2e-999999999999999`); for such numbers the tool's answer is the one this capability means. For files that do not pass the check the two can differ: the skill's command reads a record written across lines, and the tool does not.

##### Example: a missing file and a wrong argument

- **GIVEN** a directory with a section file and no paragraph file, and a directory whose two files hold a section record without `heading` and `says` and the line `[1]`
- **WHEN** the commands are run
- **THEN** `outline check` on the first exits with 2 and says which file it cannot read; on the second it reports three findings and exits with 1, and `outline status` exits with 2; `outline locators` without `--root`, or with a root that is not a directory, exits with 2

##### Example: an approvals file that cannot be read

- **GIVEN** an outline whose approvals file exists and cannot be read
- **WHEN** `propositions outline status` is run
- **THEN** it exits with 2 and says that it cannot read the file; it does not say that the sections were never approved

## ADDED Requirements

### Requirement: A command writes the page an author reads before approving

`propositions outline show <directory> [--copies <directory>] [--sections <file>] [--out <file.md>]` SHALL make a Markdown page of the sections named by the JSON list of ids in `--sections`, or of every section. With `--copies` it reads `shown-sections.jsonl` and `shown-paragraphs.jsonl` there, and the approvals of `<directory>`; without it, the three files of `<directory>`. Whether a section stands as approved SHALL be decided as `outline status` decides it.

- A section that was never approved SHALL be shown in full: every key of its record and of each paragraph record that names it.
- A section that differs from its latest approved copy SHALL be shown by each record that was changed (as approved, and now), added, removed or put in another order, with the sentence that the rest is as approved; when a record was added, also by the ids of all its records in their order now, which show where it stands.
- A section that stands as approved SHALL be one sentence.
- When every section is shown, the page SHALL begin with the order of the sections, when it does not stand as approved, beside the approved order when there is one; and with each section removed since its approval, as it was last approved. A section that is not in the last approval of the whole outline is said to be added and shown in full. When fewer are shown and the order does not stand as approved or a section was removed, the page SHALL say that this is not part of the approval.
- Paragraph records that name no section SHALL be shown first, with the sentence that no approval can be recorded while they are there.
- `edits`, `replaces` and references to another outline SHALL be labelled wherever a record is shown.
- A note equal to one already printed SHALL be named by the record that holds it, except in the two copies of a changed record.

Every word taken from a record SHALL stand in a fenced block whose fence is longer than any run of backticks in it, or on one line in a code span with the same property; a control character other than a line break, and U+007F to U+009F, U+2028 to U+202E and U+2066 to U+2069, SHALL be written as `U+` and its code point.

Without `--out` the page is printed. With it, the page is written and the counts are printed, with `ok outline written to <file>` last. `--out` SHALL name a `.md` file outside `<directory>`; a file that is there and was not made by this command is not replaced. The command exits with 0, or with 2 when a file cannot be read or written, a line is not a JSON object, or an argument is wrong.

#### Scenario: The author reads the page and not the reply

- **WHEN** an outline is to be approved
- **THEN** the page made from the copies holds what the approval covers, and the reply only the counts and the name of the file

##### Example: a page of an outline never approved

- **GIVEN** the copies of an outline with the sections `s-a` and `s-b`, one record each, both with the note `Ask the coauthor.`, and no approvals file
- **WHEN** `outline show o --copies stage --out stage/outline.md` runs
- **THEN** it prints `2 of 2 section(s): 2 never approved, 0 changed since the approval, 0 as approved`, and the page holds both sections in full and the note once

##### Example: a page after a change

- **GIVEN** an approved section with the records `p-1`, `p-2`, `p-3`, now holding `p-2`, `p-1` with another point, and a new `p-4`
- **WHEN** `outline show` runs
- **THEN** the page shows `p-1` as approved and now, `p-4` added, `p-3` removed and the change of order, and does not show the words of `p-2`

##### Example: the words of a record stay words

- **GIVEN** a section whose `says` holds four backticks, a line that begins with `#` and the character U+202E
- **WHEN** `outline show` runs
- **THEN** its block has a fence of five backticks, and the character is written `U+202E`

### Requirement: A command puts the sections in a given order

`propositions outline reorder <directory> --order <file> [--write]` SHALL write the lines of the section file in the order of a JSON list of section ids, and the lines of the paragraph file grouped by section in that order, each group in the order it had. Every line SHALL keep its bytes; a last line without a line feed is given one. It SHALL refuse, with exit 2 and nothing written, a list that does not name every section once and nothing else, a paragraph record that names no section, an empty line, and an order in which the outline does not pass `outline check` (a `parent` or a `uses` on a later line). The outline as it is before the command need not pass. Without `--write` it exits with 1 when something would change; it exits with 0 when it wrote, or had nothing to change. The section file is written first; when the paragraph file then cannot be written, the command says so and can be run again.

#### Scenario: A section is moved under another

- **WHEN** the `parent` of a section was edited and the section stands before its new parent
- **THEN** the list of ids in the new order moves the section and its records, and no record is typed again

##### Example: a section moved with its records

- **GIVEN** the sections `s-a`, `s-c` (with the `parent` `s-b`) and `s-b`, with one record each
- **WHEN** `outline reorder o --order order.json --write` runs with the list `["s-b", "s-c", "s-a"]`
- **THEN** both files hold the same lines in that order, and `outline check` passes
