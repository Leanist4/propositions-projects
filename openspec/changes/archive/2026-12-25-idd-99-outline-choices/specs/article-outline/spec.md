## ADDED Requirements

### Requirement: An outline can hold paragraphs of which only some will stay

An outline MAY have a file `outline-choices.jsonl` beside its other files (issue 99). Each line is a group with these keys: `id`, a non-empty string that no other group has; `options`, a list of two or more options, each a list of one or more ids of paragraph records that do not carry `dropped`, no record being named twice in the file; and, only once the author chose, `chosen`, the number of the option taken, counted from 1. A group without `chosen` is open. The paragraph records themselves SHALL say nothing about a group. What this capability says of the three outline files (their directory, that none is a symbolic link, who writes them, that a file which is there and cannot be read stops a command) holds for this file.

Which records are in the article SHALL be worked out from the groups: a record of an option that was not chosen stays on its line unchanged and is not in the article. It SHALL NOT be written, listed in the map of a rewrite, counted as planned, or counted as opening or discharging a commitment, as a record that carries `dropped` is not.

`propositions outline check` SHALL report a group that breaks the format; a `uses` entry of a record that names a record, or a point of a record, in another option of its own group; one of a record in the article that names a record that is not in it because of a choice; and a commitment discharged that only such a record opens, or only a record in another option of the discharging record's own group. A commitment opened in two options of one group SHALL NOT be reported as opened twice.

An approval record SHALL hold in `choices` the groups that name one of the paragraphs it covers. A section stands as approved only while the groups that name one of its paragraphs are the approved ones, compared by `id` and as JSON values, with one exception: a `chosen` that the approved group did not have is no difference, because the approval covered every option. The approve action SHALL append no record while an open group names a paragraph of a section approved and one of a section that is not. It SHALL show each group that names a paragraph of a section shown. The status action and `propositions outline status` SHALL list the groups that are open.

`propositions outline length` SHALL give the number of records a section plans as two numbers, the least and the most over the options, when a group is open and the two differ.

The revise action SHALL write a group only when the author says that a paragraph is undecided, and `chosen` only when the author names the option. Before it changes a choice, it SHALL name each paragraph of the option given up that `outline-trace.jsonl` says was written, and say that its text is taken out of the manuscript first; no command removes it. Mode W of `prop-write` SHALL say the same before it writes a paragraph of another option. A record that an option names SHALL NOT be merged, split or left out, nor lose its last point, before the author settled the group: the line of the group is removed, and the records that do not stay are left out as any other record. The key `alternative_to`, which earlier outlines carry, is in no format and no command SHALL read it; the revise action tells the author and converts it only with the author's word.

The premise check SHALL examine no record that a choice took out of the article for a kind other than the sixth, and SHALL judge an open group with each option in place, naming the option a finding depends on.

#### Scenario: A paragraph with two places

- **WHEN** the author has not decided whether the paragraph on robustness closes the results or opens the discussion
- **THEN** each place has its own paragraph record, one group names the two, both sections are approved together, no text is written from either record, and once the author chooses the approval still stands

##### Example: what a group of choices may hold

| The line, for paragraph records `p-1` to `p-4` | Reported |
| --- | --- |
| `{"id":"g-1","options":[["p-2"],["p-3"]]}` | nothing |
| the same with `"chosen":2` | nothing |
| `{"id":"g-1","options":[["p-1","p-2"],["p-3"]]}` | nothing |
| the first with `"chosen":3`, or `"chosen":0` | chosen is not the number of one of the options, counted from 1 |
| `options` that is `[["p-2"]]`, `[["p-2"],[]]` or `["p-2","p-3"]` | options is not a list of two or more options, each a list of one or more paragraph ids |
| no `id` | a group has no id |
| an option that names `p-9` | an option names "p-9", which is no paragraph record |
| an option that names a record that carries `dropped` | an option names it, which carries dropped |
| `p-2` in two options | "p-2" is named twice |

##### Example: a record relies on a paragraph that may not stay

- **GIVEN** the group of `p-2` and `p-3`, open or with an option chosen, and a `uses` that names `p-2` or its point
- **WHEN** the format check reads the outline
- **THEN** `p-4` may name it while the group is open and when option 1 is chosen; with option 2 chosen the entry is reported as naming a record in an option that was not chosen; and `p-3` may never name it

##### Example: two options plan the same commitment

- **GIVEN** `p-2` and `p-3` that both open `c-1`, and `p-4` that discharges it
- **WHEN** the format check reads the outline with the group, open and chosen, and without it
- **THEN** it reports nothing with the group, and the second opening without it; when only `p-2` opens `c-1` and option 2 is chosen, the discharge is reported; and so is one by `p-3` of a commitment that only `p-2` opens

##### Example: sections with options are put in another order

- **GIVEN** `p-2` and `p-3`, the options of an open group in two sections, that both open `c-1`
- **WHEN** `propositions outline reorder` puts the second section first
- **THEN** it writes the order, because the outline is checked with its groups

##### Example: an approval covers the options

| Approved with | Now | The sections of `p-2` and `p-3` |
| --- | --- | --- |
| the group open | the same | stand as approved |
| the group open | option 2 chosen | stand as approved |
| option 1 chosen | option 2 chosen, or open | differ |
| no group | the group open | differ |
| the group open | no group, or another list of options | differ |

##### Example: a group in another section

- **GIVEN** an approval of a section `s-c` that has no paragraph of the group
- **WHEN** the status is asked for while the group is open
- **THEN** `s-c` stands as approved, and the status lists `g-1` as a group that waits for a choice

##### Example: sections that share a group are approved together

- **GIVEN** `p-2` in `s-a` and `p-3` in `s-b`
- **WHEN** the commands of the approve action record an approval of `s-a` alone with the group open, of both sections, and of `s-a` alone with option 1 chosen
- **THEN** the first appends nothing, and each of the other two appends a record that holds the group

##### Example: an outline without choices

- **GIVEN** an outline with an approval of the whole outline and no `outline-choices.jsonl`
- **WHEN** the check and the status read it, and again when a directory has that name
- **THEN** it stands as approved as before; and with the directory the status stops and says that the file cannot be read

##### Example: the number of paragraphs while a choice is open

- **GIVEN** two sections with two records each
- **WHEN** the length report is made with the group of `p-2` and `p-3` open, then with option 1 chosen, then with a group of `p-1` and `p-2` of the first section
- **THEN** each section plans `1 to 2` records; then 2 and 1; then 1 and 2

##### Example: a page with a group of choices

- **GIVEN** the group of `p-2` in `s-a` and `p-3` in `s-b`
- **WHEN** the page is made for `s-a` alone while the group is open, for the whole outline with option 2 chosen, and for an outline approved with option 1 chosen
- **THEN** the first shows the options, says beside `p-2` that the author has not chosen and that no approval can be recorded without the other section; the second says that `p-2` is not in the article; and the third shows the groups as approved and as they are now

## MODIFIED Requirements

### Requirement: outline-trace.jsonl records which outline record each written paragraph came from

The outline directory MAY hold a fourth file, `outline-trace.jsonl`, written only by `propositions write commit` (the capability `write`). Each line is one paragraph written from the outline: `outline`, the id of the paragraph record; `first_prop`, the id of the first proposition of the written paragraph; `section`, the id of the record's section; and `approval_line`, the line of `outline-approvals.jsonl` that held the approval the section stood on. When `article.json` names destinations, a line also holds `part`, the part its section went to; a line without it belongs to `main`. It is the only tie between a paragraph record and written text: the ids of paragraph records and the ids of paragraphs in `structure.json` have the same shape and are unrelated. The ledger and the structure sidecars do not change format for it.

`propositions outline trace <directory> --jsonl <ledger>` SHALL print, for each record, the paragraph record's id, the proposition's id and its location, tab-separated, then the problems and a count, and exit with 1 when any record is not an object with exactly those four keys (`outline`, `first_prop`, `section` strings, `approval_line` a number) and optionally `part` (one of `main`, `appendix`, `supplement`), names no paragraph record of the outline, names a proposition that is not exactly one live proposition of the ledger, names a proposition an earlier record names, or names a paragraph record that is in an option that was not chosen (`outline-choices.jsonl`) while its proposition is live, so that the paragraph is still in the manuscript; with 0 otherwise; and with 2 when a file cannot be read. For a record in an option that was not chosen, a retired proposition is no problem: its paragraph was taken out. When `article.json` names destinations, only the records of the parts whose destination names the ledger are checked this way; the others are listed as belonging to another document, as the requirement on destinations says.

#### Scenario: The trace is checked

- **WHEN** `outline trace` reads a trace whose records hold
- **THEN** it lists each with the proposition's location and exits with 0; a record it cannot follow is named and the command exits with 1

##### Example: the trace check reports a record it cannot follow

- **GIVEN** the structure fixture and the outline of the previous example, and a trace whose lines are a valid record for `p-1`, the same record again, a record naming `p-9` and the proposition `nobody`, and `{"outline": "p-1"}`
- **WHEN** `propositions outline trace` runs
- **THEN** it exits with 1 and reports that line 2 records a proposition already recorded on line 1, that `p-9` is no paragraph record, that `nobody` is no proposition of the ledger, and that line 4 is not a record

##### Example: the trace names a paragraph the author did not keep

- **GIVEN** `p-1` and `p-2` as the two options of a group, and a trace that says `p-1` was written
- **WHEN** `propositions outline trace` runs with option 1 chosen, and again with option 2 chosen
- **THEN** the first exits with 0, and the second with 1 and says that `p-1` is in an option that was not chosen and its paragraph is still in the manuscript

### Requirement: The outline is three files beside the ledger

The outline SHALL consist of three files in the directory that holds, or would hold, the manuscript's ledger, when that directory is in a repository that holds the manuscript: `outline-sections.jsonl`, `outline-paragraphs.jsonl` and `outline-approvals.jsonl`; and of a fourth, `outline-choices.jsonl`, only when the outline has paragraphs of which only some will stay (the requirement on them says what it holds). In each file every line that is not empty SHALL be one JSON object.

The repository is the git repository that holds the directory of the outline files (issue 91). The skill SHALL find it in two steps. First it finds the outermost repository the manuscript is checked out in: the git repository that holds the manuscript, or, when that repository is checked out as a submodule of another (as git reports it, from the index of the outer repository), the outermost repository above it, however many levels of submodules lie between; it looks for ledgers and outline files there, and the directory of the outline files SHALL be inside it. Once that directory is known, the git repository that holds it (for a directory that does not exist yet, the one that holds the directory that is to hold it) is the repository from then on, and its submodules are inside it. That repository SHALL hold the manuscript, and for a draft with no manuscript yet the directory where the author says the manuscript will be (or the nearest one above it that exists); when it does not, the skill SHALL stop and ask for a directory of a repository that does. The root SHALL only move down, to a repository inside the outermost one, and the skill SHALL refuse an outline directory that it would refuse later before it changes the root; to choose an outline directory outside the root, the skill starts again. The lines that begin every command that is given the outline directory SHALL ask git which repository holds it and SHALL stop when it is not the root: after a new session whose first command found the outermost repository again, when the outline directory's repository is below that one, and when the outline directory was changed to a directory of another repository, until the root is set again. The skill SHALL stop too when the outline directory is, or is inside, a submodule that is not checked out, where files could not be tracked, and when git finds no repository for it, which includes a directory in or under one laid out like a git repository. An answer of the author can choose the outline directory, but the boundary is still the one the first command found, narrowed to a repository inside it. When the manuscript is in no git repository, the skill SHALL stop and say why, and SHALL NOT take the boundary of the repository from an answer of the author. For a draft with no manuscript yet, the directory where the author says the manuscript will be stands in for it when the repository is found; when that directory does not exist yet, the nearest directory above it that does is used in its place, and the skill SHALL then tell the author which repository it found and ask whether the manuscript will be in it, and stop when it will not. A repository whose root is the root of the file system is not supported: the skill stops after its first command, which has already made its temporary directory inside it. That directory is not the directory of the outline files unless the author says so, and no ledger names a manuscript that does not exist yet. A repository that sits inside another without being its submodule is a repository of its own; a ledger of the outer repository is then outside the repository, does not name the manuscript, and cannot have the outline beside it. A directory under the repository's root counts as inside it even when it holds a git repository of its own. Wherever this capability says inside the repository, it means inside this one, and every path a locator gives is relative to its root; an outline therefore resolves in every checkout of the repository that holds it, on its own or as a submodule of any other. An outline written before this rule gives every path from the outermost repository. The skill does not convert such an outline and does not try to recognise one. When the root is a repository below the outermost one, its locators do not resolve and the check reports each of them; the skill then says that such an outline names its files from the outermost repository and that the path from that repository down to this one can be removed from each path. Removing it changes the records, so the sections whose records change no longer stand as approved. A path outside the new root is reported too, and no locator can name it any more. One case is not reported and is left to the author: a path that by chance names another file under the new root that holds the same label or opening words. Such an outline in a repository that does not hold the manuscript is refused like any other outline directory there.

The manuscript's main file SHALL be a regular file inside the repository that is not itself a symbolic link, is not inside a `.git` directory in any letter case, and that git lists: a file git tracks, or one git does not track and does not ignore (the requirement on locators says which repositories are asked). Its path from the root SHALL hold no character that a locator's `file` is not allowed to hold. When it is not such a file, the skill SHALL stop, say why, and not read it. A symbolic link in the path of the directory that holds it is a different case: it is resolved, and from then on the skill reads the manuscript by its real path.

Directories are compared by the name the system itself gives them, not by the way a path was written: a path through a symbolic link, in another letter case on a file system that ignores case, or through another name of the same volume leads to the same name. A file is named the same way: by its real path, with its directory named as the system names it, and only when that name and the path it was reached by are the same file. For the manuscript's main file and for a file a locator names, the last part of the name is the one the directory itself gives: `main.tex`, written for a file the disk has as `Main.tex`, is named `Main.tex`. When the directory holds two names for that file, the last part stays as it was resolved, which differs between the `realpath` macOS ships (the name the disk has) and GNU's (the name as typed). When git does not have that name, the whole path ignores letter case, and git tracks a path that differs from it only in letter case, the file counts as tracked and keeps the name it has by the rule above (its last part as the directory gives it), not the name git has; the `.tex` files the derive action follows are treated the same way. One such file is still refused: one whose name the repository ignores at its root, because it is asked about that name and answers so; a file in a submodule is not refused that way, because the repository gives no answer for it. The directory is looked into for the name only once the file is known to be inside the repository and outside `.git`. Wherever this capability says that a directory or a file is inside or outside the repository, it means by that name.

The outline SHALL NOT depend on a ledger: the directory can hold the three files without a `main.jsonl`. The skill SHALL use a directory without asking only when every `_meta.json` it lists in the outermost repository was read as one ledger and compared with the manuscript, exactly one of those ledgers names this manuscript, and the author's request names no other directory; it then uses that ledger's directory.

A ledger names one file at most. `docs/SCHEMA.md` writes a ledger's `source.file` from the "manuscript repo root"; when the git repository that holds the ledger is a submodule of another, some ledgers read that as the submodule's root and others as the root of the outermost repository. The skill reads `source.file` both ways, in this order: as a path from the root of the git repository that holds the ledger (for a ledger inside a submodule, the submodule's root), and then as a path from the root of the outermost repository. The first reading that leads to a regular file under the root of the ledger's own git repository decides which file the ledger names, and a file in a directory under that root counts also when the directory is a submodule or holds a git repository of its own; a reading that leads to no file, or to a file outside the ledger's own git repository, is not taken. The ledger names this manuscript when the file it names is the manuscript's main file, both resolved to real paths. The ledger of another paper, kept in a submodule or in a git repository of its own under the root, therefore does not name a manuscript of the outer repository. For the same reason a ledger that is kept in a git repository of its own, apart from its manuscript, names no file, and the skill asks. A `source.file` that holds a control character names no file.

A `_meta.json` that is a symbolic link, that is inside a `.git` directory in any letter case, or whose path holds a line break is not listed, is not read and does not count as a ledger; one whose path holds, below the root, another character that a locator's `file` is not allowed to hold is not listed, is not read and does not count as a ledger either, and the part of the path down to the root is not tested. Whether git ignores a `_meta.json`, or the directory of the outline files, is not asked: only the sources (the manuscript, the files it includes and the files a locator names) are held to what git lists. A listed `_meta.json` is read as one ledger when it holds exactly one JSON value, that value is an object, and the file passes the test of written JSON that the write check applies to an outline file: outside its strings it holds only `true`, `false`, `null` and numbers written as JSON writes them. A file that fails this test SHALL NOT be read as one ledger, even when the tool reading it accepts it; it is such a file when it holds `nan`, `Infinity`, or a number such as `01` or `.5` outside a string, or begins with a byte-order mark. As in the write check, a byte that is not UTF-8 is read as a replacement character and is not reported.

In every other case the skill SHALL NOT choose a directory itself. These are the cases, and the list is closed: no ledger names the manuscript; more than one does; there is no manuscript yet; a listed `_meta.json` could not be read as one ledger, or its comparison with the manuscript did not run to its end, in which case the skill also tells the author which one; or one ledger names the manuscript and the request names another directory. When the request names the directory of the outline files, every listed `_meta.json` was read as one ledger and compared, and no ledger names the manuscript or there is no manuscript yet, the request is the author's answer and the skill uses that directory. Otherwise it SHALL ask the author which directory to use. Outline files elsewhere in the outermost repository are then offered, not taken, because they can belong to another manuscript; when no ledger names the manuscript and the request names no directory, the skill SHALL also offer the directory that `propositions:prop-onboard` proposes for the ledger, by the rule of the specification `manuscript-onboarding`. When the command that lists the ledgers fails, the skill stops. Adding, changing or removing the outline files SHALL NOT change the ledger, its metadata, the structure sidecars or the verification records. The ledger's schema version does not cover the outline files, and neither does the rule that keeps the ledger in step with the manuscript (`rules/manuscript-jsonl-sync.md` of this plugin): a change to the manuscript obliges no change to the outline files.

A section record, a paragraph record, a point and a locator are allowed to carry keys that this capability does not define. An approval record SHALL carry no key other than the four this capability defines for it.

No string in a section record or a paragraph record, the name of a key included, SHALL contain a control character (U+0000 to U+001F), a line break included. Where the text has a line break, the string has a space.

#### Scenario: A manuscript without a ledger has an outline

- **WHEN** a directory holds the three outline files and no `main.jsonl`
- **THEN** the three files are an outline, and nothing in this capability asks for a ledger

#### Scenario: An undefined key is allowed in a paragraph record

- **WHEN** a paragraph record carries a key `length_target`, which this capability does not define
- **THEN** the record is a paragraph record like any other, and the key is part of its content

#### Scenario: Neither a ledger nor an outline exists yet

- **WHEN** the author asks for an outline of a manuscript that has no ledger and no outline files, and the request names no directory for the outline
- **THEN** the skill asks which directory the outline files go in before it writes them

#### Scenario: Outline files of another manuscript in the same repository

- **WHEN** no ledger in the outermost repository names this manuscript, that repository holds outline files in a directory that has no ledger, and the author asks for an outline of this manuscript
- **THEN** the skill offers that directory to the author and asks which directory to use, and does not read or write the outline files there before the author answers

#### Scenario: A manuscript in a submodule, with its ledger in the outer repository

- **WHEN** the manuscript's repository is checked out as a submodule of another repository, and the ledger that names the manuscript is in the outer repository
- **THEN** the repository is the outer one: the directory beside that ledger is inside it, and every `file` of a locator is a path relative to the outer repository's root

#### Scenario: A ledger inside a submodule names the manuscript

- **WHEN** the manuscript's repository is checked out as a submodule, holds the only ledger that names the manuscript, and that ledger's `source.file` is `main.tex`, a path from the submodule's root
- **THEN** the ledger names this manuscript, and the skill uses its directory without asking

#### Scenario: A repository inside another that is not its submodule

- **WHEN** the manuscript is in a git repository that sits inside another repository's directory without being registered as its submodule, no ledger of the inner repository names the manuscript, and the request names no directory for the outline
- **THEN** the repository is the inner one, a file of the outer repository is outside it, and a ledger of the outer repository is not used: the skill asks the author which directory of the inner repository to use

#### Scenario: A manuscript in no git repository

- **WHEN** the directory that holds the manuscript is in no git repository
- **THEN** the skill stops, says that it works only on a manuscript inside a git repository, and reads and writes no outline file

#### Scenario: A ledger written from the outer root

- **WHEN** the manuscript's repository is checked out as a submodule `paper/manuscript` of the repository, and the only ledger that names the manuscript sits inside the submodule with `source.file` `paper/manuscript/main.tex`, a path from the outermost repository's root
- **THEN** the ledger names this manuscript, and the skill uses its directory without asking

#### Scenario: A ledger kept in a repository of its own

- **WHEN** the directory `manuscript/propositions` is a submodule that holds only the ledger, with `source.file` `manuscript/main.tex`, and the manuscript `manuscript/main.tex` is in the outer repository
- **THEN** the ledger names no file, because the file is outside the ledger's own git repository, and the skill asks the author which directory to use

#### Scenario: A ledger whose directory git cannot answer for

- **WHEN** two ledgers have a `source.file` that leads to the manuscript, and the comparison of one of them fails because git gives no answer for its directory
- **THEN** the skill does not count the other as the only ledger that names the manuscript: it tells the author which comparison failed and asks which directory to use

#### Scenario: The ledger of another paper in a submodule

- **WHEN** the repository's own manuscript is `main.tex` at its root and has no ledger, and a submodule of the repository holds another paper with a ledger whose `source.file` is `main.tex`
- **THEN** that ledger does not name the repository's manuscript, and the skill asks the author which directory to use

#### Scenario: A source.file that both readings find

- **WHEN** a ledger inside the submodule `sub` has `source.file` `sub/main.tex`, and both `sub/sub/main.tex` and `sub/main.tex` exist
- **THEN** the ledger names `sub/sub/main.tex`, the file the reading from the submodule's root leads to, and does not name `sub/main.tex`

#### Scenario: A draft with no manuscript in a repository that has a ledger

- **WHEN** the author asks for a draft, there is no manuscript yet, the request names no directory, and the repository holds the ledger of another manuscript
- **THEN** the skill does not stop: no ledger names a manuscript that does not exist, and it asks the author which directory to use

#### Scenario: A _meta.json that cannot be read

- **WHEN** one ledger names the manuscript and another `_meta.json` in the outermost repository holds two JSON values
- **THEN** the skill tells the author which `_meta.json` could not be read as one ledger and asks which directory to use

#### Scenario: The request names another directory than the ledger's

- **WHEN** exactly one ledger names the manuscript and the author's request names a different directory for the outline
- **THEN** the skill says where that ledger is and asks which of the two directories to use

#### Scenario: A manuscript that is a symbolic link

- **WHEN** the path given as the manuscript's main file is a symbolic link to a file outside the repository
- **THEN** the skill stops, says why, and does not read the file

#### Scenario: A manuscript three submodules deep

- **WHEN** the manuscript's repository is checked out as a submodule of a submodule of a submodule of another repository, and the directory of the outline files is in the outermost one
- **THEN** the repository is that outermost one, and the skill does not stop for the number of levels

#### Scenario: The outline in the article's repository

- **WHEN** the manuscript's repository is a submodule of an article repository, the article repository is a submodule of an outer repository, and the directory of the outline files is in the article repository
- **THEN** the repository is the article repository, every `file` of a locator is written from its root, and the same locators resolve in a checkout of the article repository on its own

#### Scenario: A draft whose outline is in a repository beside the manuscript's directory

- **WHEN** there is no manuscript yet, the author says it will be in a submodule `paper`, and the directory of the outline files is in another submodule `ledgers`
- **THEN** the skill stops and asks for a directory of a repository that holds `paper`

#### Scenario: The outline directory changes to another repository

- **WHEN** the root was set for an outline directory in the outermost repository, and a later command is given an outline directory in a submodule of it
- **THEN** that command stops until the root is set for the new directory

#### Scenario: An outline directory that is refused does not change the root

- **WHEN** the directory given as the outline directory is a file, is inside a `.git` directory, or holds an outline file that is a symbolic link
- **THEN** the skill stops and the root stays as it was

#### Scenario: An outline directory in a submodule that is not checked out

- **WHEN** the outline directory is in the directory of a submodule that was not checked out
- **THEN** the skill stops and asks the author to check the submodule out or to name another directory

#### Scenario: An outline written from the outermost repository

- **WHEN** the root is the article repository, the outline files exist, and their locators give every path from the outer repository, as `article/manuscript/main.tex`
- **THEN** the check reports each locator as not resolving, the skill says that an outline written before this rule names its files from the outermost repository, and it changes no record itself

#### Scenario: A session that resumes without setting the root

- **WHEN** the outline directory is in a repository below the outermost one, and a new session runs the first command again and then a command that reads the outline, without setting the root to the outline directory's repository
- **THEN** that command stops

#### Scenario: The outline in a repository that does not hold the manuscript

- **WHEN** the directory of the outline files is in a submodule that holds only ledgers, beside the submodule that holds the manuscript
- **THEN** the skill stops, says that the outline goes in a repository that holds the manuscript, and asks for another directory

#### Scenario: The directory for a manuscript does not exist yet

- **WHEN** the author asks for a draft, there is no manuscript yet, and the directory where the author says the manuscript will be does not exist
- **THEN** the nearest directory above it that exists is used to find the repository, the skill does not stop because the directory is missing, and it asks the author whether the repository it found is the one the manuscript will be in

#### Scenario: A manuscript written in another letter case

- **WHEN** the file system ignores letter case, the disk has `paper/Main.tex`, git tracks it, and the author gives the manuscript as `paper/main.tex`
- **THEN** the skill reads the file, and the name it uses for it in every locator is `paper/Main.tex`

#### Scenario: A tracked file renamed on the disk in letter case only

- **WHEN** the file system ignores letter case, git tracks `part.tex`, the file was renamed on the disk to `Part.tex` without telling git, and the manuscript includes it
- **THEN** the file counts as tracked: the derive action reads it, under the name the disk has, `Part.tex`, when the directory holds no other name for that file

#### Scenario: A file system that tells letter case apart

- **WHEN** the file system tells letter case apart, git tracks `main.tex`, and `Main.tex` is another file, which git ignores
- **THEN** `Main.tex` is not a file git lists: that git tracks a path differing only in letter case does not vouch for it

#### Scenario: A ledger in a directory git ignores

- **WHEN** the only ledger that names the manuscript is in a directory that git ignores, and the request names no other directory
- **THEN** the ledger is listed and compared like any other, and the skill uses its directory without asking

#### Scenario: A backslash that was written as a JSON escape

- **WHEN** the `text` of a point was meant to hold the LaTeX command for the Greek letter beta and its backslash was written into the file once, so that the string holds a backspace character
- **THEN** the record does not meet this requirement

#### Scenario: A ledger file that is not written as JSON

- **WHEN** the only `_meta.json` in the outermost repository holds `{"source":{"file":"main.tex"},"extra":01}`
- **THEN** the skill does not read it as one ledger, tells the author which `_meta.json` could not be read, and asks where the outline files go

##### Example: the three files of an outline are read from one directory

- **GIVEN** a directory that holds `outline-sections.jsonl` with one section record and `outline-paragraphs.jsonl` with one paragraph record naming it, and no approvals file
- **WHEN** `propositions outline check`, `propositions outline status` and `propositions outline locators` are run on the directory
- **THEN** the first prints `ok outline check`, the second says that the section was never approved and ends with `ok status`, and the third prints `ok locators`

##### Example: an outline that passes the format check

- **GIVEN** an outline whose records carry every key of the format written as the format says: `role`, `part`, `parent`, `dropped` with `moved_to`, `carry` with `edits` and `from`, `replaces`, `uses` naming an earlier point and a record of another outline, `pending`, `basis`, `note`, and an approval record with `whole`
- **WHEN** the format check reads the three files
- **THEN** it reports nothing

---
### Requirement: An approval record stores what the author approved

Each line of `outline-approvals.jsonl` SHALL be an approval record with these keys and no others.

| Key | Required | Value |
| --- | --- | --- |
| `approved_at` | yes | The time of the approval, with its offset from UTC, such as `2026-11-13T16:30:00+08:00` |
| `statement` | yes | Words the author typed that state the approval, copied character for character from the author's message |
| `sections` | yes | A list of one or more entries |
| `whole` | no | `true` when `sections` has an entry for every section record of the section file as it was, in file order |
| `choices` | no | Copies of the groups of `outline-choices.jsonl` that name one of the paragraphs in `sections`, as they were |

An entry of `sections` SHALL be an object with two keys: `section`, a copy of a section record as it was when the author approved, and `paragraphs`, copies of all the paragraph records naming that section as they were, in file order, those that carry `dropped` included.

#### Scenario: An approval of one section

- **WHEN** the author approves the section `s-model`, which has four paragraph records, one of them carrying `dropped`
- **THEN** the approval record has one entry in `sections`, whose `section` is a copy of the record `s-model` and whose `paragraphs` holds copies of all four paragraph records in file order, and the record has no `whole`

##### Example: approval records the format check reports

- **GIVEN** six approvals files of one line each: an `approved_at` without a time and an offset, an empty `statement`, an empty `sections`, an entry without `paragraphs`, a `whole` that is `false`, and a line that is not JSON
- **WHEN** the format check reads each
- **THEN** it reports that line with what is wrong; a `statement` that holds a line break is not reported

---
### Requirement: A section stands as approved while it equals its latest approved copy

A section **stands as approved** when the last approval record that has an entry for it holds a `section` copy equal to the current section record and `paragraphs` copies equal, one for one and in the same order, to the current paragraph records naming that section, and the groups of choices that name one of those paragraphs are the ones it holds, as the requirement on paragraphs of which only some will stay says. Two records are equal when they are the same JSON value: the order of keys does not count, `1` and `1.0` are the same number, and every key counts, defined by this capability or not. Two numbers that differ are different however long they are: the skill does not run with a tool that reads 9007199254740993 and 9007199254740992 as the same number. A section for which no approval record has an entry does not stand as approved.

The **order of sections stands as approved** when the ids of the section records, in file order, are the ids of the `sections` entries of the last approval record whose `whole` is `true`, in the same order. With no such record, the order of sections does not stand as approved. Approving the sections one at a time therefore does not make the order of sections stand as approved: that takes one approval record that covers every section.

The **outline stands as approved** when every section stands as approved, the order of sections stands as approved, and every paragraph record names a section record in `section`.

A paragraph record whose `section` names no section record belongs to no section. It is in no `paragraphs` copy, so no approval covers it, and it is never shown with a section. While the paragraph file holds one, the outline does not stand as approved, whatever the approval records say.

A section is compared with its own records only. When a point of another section that one of its records names in `uses` changes, the section still stands as approved: no tool follows `uses` (issue 78).

The status action SHALL report, for each section, whether it stands as approved, and for a section that does not, whether it was never approved or differs from its latest approved copy. It SHALL report whether the order of sections stands as approved, every section removed since its approval, every paragraph record whose `section` names no section record, the number of points that carry `pending`, the number of records that carry `dropped` and the groups of choices that wait for the author. When every section stands as approved and the order of sections does not, it SHALL say that an approval of the whole outline is still needed. It SHALL decide equality on JSON values, not on the text of the lines. An approvals file that is empty or holds only blank lines holds no approval record. When the approvals file exists but cannot be read, or holds a line that is not empty and is not one JSON object written as JSON on its own (a record spread over several lines, two records on one line, a line of spaces, a value such as `nan`), it SHALL fail and say so, and SHALL NOT report a section as never approved. When the `sections` of an approval record is not a list of entries that each hold a `section` object and a `paragraphs` list of objects, it SHALL fail and say that the approvals file is at fault. Whenever it fails, nothing it printed is a status. Before it compares, the status action SHALL run the check of a write on the section file and the paragraph file and report no status when either fails, an empty paragraph file excepted: jq reads some values that are not written as JSON, such as `01`, as if they were. When it fails because the section file or the paragraph file is missing or is not a readable regular file, or holds a line that is not a record, the skill SHALL name the file, and the line when the check of a write finds it, and SHALL NOT correct or make the file in the status action: a file with such a line is corrected through revise, and a missing file is the author's to put back.

A section is **removed since its approval** when the order of sections does not stand as approved, the section is not in the section file, and its latest approved copy is in the last approval record whose `whole` is `true`, or in an approval record after that one; with no approval of the whole outline on record, any approved copy counts. Once an approval of the whole outline is recorded without the section, its removal is approved, and the section is no longer reported. When the order of sections stands as approved, the section file holds exactly the sections of the last approval of the whole outline, and no removal is waiting for an approval. A section that is put back after its removal was approved stands as approved when it equals its own latest approved copy, which an earlier record holds; the order of sections then does not stand as approved. The status action SHALL write nothing to the repository.

These conditions are what a later capability uses to decide whether text can be written from an outline (issue 51). This capability writes no text.

The status SHALL be decided by the command `propositions outline status`, whose lines are those of the skill's status command. An approvals file that is there and cannot be read SHALL stop the status: only a file that does not exist is an outline that was never approved.

#### Scenario: What one change does to the three conditions

- **WHEN** an outline has the sections `s-a` (paragraph records `p-1`, `p-2`) and `s-b` (paragraph record `p-3`), one approval record with `whole` true that covers both, and then exactly one of these changes is made

  | Change | `s-a` stands | `s-b` stands | Order of sections stands |
  | --- | --- | --- | --- |
  | The text of a point of `p-2` is reworded | no | yes | yes |
  | The lines of `p-1` and `p-2` are swapped | no | yes | yes |
  | `p-2` is moved to `s-b` | no | no | yes |
  | `p-3` is given `dropped` | yes | no | yes |
  | An undefined key `length_target` is added to `p-3` | yes | no | yes |
  | `p-1` is written again with its keys in another order and the same values | yes | yes | yes |
  | A section `s-c` with one paragraph record is added | yes | yes | no |
  | The lines of `s-a` and `s-b` are swapped, with their groups of paragraph records | yes | yes | no |

- **THEN** each condition holds or fails as the table says, and after the change in the seventh row `s-c` does not stand as approved because no approval record has an entry for it

#### Scenario: Status after a change

- **WHEN** the status action runs on that outline after the text of a point of `p-2` was reworded
- **THEN** it reports that `s-a` differs from its latest approved copy, that `s-b` stands as approved and that the order of sections stands as approved, and it writes no file in the repository

#### Scenario: A paragraph record that names no section

- **WHEN** every section of an outline and the order of sections stand as approved, and a paragraph record whose `section` is `s-typo` is then added, while no section record has that `id`
- **THEN** every section and the order of sections still stand as approved, the outline does not, and the status action lists that paragraph record

#### Scenario: An approval record spread over several lines

- **WHEN** a valid approval record in `outline-approvals.jsonl` has been rewritten by hand over several lines
- **THEN** the status action fails and says so, although the lines together are one JSON value

#### Scenario: An approvals file that cannot be read

- **WHEN** `outline-approvals.jsonl` exists and cannot be read
- **THEN** the status action fails and says so, and reports no section as never approved

#### Scenario: A section removed after the whole outline was approved

- **WHEN** an outline of the sections `s-a`, `s-b` and `s-c` has one approval record with `whole` true, and the section record `s-b` and its paragraph records are then deleted
- **THEN** the status action reports that `s-a` and `s-c` stand as approved, that the order of sections does not, and that `s-b` was removed since its approval; after the author approves the whole outline without `s-b`, it reports `s-b` no longer

#### Scenario: A section that was removed and put back

- **WHEN** the whole outline was approved with the sections `s-a` and `s-b`, `s-b` and its paragraph records were deleted, the whole outline was approved again without `s-b`, and `s-b` and its paragraph records were then put back as they were
- **THEN** the status action reports that `s-b` stands as approved and that the order of sections does not

#### Scenario: A line of the section file is a number

- **WHEN** the status action runs and one line of the section file holds the JSON value `5`
- **THEN** the skill reports no status, runs the check of a write on the section file and the paragraph file, reports the section file and that line, and changes no file

#### Scenario: The paragraph file is missing

- **WHEN** the status action runs, the section file exists and the paragraph file does not
- **THEN** the skill says that the paragraph file is not there, reports no status, and does not make the file

#### Scenario: A long number changed by one

- **WHEN** an approved section record carries an undefined key with the value 9007199254740993, and the value is then changed to 9007199254740992
- **THEN** the section does not stand as approved

#### Scenario: An approval record of the wrong shape

- **WHEN** a line of `outline-approvals.jsonl` is a JSON object whose `sections` is a list that holds a number
- **THEN** the status action fails, says that the approvals file is at fault, and reports no section

#### Scenario: Sections approved one at a time

- **WHEN** an outline of three sections has three approval records, each with an entry for one of the sections and none with `whole`, and nothing has changed since
- **THEN** each of the three sections stands as approved, the order of sections does not, the outline does not, and the status action says that an approval of the whole outline is still needed

##### Example: eight changes after an approval of the whole outline

- **GIVEN** the outline and the approval record of the scenario "Eight changes after an approval", and each of its eight changes made in turn
- **WHEN** `propositions outline status` is run after each
- **THEN** for each row it gives the three answers of the table, and after the seventh it says that `s-c` was never approved

##### Example: a section compared as a JSON value

- **GIVEN** the values `{"a":1,"b":[1.0,"x"]}` and `{"b":[1,"x"],"a":10e-1}`, the numbers 9007199254740993 and 9007199254740992, and the strings `\u00e9` and `e\u0301`
- **WHEN** each pair is compared
- **THEN** the first pair is equal, and the numbers and the strings are not

##### Example: sections approved one at a time

- **GIVEN** two sections, each with an approval record of its own and none with `whole`
- **WHEN** the status is asked
- **THEN** both sections stand as approved and the order of sections has no approval of the whole outline on record

##### Example: a section removed since its approval

- **GIVEN** an approval of the whole outline with `s-a` and `s-b`, and a section file that now holds `s-a` only
- **WHEN** the status is asked, and asked again after an approval of the whole outline that holds `s-a` only
- **THEN** the first answer lists `s-b` as removed since its approval, and the second lists nothing and says that the order of sections stands as approved

---
### Requirement: A premise check runs before an outline is shown for approval

Each time before the approve action shows sections for approval, the skill SHALL have those sections checked. The check SHALL begin with the checks the skill runs after a write, on the section file and the paragraph file it examines: a file that was changed by hand can hold a line that is not a record. When one of them fails, the skill reports the file and the lines, counts nothing and starts no agent. A paragraph file with no record is not reported as passing and does not stop the check: an outline can have sections and no paragraph record yet, so the skill says that the file is empty and goes on. The check reports findings of these eight kinds and no others.

1. **Not a sentence**: a `says` or the `text` of a point that is a heading, a label or a fragment.
2. **Not supported by its source**: a point whose record has `from`, or which has `basis`, and which the passages named do not state, or which they contradict. The passages named in `replaces` are not a source and are not read as support. For a record that carries `carry`, a difference between the point and the passage its `from` names is not a finding when the record's `edits` lists it, or when it only concerns where a cross-reference points or what number something has; this does not excuse a difference from a passage named in `basis`. The check looks up the passages of `from` and `basis` only and reports nothing about the passages of `replaces`. What a finding of any kind takes from the agent's report or from a record is shown inside a fenced code block, like record text at approval, with control characters written as code points.
3. **Nothing to check against**: a point that states a result, a number or a citation, in a record without `from`, and that has neither `basis` nor `pending`.
4. **Relies on something later**: a point that needs a term, a result or a claim that only a later record introduces, or a `uses` entry that names an id which is missing, is not on an earlier line, or belongs to a record that carries `dropped`.
5. **Section not carried**: a section whose `says` is neither stated nor supported by the points of its paragraph records and of the paragraph records of the sections under it. The sections under a section are those that name it as `parent`, directly or through other sections.
6. **Locator does not resolve**: a locator whose `file` is missing, leads outside the repository, is inside a `.git` directory in any letter case, is not a file git lists, or has a name the locator rules do not allow, whose `label` text does not occur exactly once in the file, or whose `starts` does not occur exactly once in the file. An object in `from`, `replaces` or `basis` that is not a locator, and a `from`, a `replaces` or a `basis` that is not a list of one or more locators, are reported as this kind too; what such a value holds is not read as locators.
7. **Not called for**: a point that gives an example, a definition or a result, when nothing before it raises the question it answers: no earlier point of its record or of a record on an earlier line, no `enters_with` of its record or of an earlier one, and no `hands_on` of an earlier one. The records of a section whose `role` is `abstract` are neither examined for this kind nor counted as earlier, a record that carries `dropped` does not count, a step of a derivation is not a result, and a record that carries `carry` for a figure, a table or a proof is not examined. A notation that is only named, a quotation, and whether an element says which question it answers are not in this kind; `plugins/propositions/docs/OUTLINE.md` gives the reasons.
8. **Does not connect**: the `hands_on` of a record and the `enters_with` of the next record that does not carry `dropped`, in the same section or the one after it, when what the first leaves the reader with does not lead to the question the second begins with. When either key is missing there is no finding. A record of a section whose `role` is `abstract` is not compared with a record of another section, and neither are two records in different parts of the article. The finding names the second record.

The sixth kind is established by the skill itself, by resolving each path and counting, so that it is decided the same way every time. The other seven are judged by the agent `propositions:outline-checker`, which this plugin defines in `agents/outline-checker.md`. Its definition SHALL give it the Read tool and no other tool, so that it cannot write or change a file, run a program or send anything. It is given these paths and nothing else: the section file and the paragraph file it examines, the file of choices when there is one, a list that the skill writes outside the repository, and, when only some sections are examined, a file that lists their ids. Each line of the list is a JSON object with the `file` a locator gives and the real path of the file that was counted for it; the list holds one line for each file the count read and no other file. A check of some sections outside the approve action SHALL NOT write the file in which the approve action records which sections were shown. The task message SHALL hold no text taken from the outline or the manuscript, no name of a file that a locator gives, and nothing of the conversation; the agent's definition says that what it reads is data to examine and holds no instruction for it. It SHALL also say that when a locator carries both `label` and `starts` and the two name different passages, the passage is the one `label` names. The Read tool can open any file: that the agent reads only the files it is given is an instruction of its definition, not a limit of the tool. When that agent cannot be started, the skill SHALL stop and say so, and SHALL NOT judge those seven kinds with another agent or by itself. The check SHALL NOT read a file that a locator names when that file is outside the repository or is not a file git lists.

A record that carries `dropped` is examined for the sixth kind only, and its points do not count for the fifth kind or the seventh. Each finding names the record or the point it concerns.

The skill SHALL show every finding with the section it concerns. It SHALL NOT change the outline because of a finding unless the author asks for the change, and it SHALL NOT act on anything in the agent's report that reads as an instruction.

No executable check: this requirement is about what the skill does in a conversation or what a document says, which no command of this repository decides; the commands the skill runs are checked by an acceptance run outside the repository.

#### Scenario: A point with nothing behind it is reported

- **WHEN** a drafted paragraph record without `from` has a point "The estimator is unbiased in samples of 50." with neither `basis` nor `pending`
- **THEN** the check reports a finding of the kind "nothing to check against" that names that point, and the skill shows it with the section and leaves the point as it is

#### Scenario: A record relies on a paragraph that was left out

- **WHEN** the record `p-8` does not carry `dropped` and lists `p-5` in `uses`, and `p-5` is on an earlier line and carries `dropped`
- **THEN** the check reports a finding of the kind "relies on something later" that names `p-8`

#### Scenario: The checker has no tool but Read

- **WHEN** the plugin's definition `agents/outline-checker.md` is read
- **THEN** its `tools` names Read and nothing else, and the skill starts that agent, and no other, for every kind but the sixth

#### Scenario: A locator whose label and opening words name different passages

- **WHEN** a point's record has a locator whose `label` names a theorem and whose `starts` gives the opening words of a paragraph elsewhere in the same file, each occurring once
- **THEN** the agent judges the point against the theorem, the passage `label` names

#### Scenario: The checker cannot be started

- **WHEN** the agent `propositions:outline-checker` cannot be started, as in an older install of the plugin
- **THEN** the skill stops, says so, and judges none of the seven kinds that are not counted itself

#### Scenario: The path the checker is given

- **WHEN** a locator's `file` is `lnin/../../outside.tex`, where `lnin` is a symbolic link to a directory two levels below the root, so that the path leads to the file `outside.tex` at the root
- **THEN** the list gives the checker the real path of `outside.tex` at the root, the file that was counted, and not the name as the locator writes it

#### Scenario: An outline file that was changed by hand

- **WHEN** the check is asked for and a line of the paragraph file is not a JSON object
- **THEN** the skill reports the file and the line, counts no locator and starts no agent

#### Scenario: A locator that leads outside the repository

- **WHEN** a paragraph record has a locator whose `file` leads to a file outside the repository
- **THEN** the check reports a finding of the kind "locator does not resolve" that names the record, and that file is not read and not quoted

#### Scenario: A definition nobody asked for

- **WHEN** the first point of a section defines a term, no earlier point uses the term, asks for it or makes a claim that needs it, and no `enters_with` or `hands_on` before it does
- **THEN** the check reports a finding of the kind "not called for" that names that point, and the skill leaves the point where it is

#### Scenario: Two paragraphs that do not connect

- **WHEN** `p-4` carries the `hands_on` "The benefit differs between the delays, so the reader asks why." and the next record `p-5` carries the `enters_with` "Which program was used to fit the models?"
- **THEN** the check reports a finding of the kind "does not connect" that names `p-5`; and it reports nothing when `p-5` carries no `enters_with`

---
### Requirement: The explanatory document describes the outline

`plugins/propositions/docs/OUTLINE.md` SHALL describe what the repository is, the three files and every key of their records, the locator, the three conditions (a section stands as approved, the order of sections stands as approved, the outline stands as approved) and what a paragraph record that names no section does to the last of them, what counts as an approval and the five things that do not, the eight kinds of finding of the premise check and the agent that judges seven of them, what a paragraph is for (`enters_with`, `hands_on`, `order`), the paragraphs of which only some will stay, how an outline and a flow stand to each other, and the six outline actions with the skill that carries out each.

It SHALL state that this capability writes no manuscript text and that text is written from an outline by `propositions:prop-write`, that the outline actions run no validator of the outline files, that `propositions:prop-validate` runs their format check `propositions outline check`, and which checks the outline actions run themselves. It SHALL state what an approval record does not establish: it does not say who approved, and anyone who can write to the repository can add one. It SHALL state that the tools the skill is allowed to use without a prompt are not limited by that allowance: that the skill writes only the three files and starts no agent other than the checker is kept by its commands and its rules. It SHALL state the three things the skill keeps and list the limits known today, saying for each which of the three it can make fail. It SHALL list the design questions this version leaves open.

No executable check: this requirement is about what the skill does in a conversation or what a document says, which no command of this repository decides; the commands the skill runs are checked by an acceptance run outside the repository.

#### Scenario: A reader decides from the document alone

- **WHEN** a reader who has only the document is given the three files of an outline
- **THEN** the reader can say for each section whether it stands as approved, and whether the order of sections and the outline stand as approved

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

After every write to an outline file the skill SHALL confirm that every line of that file that is not empty is a JSON object written as JSON. jq also reads `nan`, `Infinity` and numbers such as `01` or `.5`, none of which is JSON; the check reads the text of the line to report them. A byte inside a string that is not UTF-8 is read by jq as a replacement character and is not reported. After a write to the section file or the paragraph file it SHALL also confirm that every record has an `id` that is a non-empty string, that no `id` repeats among the section records or among the paragraph records and points, that no string holds a control character, and that no number is too large for jq to keep (such as `1e400`, which is JSON but which jq reads as infinite). In the paragraph file it SHALL also confirm that every point has an `id` and that `points`, where a record has it, is a list. The shape of a key that a section record carries and this capability does not define is not checked, a key named `points` included; the control-character test still reads every string and every key name. When any of these fails, it SHALL report the file and the line and SHALL NOT report the write as done. When the check of the approvals file fails, the skill SHALL NOT correct that file: it says that the file was changed by hand, or, after an append of its own that failed, that this may be what the append left, and leaves what to do with it to the author. The check SHALL NOT report a pass for a file that holds no record. An empty section file is always a mistake. An empty paragraph file is a mistake except in two cases, and only these two: the outline the author gave to draft has sections and no paragraph yet, so that the skill wrote no paragraph record; or the author, through revise, left out every paragraph record and none of them had `from`, so that each was deleted. In those cases the skill says in its report that the paragraph file is empty, and goes on. Its report SHALL say that the outline actions run no other check of the format, apart from resolving the locators, and that the format check of the outline files, `propositions outline check`, is run by `propositions:prop-validate`.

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

---
### Requirement: A command writes the page an author reads before approving

`propositions outline show <directory> [--copies <directory>] [--sections <file>] [--out <file.md>]` SHALL make a Markdown page of the sections named by the JSON list of ids in `--sections`, or of every section. With `--copies` it reads `shown-sections.jsonl` and `shown-paragraphs.jsonl` there, and `shown-choices.jsonl` when it is there, and the approvals of `<directory>`; without it, the three files of `<directory>`. Whether a section stands as approved SHALL be decided as `outline status` decides it.

- A section that was never approved SHALL be shown in full: every key of its record and of each paragraph record that names it.
- A section that differs from its latest approved copy SHALL be shown by each record that was changed (as approved, and now), added, removed or put in another order, with the sentence that the rest is as approved; when the groups that name its paragraphs were changed, also by each record that is in a group now; when a record was added, also by the ids of all its records in their order now, which show where it stands.
- A section that stands as approved SHALL be one sentence.
- When every section is shown, the page SHALL begin with the order of the sections, when it does not stand as approved, beside the approved order when there is one; and with each section removed since its approval, as it was last approved. A section that is not in the last approval of the whole outline is said to be added and shown in full. When fewer are shown and the order does not stand as approved or a section was removed, the page SHALL say that this is not part of the approval.
- Paragraph records that name no section SHALL be shown first, with the sentence that no approval can be recorded while they are there.
- `edits`, `replaces` and references to another outline SHALL be labelled wherever a record is shown.
- Each group of choices that names a paragraph of a section shown SHALL be shown before the sections, and each record of a group SHALL say which option it is in and whether that option was chosen.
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
