# The format of a flow

A flow is the plan of an article written as the sequence of steps a reader takes: ideas in reading order, each with one point and the positions that carry it. This document is the one place where the format of a flow is written. The skills of the `flow` plugin name it and do not restate it.

A flow lives in a directory of its own. The directory holds:

- `FLOW.md`, the flow file: everything a reader of the flow is given, and nothing else;
- `SOURCES.md`, the sources file: the version, the notes about each section, and one source line for every position;
- `REMOVED.md`, the positions that have left the flow;
- `DECISIONS.md`, the author's decisions and what was done with them;
- `readers/`, one report per reading;
- `APPROVALS.md`, the author's approvals, one entry per approval;
- `CONTRIBUTIONS.md` and `DISPLAYS.md`, when the author wants them: two tables the flow is checked against, which are no part of it;
- `WRITING.md`, once text has been written from the flow: what it was written from, and what was done with each environment.

A manuscript written from the flow is not in the directory of the flow; the section on the manuscript says how its text is linked to the positions.

Every example in this document is invented.

A note on the tables below: inside a Markdown table a bar that belongs to the text is written `\|`, so that it is not read as the edge of a cell. The bar stands for the single character `|`. In the files of a flow the bar is written plainly, as in this line:

```
- K3.4 | claim | The second ferry was withdrawn in March.
```

## The flow file, FLOW.md

`FLOW.md` consists only of lines of these five kinds, and continuation lines of a position:

| Kind | Form |
| --- | --- |
| title | `# <label of the article>: the flow`, the first line, once |
| section | `# Section <number>. <title>` or `# Appendix <capital letter>. <title>` |
| idea | `## <idea id> <name>` |
| point | `> point: <one proposition>`, the line immediately after an idea line |
| position | `- <position id> \| <role> \| <content>` |

In a position line the id ends at the first ` | `, the role at the second, and everything after the second is the content. A position is written on one line. When its content is continued on further lines, each continuation line begins with two spaces; it follows its position line or another continuation line, and a blank line between them carries no meaning. Blank lines are allowed between lines and carry no meaning; the one place where a blank line matters is after an idea line, because the point line is the line immediately after it.

A line of any other form is a format problem, and a skill that checks the format of the file reports it with its line number. The content of a position is what the reader is given: a source written after ` || ` on the position line, as earlier flow files did, is a format problem, because sources are kept in `SOURCES.md`.

Lines that are and are not in the format:

| Line | In the format | Notes |
| ---- | ------------- | ----- |
| `# A ferry timetable study: the flow` | yes | title |
| `# Section 2. Setting` | yes | section |
| `# Appendix B. Proofs` | yes | section |
| `## K3 Why the timetable changed` | yes | idea |
| `## K3b The winter exception` | yes | idea split off from K3 |
| `> point: The timetable changed because the second ferry was withdrawn.` | yes | point |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | yes | position |
| `> version: 3` | no | the version is kept in the sources file |
| `> hands on: To Section 3: the withdrawal date.` | no | section notes are kept in the sources file |
| `- K3.4 \| claim \| The second ferry was withdrawn in March. \|\| ledger: 0198f3a2` | no | sources are kept in the sources file |
| `### K3.4` | no | not one of the five kinds |

An abstract has no section line and no positions. It says again what the article says, and it is outside the flow, as the section on the manuscript written from a flow says. A claim that only the abstract makes is not lost with it: the skill that lays out the flow lists it for the author, who decides where the article says it.

A continuation line, here the second line of a position whose content holds a list:

```
- K4.2 | support | The withdrawal left two crossings a day:
  the early crossing and the evening crossing.
```

## Identifiers

An idea id is one capital letter followed by an integer, optionally followed by one lower-case letter that marks an idea split off from, or inserted after, the idea with the same letter and integer. A position id is formed when the position is created, from the idea it is created in: the id of that idea without its lower-case letter, a period, and an integer, so that the positions of `K3b` are written `K3.<integer>`. The prefix of a position id does not change afterwards: a position that has moved to another idea keeps its id and stands under an idea whose id its own id need not begin with, and that is not a format problem. An id is read as written; leading zeros are not removed.

Within one flow every idea id is unique and every position id is unique. A position keeps its id when it is reworded and when it moves to another idea. A new position takes the next integer that has not been used for that letter and integer in the flow file or in the removed file. An id that has left the flow is not given to another position. An idea id that has left the flow is not given to another idea: a new idea takes an id that `FLOW.md`, `REMOVED.md` and `DECISIONS.md` do not name.

When the ids `K3.1` to `K3.6` are in the flow file and `K3.7` is in the removed file, a position added to idea `K3b` is `K3.8`. A reworded `K3.4` still begins `- K3.4 |`.

| Id | Kind | Well formed | Notes |
| -- | ---- | ----------- | ----- |
| `K3` | idea | yes | |
| `K3b` | idea | yes | split off from K3 |
| `K03` | idea | yes | read as written; leading zeros are not removed |
| `k3` | idea | no | lower-case letter first |
| `K3.4` | position | yes | created under K3 or K3b |
| `K3b.4` | position | no | a position id drops the lower-case letter |
| `K3.4a` | position | no | no letter after the number |

Positions and the ideas they stand under:

| Position | Created under | Stands under | Format problem |
| -------- | ------------- | ------------ | -------------- |
| `K3.6` | `K3` | `K4` | none: the prefix stays that of the idea it was created in |
| `K3.9` | `K3b` | `K3b` | none: a position of `K3b` is written `K3.<integer>` |
| `K4.2` | `K4` | `K4` | none |

## Roles

The role of a position is one of these nine words and no other. A role outside the list is a format problem, and the skill that reports it names the nine roles.

| Role | What the position does | Boundary |
| --- | --- | --- |
| question | states a question the following positions answer | answerable by a later position of the same or the next idea |
| context | recalls a known fact, a cited result or the state of the literature | carries a citation in its sources, or is common knowledge of the field |
| definition | fixes the meaning of a term or symbol | the term is used only after it |
| claim | states a result or a thesis of the article or of a cited source | a claim of a cited source carries the citation in its sources |
| support | gives the reason for the preceding claim | follows the claim it supports |
| example | a concrete instance | the reader already has the question or the definition it illustrates |
| contrast | sets one statement against another | both sides are already in front of the reader |
| scope | states where a claim holds | follows the claim it limits |
| transition | hands the reader from one idea to the next | carries no new claim |

For some contents the table alone does not settle the role:

| Content | Role |
| ------- | ---- |
| an assumption or a condition that the article takes as given | `claim`; `scope` when it limits the claim before it |
| what was done, measured or computed, a step of a method | `claim`; the reason for doing it so is `support` |
| the body of a theorem, a lemma, a proposition or a corollary, or an algorithm | `claim` |
| the body of a proof | `support` |
| what a figure or a table shows | the role of the statement it makes, most often `claim` or `support` |
| a sentence that only points to a figure, a table or another place | none: it is part of the position that uses what is there, and no position of its own |

## Points

Every idea line is followed immediately by one point line. The point is one proposition that the positions of the idea support, limit or yield, and it adds no claim, number, condition or citation that the positions lack.

An idea that has a function and no proposition writes one of these two points, and these two functions are the only exceptions:

- `> point: — (function: road map)`, for an idea that only tells the reader the order of the sections;
- `> point: — (function: data availability)`, for an idea that only says where the data can be found.

Each is written exactly so. A point line whose text begins with the dash `—`, or with `(function:` after no more than spaces and dashes, is a function point; one that is not one of these two is a format problem. A point that holds the word `function` in another place is a proposition.

The line after an idea line:

| Line after `## K3 Why the timetable changed` | Result |
| -------------------------------------------- | ------ |
| `> point: The timetable changed because the second ferry was withdrawn.` | no problem |
| `- K3.1 \| question \| Why did the timetable change?` | the idea has no point |
| a blank line, then the point line | the idea has no point: the point line is the line immediately after |
| `> point: — (function: summary)` | a format problem: not one of the two function points |

## The order of a flow

A flow is judged by its order as well as by its sentences. These six properties hold of the order, and each can be decided for a flow. A seventh rule, one version at a time, is the last section of this document.

1. **Cases are framed.** When the argument proceeds by cases, the reader is told first which cases there are and in which order they come; the cases then follow in that order, each one named is discussed, and together they cover every case the claim is about.
2. **A topic is treated once.** What is said about a case or a topic stands in one idea or in ideas next to each other. A later idea does not take it up again, unless it does something else with it. The same holds of a statement: a fact, what a source says, or a definition stands at one position, where the reader first needs it, and a later position that depends on it refers back and does not state it again. An abstract is not covered by this, nor is a sentence that recalls a result in order to use it. A discussion section that recalls a result to interpret it, to compare it or to limit it does something else with it, and is not a return.
3. **The reader is not left with a question.** At every position, a question the reader would ask there is answered before the flow goes on to a step that depends on the answer. When three quantities are introduced and the next theorem compares two of them, what became of the third is said before the theorem.
4. **An order can be changed in named ways.** The three operations below leave the argument as it is.
5. **The general case comes first.** The general case is stated, then a claim that a simpler case stands for it, and then only the simpler case is discussed. The simpler case comes first only when the two differ in kind and not in size, and the flow says in what they differ.
6. **A complete example that comes later can be announced.** An idea can say that a worked example or a full analysis of data comes later, in which section it stands and what it will do. This is a kind of road map: it tells the reader where something is, and gives nothing that a step before that section needs.

Whether an order has a property:

| In the flow | Property | Holds |
| ----------- | -------- | ----- |
| `K2` names calm days, windy days and storms; `K3` treats calm days, `K4` windy days and `K5` storms | 1 | yes |
| `K2` names calm days, windy days and storms; `K3` treats windy days and `K4` calm days | 1 | no: another order, and no idea treats storms |
| `K3` treats the fare, `K4` the timetable, and `K5` gives a further reason for the fare | 2 | no: the fare is taken up again |
| `K3` gives the change of the fare in the Results, and `K9` compares it in the Discussion with an earlier study | 2 | yes |
| `K2` introduces the fare, the time and the distance; `K3` compares the fare and the time, and no position before it says that the distance is the time | 3 | no |
| `K3` treats an island with one ferry, and `K4` extends it to any number of ferries, with nothing that differs in kind | 5 | no: the general case comes second |
| `K1` says that Section 5 works through one winter timetable from the data to the decision | 6 | yes |
| `K1` uses the fare that only Section 5 derives | 6 | no: a step uses what comes later |

### Changing the order

An idea can be moved in these three ways without changing the argument:

| Operation | Allowed when |
| --------- | ------------ |
| exchange two ideas that stand next to each other | neither uses anything the other gives |
| merge an idea into the idea next to it | both are about the same topic, and one point covers the positions of both |
| move an idea earlier | everything it uses has been given before its new place |

An idea uses what its positions name: a term or symbol, a result, a claim or a question of another idea. An operation moves positions with their ids and their sources and changes no claim. After it, the point of a merged idea is written again, and every `transition` that stood at the old or the new place, and every position that says "the next section" or "as above", is read again and reworded where it no longer holds. Any other move, such as one that puts a step before something it uses, can change the argument: it is made only on the author's word for that move. A request of the author to correct a finding that asks for a move is such a word. These limits are about ideas: a single position is moved as any other change of it is made.

`flow:flow-draft` uses these operations to arrange the ideas of a base text and lists every idea it moved. `flow:flow-revise` uses them when a comment asks for an order, and names the operation in the tag and under `Applied:`, as in `K5 merged into K3`.

## The sources file, SOURCES.md

`FLOW.md` holds nothing that a reader of the flow is not to see: no source of a position, no note about a section, no version, no field, no record of a decision. Those are kept in `SOURCES.md` beside it, which consists only of lines of these five kinds:

| Kind | Form |
| --- | --- |
| version | `> version: <integer>`, the first line, once |
| field | `> field: <text>`, the line after the version line, when there is one |
| section | the section line of `FLOW.md`, repeated as written |
| section note | `> enters with: <text>`, `> hands on: <text>`, `> note: <text>` or `> displays: <text>`, one line each, after a section line |
| source | `- <position id> \| <sources>` |

The field line is optional. It stands directly after the version line and nowhere else, and it gives on one line, in the author's words, the field of the manuscript or the conventions the author names for it. It is written, changed or taken out only on the author's word. A flow without a field line is in the format. The field line decides one thing: whether support by analogy is marked, as the section "Support by analogy" says.

The version line is the first line. Blank lines are allowed between the lines of `SOURCES.md` and carry no meaning.

`SOURCES.md` repeats every section line of `FLOW.md`, in the order of `FLOW.md`. The notes of a section follow its section line, before the source lines of that section. `SOURCES.md` holds exactly one source line for every position of `FLOW.md`, under the section line its position stands under, in the order of `FLOW.md`, and no source line for an id that `FLOW.md` lacks.

The sources of a position name where its content comes from: a ledger proposition id (`ledger: <id>`), a place in the manuscript, or a cited work with its page. They hold the word `new` when the content is in no base text, the words `author to decide` while the author has a decision to make about it, a part `analogy: <the direct evidence that is missing>` when the section "Support by analogy" has the step marked, and one tag `v<integer>: <what changed>` for each version that changed it. The parts of a source line are separated by semicolons. When the author has decided, the words `author to decide` are taken out of the source line. Taking them out is not a change of the position: it has no tag, is not an item under `Applied:` and calls for no line `Read again in:`; a change that the decision makes to the position has its own.

A section note is one of four: `enters with` says what the reader holds on entering the section, `hands on` what the section gives to a later section, `note` anything else the writer records about the section, and `displays` which figure or table serves the section. A note `displays` written before this rule can name an appendix; it stays as it is, and the check of `DISPLAYS.md` below passes over the appendix.

What the appendices take over from the main sections is recorded in one place, at the beginning of the appendix: directly after the line of an appendix, `SOURCES.md` holds one note of the form `> note: takes over: <idea id of the main sections>: <what the appendix gives for it>` for each idea of the main sections that the appendix serves. The main sections hold no such note, so that there are not two lists to keep the same. An appendix is part of the article, and its ideas are part of the same flow. An appendix that takes over nothing says so, `> note: takes over: nothing: <why it is there>`. Two things are checked: every idea such a note names is an idea of the main sections of `FLOW.md`; and every appendix has at least one such note. An appendix without one is not a format problem, since a flow laid out before this rule has none; it is listed for the author.

```
# Appendix B. Proofs
> note: takes over: K3: the proof that two crossings a day are the most one ferry can run
> note: takes over: K7: the table of all winter crossings
```

Two more things about the text are recorded in section notes, once they are decided:

- the paragraphs of an idea, one note for each paragraph in the order of the text: `> note: paragraph: <position ids>: <topic sentence>`. The topic sentence is understood by a reader who has read only the paragraphs before it. The positions of a paragraph stand next to each other in `FLOW.md`, and each position of an idea with such notes is in exactly one of them. A topic sentence states nothing its positions lack. A skill that adds, moves or drops a position of such an idea, `flow:flow-revise` or `flow:flow-sync`, brings the notes into line in the same change, and lists a topic sentence that no longer fits for the author.
- the destination of a section or an appendix: `> note: destination: <main text, appendix or supplement>`. Without the note a section is main text and an appendix is an appendix. A reader is expected to read an appendix through; a supplement is only looked up, such as instructions for a program or a table of every value.

Both are decided before the flow is approved when they can be, since a note changes `SOURCES.md` and an approval stands only while that file is unchanged. So `flow:flow-revise` proposes them when the author asks for them, and `flow:flow-approve` says, before it asks for an approval, which ideas have no paragraph note.

```
# Section 2. Setting
> note: paragraph: K3.1, K3.2: Until March two ferries ran the crossings.
> note: paragraph: K3.3, K3.4: The withdrawal of one of them cost the island its midday crossing.
```

A reader of the flow is given `FLOW.md` and is never given `SOURCES.md`. No command is needed to prepare what the reader is given: the reader gets `FLOW.md` itself.

Lines of the two files side by side:

| Line of `FLOW.md` | Line of `SOURCES.md` |
| ----------------- | -------------------- |
| (none) | `> version: 3` |
| `# Section 2. Setting` | `# Section 2. Setting` |
| (none) | `> hands on: To Section 3: the withdrawal date.` |
| `## K3 Why the timetable changed` | (none) |
| `> point: The timetable changed because the second ferry was withdrawn.` | (none) |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | `- K3.4 \| ledger: 0198f3a2; v3: reworded (2026-12-02, version 3)` |
| `- K3.8 \| transition \| The next section asks what replaced it.` | `- K3.8 \| new; v3: added (2026-12-02, version 3)` |

When `FLOW.md` holds the positions `K3.1`, `K3.2` and `K3.4`, `SOURCES.md` holds one source line for each of the three, in that order, and none for `K3.3`. When `FLOW.md` holds `K3.8` and `SOURCES.md` has no line for it, a skill that checks the format of the two files reports `K3.8` as having no source line.

## Support by analogy

An argument by analogy rests a claim on a result about something else that is like it. In psychology that is usually not accepted as support for a hypothesis; in mathematics and in theoretical work it is ordinary. The flow marks such steps where the field does not accept them, so that the author sees which steps still need direct evidence.

A step, that is, a position, is supported only by analogy when one of these two holds and no position of the flow gives direct evidence for the claim:

- the study the step cites is about another construct, population or outcome than the claim, and the text gives no direct link between the two;
- the step says that the reasoning is the same as elsewhere, such as for the previous hypothesis, and does not give it.

The mark is put on the position that gives the support, or on the claim itself when the claim cites the study or says that the reasoning is the same. An `example` that only illustrates a claim supports nothing and is not marked.

The steps of a flow are marked only when the field line says that analogy is not accepted. It says so in two cases: it names psychology or a field of psychology and does not say that analogy is accepted; or it says in its own words that analogy is not accepted as support. In every other case, and in a flow without a field line, no step is marked.

| Second line of `SOURCES.md` | Steps supported only by analogy are marked |
| --------------------------- | ------------------------------------------ |
| `> field: psychology` | yes |
| `> field: social psychology, three experiments` | yes |
| `> field: transport studies; an analogy is not accepted as support for a hypothesis` | yes |
| `> field: psychology; this article may argue by analogy` | no |
| `> field: mathematics` | no |
| `# Section 1. Setting`, there being no field line | no |

The mark is one part of the source line of the step, `analogy: <the direct evidence that is missing>`. It says which study or reasoning would support the claim directly, holds no semicolon, and stands after the sources and before the tags. The step is also listed under `Left for the author:` of the entry of the run that marks it, with its id and the evidence that is missing. In a flow whose field line is `> field: psychology`:

| Line of `FLOW.md` | Line of `SOURCES.md` |
| ----------------- | -------------------- |
| `- P3.1 \| claim \| Passengers who choose their seat judge the crossing as shorter.` | `- P3.1 \| manuscript: Section 2, fourth paragraph` |
| `- P3.2 \| support \| Office workers who chose their music judged a task as shorter.` | `- P3.2 \| manuscript: Section 2, fourth paragraph; analogy: a study in which passengers choose their seat and judge the length of the crossing` |
| `- P4.2 \| support \| The reasoning is the same as for the first hypothesis.` | `- P4.2 \| manuscript: Section 2, fifth paragraph; analogy: the reasoning for this hypothesis, written out, and a study of the fare` |

A mark changes no line of `FLOW.md`. It is not a change of the position: it has no tag, it is not an item under `Applied:`, and it calls for no line `Read again in:`. A step is not removed, moved or reworded because of its mark without the author's word.

A mark is open until the author settles it, in one of two ways. The author has the step changed so that it no longer rests only on analogy, and the change takes the mark out of the source line; or the author says that the step stays as it is, and an entry of `DECISIONS.md` records those words and names the position under `Read as:`. In the second case the mark stays in the source line and is no longer open, until a later entry records a change of the position: a mark it carries then is open again. When the field line is changed or taken out so that it no longer says that analogy is not accepted, every mark is taken out in the same run. An open mark is not one of the conditions of a complete version and does not prevent an approval: `flow:flow-status` lists the open marks, and `flow:flow-approve` shows them before it asks.

## The tables beside the flow, CONTRIBUTIONS.md and DISPLAYS.md

Two tables can stand beside the flow. They are for checking it: neither is above the flow or made from it, and where a table and the flow differ, the author says which of the two is changed. `flow:flow-draft` writes them for a new flow and `flow:flow-revise` for a flow that exists, each only when the author asks for it. An entry of `DECISIONS.md` records that a table was written under `Read as:`, and not under `Applied:`, since it is no change of the flow. A flow without them is in the format. A reader of the flow is given neither, they are not covered by an approval, and a directory that holds only these two holds no flow, so that the author can write them first.

`CONTRIBUTIONS.md` lists what the article claims to have done, one row each:

```
| Id | Contribution | Where it holds | Status | Ideas |
| -- | ------------ | -------------- | ------ | ----- |
| C1 | The island lost its midday crossing because the second ferry was withdrawn. | Section 2 | shown by the data here | B1 |
| C2 | One ferry can run at most two crossings a day. | Appendix B | proved here | B1, B4 |

Ideas that serve no contribution:

- A1: the road map
```

The status is one of these five: `proved here`, `computed here`, `shown by the data here`, `published elsewhere` for a result that the article cites, and `from another manuscript` for a result that is neither published nor shown in this article. Four things are checked:

- every contribution has at least one idea of the flow, and every idea named is in `FLOW.md`;
- every contribution that the introduction or the discussion states is in the table, and every row of the table is stated there;
- every idea of the main sections serves a contribution or stands in the list below the table with the reason it is there;
- a contribution whose status is `published elsewhere` or `from another manuscript` is not stated in the flow as a result of this article.

`DISPLAYS.md` lists the figures and tables, one row each:

```
| Display | What it shows | Idea | State |
| ------- | ------------- | ---- | ----- |
| Figure 1 | the timetable before and after March | B1 | exists |
| Table 1 | the crossings of every winter day | B1b | to be made |
```

The state is `exists`, `to be made` or `to be redrawn`. Two things are checked: every display named in `FLOW.md`, or in a note `> displays:` of `SOURCES.md`, has a row and serves an idea of the flow; and no display is `to be made` or `to be redrawn` that the flow already speaks of as if the reader could see it, unless the row is listed for the author.

Whether an idea needs a display is decided by these rules, which are this format's own. Their source is the *Publication Manual of the American Psychological Association* (7th ed., 2020), Chapter 7, on tables and figures, whose checklists begin by asking whether the table or figure is necessary; the manual is named here and not quoted.

- A display is there because the reader understands the idea better with it, and not to fill space or to show that work was done.
- A few numbers go into the sentence. Numbers that the reader compares across rows and columns go into a table. A course, a shape or a relation, which the reader sees and does not look up, goes into a figure.
- A display adds to the text and does not repeat it: the text says what to see in it, and does not list its numbers again.
- A result that can be computed for every case is often read more easily as one figure than as a list of statements.

## The removed file, REMOVED.md

A position is its position line together with its continuation lines: when a position moves or leaves the flow, its continuation lines go with it, and a position that is unchanged byte for byte is unchanged in its continuation lines too.

A position is never deleted. A position that leaves the flow is moved into `REMOVED.md`: its position line and its continuation lines as written, followed by its source line as written, under a line

```
## removed from <idea id> in version <integer>: <reason in one sentence>
```

Every position id that was in the previous version is in the flow file or in the removed file, in exactly one of them and once. A new flow has an empty `REMOVED.md`.

```
## removed from K3 in version 4: its content is said by K2.1.
- K3.5 | context | Two ferries served the island until March.
- K3.5 | manuscript: Section 2, second paragraph
```

Where an id is after a revision:

| Id in version 3 | What version 4 did | `FLOW.md` | `SOURCES.md` | `REMOVED.md` |
| --------------- | ------------------ | --------- | ------------ | ------------ |
| `K3.4` | reworded | one line | one line | none |
| `K3.5` | dropped | none | none | position line and source line |
| `K3.6` | moved to idea `K4` | one line, under `K4` | one line | none |

## The decisions file, DECISIONS.md

`DECISIONS.md` holds one dated entry per decision, oldest first. An entry begins with a heading that gives the date, the time of day with its UTC offset when the conversation gives it, and the version the entry belongs to. Every heading names one entry: when `DECISIONS.md` already holds an entry with the same date, the same time of day when there is one, and the same version, the heading of the new entry ends with its count among them in brackets after the version, ` (2)` for the second, ` (3)` for the third, with a time of day or without one. A tag or a line that names an entry gives its heading as written, the count included. The entry then gives these fields, each on a line of its own:

- `Author's words:` the author's words verbatim, as a quotation under the field;
- `Read as:` how the words were read;
- `Applied:` what was changed, by position id; a change of a point is written as `<idea id> point` followed by what was changed and, for a change that an earlier entry recorded as to do, the heading of that entry, one item for each change;
- `Not applied, and why:` what was not changed, and the reason;
- `To do in version <integer>:` what the next version is to do, or `none`;
- `Left for the author:` what the author has still to decide, or `none`.

An entry may also carry lines `Supersedes:`, one for each earlier entry it replaces for one position or point, in the form `- Supersedes: (<heading of the earlier entry>) for <position id, or the idea id and the word point>`. A line `Supersedes:` replaces, and withdraws, every item of the earlier entry for that position or point. A line `Supersedes:` is written only from the author's words: when the author settles a conflict that a sentence check reported, or withdraws a request that an earlier entry recorded. The entry that carries it is the entry that records those words; when the words ask for no change, it is an entry of the current version that records `Applied: none`. Words that settle or withdraw and also ask for a change follow the rule "Words that both settle and ask" below. For that position or point, item 5 of the sentence check then leaves the earlier entry out, and when no entry naming that position or point under `Applied:` remains, item 5 does not apply to it. When the line withdraws an item that the earlier entry recorded under `To do in version <integer>:`, the withdrawal is the author's word to leave that item, in the sense of conditions 1 and 4: the version does not apply it. When the earlier entry records two items to do for one position or point and the author withdraws one and keeps the other, the line still withdraws both, and the entry that carries the line records the item the author keeps anew, under `To do in version <integer>:` with the same integer. An entry is written by one run of a skill: `flow:flow-revise` begins it, with its heading, the author's words and `Read as:`, before the flow is changed, and completes it, with its other fields and its lines `Read again in:` and `Releases:`, at the end of that run, except an entry written in one step, which the next sentence covers. An entry that `flow:flow-draft` writes, or that `flow:flow-revise` writes in one step to record comments, is completed when it is written. So is one that `flow:flow-revise` writes in one step for a settlement or a withdrawal alone, or for the author's word on content of version 1. An entry written in one step carries no line `Read again in:`, because it changes no line of `FLOW.md`. Once completed, an entry is never changed or removed: an earlier request stops counting only through a later line `Supersedes:`.

### Words that both settle and ask

The author's words can settle a conflict that a sentence check reported, or withdraw a request that an earlier entry recorded, and in the same words ask for a change. One rule covers them:

1. The settlement or the withdrawal is always recorded, in an entry of the current version. When an entry of the run records the words, that entry carries the lines `Supersedes:`. When none does, an entry is written for them, as for words that ask for no change, with `Applied: none`.
2. The request for a change takes the branch it would take if it stood alone: it is applied within the version when it is a correction, an item the version still owes or a comment the author says to apply at once; otherwise it is a comment that goes to the next version, and it is recorded under `To do in version <integer>:` only when the author agrees.
3. Whether a request is an item the version still owes is read from the entries and the tags, not from the content of the flow. A request that undoes an item applied in this version is a new comment: the tag shows that item as done.
4. An entry written for the settlement alone quotes the author's whole sentence under `Author's words:`, the request included. Its `Read as:` says which part the entry records, the settlement or the withdrawal, and that the request is not recorded. A request is not recorded when no entry lists it as an item to do; that the sentence is quoted does not record it.
5. An entry for the settlement alone is written once it is known that no entry of the run holds the words: after the request has been given its branch, and, when a new version was asked for, after that version was refused.

An entry of version 3 for words that settle and ask, when the author does not agree to record the request:

```
## 2026-12-03 10:05 +08:00, version 3

- Author's words:
  > Keep the fare out of K4.2; the later request stands.
- Read as: the conflict reported on K4.2 is settled for 2026-12-02, version 3, which drops the fare; this entry records the settlement only. The request to drop the fare from K4.2 is not recorded.
- Applied: none.
- Not applied, and why: the fare stays in K4.2; the request to drop it is a comment for version 4, and the author did not agree to record it.
- To do in version 4: none.
- Left for the author: none.
- Supersedes: (2026-12-01, version 2) for K4.2
```

### Readings that a change releases, and the form of an entry

An entry may also carry lines `Releases:`, in the form `- Releases: <report name>`. A reading is owed when a line `Read again in:` of an entry for the version gives its name, no line `Releases:` of a later entry names it, and its report is not in `readers/`. A line `Releases:` names a reading that is owed and whose range the change of this entry ends: an idea at an end of the range leaves the flow, the last end of the range now stands before the first, or the two ends of the range now stand in different parts of the flow, the main sections being one part and each appendix another. The entry that makes that change carries the line, and the reading it names is released: it is no longer owed. The ideas of the released range that are still in the flow count among the changed ideas of this entry, so that its lines `Read again in:` cover them. A name that a line `Releases:` names stays taken: no later line `Read again in:` gives it again.

```
## 2026-11-30 10:15 +08:00, version 2

- Author's words:
  > The example of the early crossing should come after the question it answers.
- Read as: move K2.3, the example, after K2.1, the question it illustrates.
- Applied: none; a comment on a version goes to the next version.
- Not applied, and why: K2.3 is not moved in version 2; the comment is not a correction of fact, of mathematics or of citation.
- To do in version 3: move K2.3 after K2.1.
- Left for the author: none.
```

Headings with and without a time of day:

| Heading | When it is written so |
| ------- | --------------------- |
| `## 2026-11-30 10:15 +08:00, version 2` | the conversation gave the time |
| `## 2026-12-02, version 3` | the conversation gave no time |
| `## 2026-12-02, version 3 (2)` | the conversation gave no time, and `DECISIONS.md` already held one entry headed `2026-12-02, version 3` |
| `## 2026-11-30 10:15 +08:00, version 2 (2)` | the conversation gave the time, and `DECISIONS.md` already held one entry headed `2026-11-30 10:15 +08:00, version 2` |

An entry that settles a conflict the sentence check reported on `K4.2`, where `2026-12-01, version 2` asked to add the fare and `2026-12-02, version 3` to drop it:

```
## 2026-12-03 09:10 +08:00, version 3

- Author's words:
  > Keep the fare out of K4.2; the later request stands.
- Read as: the conflict reported on K4.2 is settled for 2026-12-02, version 3, which drops the fare.
- Applied: none; K4.2 already gives no fare.
- Not applied, and why: none.
- To do in version 4: none.
- Left for the author: none.
- Supersedes: (2026-12-01, version 2) for K4.2
```

A tag in a source line names the comment it answers by the heading of its entry, as in `v3: reworded (2026-12-02, version 3 (2))`. A source line holds one tag for each version that changed its position. When a version changes a position more than once, its one tag names every change, each followed by the heading of the entry that holds its comment, the changes joined by `and`: `v3: reworded (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))`. A semicolon separates the parts of a source line and is not used inside a tag.

An entry can record several changes, one item for each. An item of an entry is found by the heading of the entry and the position id, or the idea id and the word `point`, that it names; the item of a position includes the clause of `Read as:` that names that position, and the item of a point the clause of `Read as:` that names that point. An entry can hold more than one item for one position or point: a tag tells them apart by the description of each change before its heading, a changed point is shown by each of its items, and a finding of severity `HIGH` is answered by a change when any item found so names the report and quotes the question of that finding, as the last section says. Within a tag, `and` joins two changes only directly after the closing parenthesis of the heading of a change, the outer one when the heading ends with a count, as in `(2026-12-02, version 3 (2))`. The description of a change, the text before the parenthesis that opens its heading, holds no parenthesised heading, so an `and` inside a description does not join two changes.

`Author's words:` always quotes the author. For corrections, it quotes the author's request for them verbatim, and `Read as:`, in the clause for each position the corrections change, names the report they answer when they answer one and quotes the question of each finding of severity `HIGH` of that report at that position that the change answers; the clause for the point of an idea that the corrections change does the same for each finding of severity `HIGH` of that report at `<idea id> point` that the change answers. When a finding is answered by a change made at another place than the one it names, as by a position added for it, the clause for the place of the change names the report and the position or point the finding names, and quotes its question.

Any change made to `FLOW.md` within a version after the version's sequential reading, that is, once `readers/` holds a report `v<version>-read-main-<integer>.md` or `v<version>-read-appendix-<letter>-<integer>.md`, is recorded in an entry that carries `Read again in:`. This holds for a correction, for an item the version owed and for a comment applied at once alike. The corrections a version accepts are these and no others: the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version. Adding `2 hours` for a bare `2` and removing `because the harbour was closed` from a position whose sources do not give it are corrections of the second and third kinds; they are made within the version, and they give the entry its lines `Read again in:` like any other change. The entry has one line `Read again in:` for each part of the flow that holds a changed idea, the main sections being one part and each appendix another. Each line names the report that the reading of the changed ideas of its part is to be saved as under `readers/`, `v<version>-read-<first changed idea of the part>-<last changed idea of the part>-<integer>.md`, a new name whose integer the section on readers' reports gives: one more than the largest integer of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` already give, so that no two lines `Read again in:` give the same name. A change that only removes positions is read at the idea they were removed from when that idea is still in the flow, and otherwise at the ideas on either side of where it stood.

```
## 2026-12-02 16:20 +08:00, version 3

- Author's words:
  > Correct the date in K3.4 and the sign in B2.3, as the readers found.
- Read as: K3.4 takes the date of the cited page, answering v3-read-main-1.md: "Which page gives the date of the withdrawal?"; B2.3 takes the sign of the derivation, answering v3-read-appendix-B-1.md: "Why does the sign change between B2.2 and B2.3?"
- Applied: K3.4 reworded; B2.3 reworded.
- Not applied, and why: none.
- To do in version 4: none.
- Left for the author: none.
- Read again in: v3-read-K3-K3-1.md
- Read again in: v3-read-B2-B2-1.md
```

A later entry of version 3 that removes idea `K3` before `v3-read-K3-K3-1.md` was made releases that reading and names the reading of the ideas on either side of where `K3` stood:

```
## 2026-12-03 11:40 +08:00, version 3

- Author's words:
  > Drop K3 now; what it says is in K2 and K4.
- Read as: a comment applied at once: remove the positions of K3, so that idea K3 leaves the flow.
- Applied: K3.1, K3.2, K3.3 and K3.4 removed to REMOVED.md; K3 left the flow.
- Not applied, and why: none.
- To do in version 4: none.
- Left for the author: none.
- Releases: v3-read-K3-K3-1.md
- Read again in: v3-read-K2-K4-1.md
```

## Readers' reports, readers/

The directory `readers/` holds one report per reading, named

```
v<version>-<read or sentences>-<scope>-<integer>.md
```

`read` is a sequential reading and `sentences` a sentence check. The scope is `main` for the main sections, which are everything before the first appendix line, `appendix-<letter>` for one appendix, or the first and last idea of a range of ideas, such as `K1-K9`. A range runs from its first idea to its last in the order of `FLOW.md`, and not by their numbers: when `K4` stands before `K3`, the range `K1-K3` holds `K4`. The integer of a new name is one more than the largest integer of the reports of that kind and scope already in `readers/` for that version and of the names of that kind, scope and version that lines `Read again in:` of the entries for that version already give, and 1 when there is neither. A missing number is not filled, so a new name is never the name of a report that was already there; and a name that a line `Read again in:` already gives is taken whether or not its report is in `readers/`, so no two lines `Read again in:` give the same name. A reading that answers a line `Read again in:` is saved under the name that line gives: that is not a new name, and the rule above does not apply to it.

| Reading | File name |
| ------- | --------- |
| first sequential reading of the main sections of version 3 | `v3-read-main-1.md` |
| second sequential reading of Appendix B of version 3 | `v3-read-appendix-B-2.md` |
| sentence check of ideas K1 to K9 of version 4 | `v4-sentences-K1-K9-1.md` |

The integer of the next report:

| Reports of the scope `K3-K3` of version 3 in `readers/`, and names that lines `Read again in:` already give | Name of the next report |
| ------------------------------------------------------- | ----------------------- |
| none | `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` |
| `v3-read-K3-K3-2.md` only | `v3-read-K3-K3-3.md` |
| `v3-read-K3-K3-1.md` and `v3-read-K3-K3-3.md` | `v3-read-K3-K3-4.md` |
| `v3-read-K3-K3-1.md`, and a line `Read again in:` already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/` | `v3-read-K3-K3-3.md` |

The reports are written by `propositions:prop-proofread`, which judges a flow and writes no other file of it.

`readers/` also holds the agreement reports of a manuscript with its flow, named as the section on the manuscript written from a flow says. They are not readings.

## The approval record, APPROVALS.md

One entry is appended to `APPROVALS.md` for each approval, and no earlier entry is changed or removed. An approval is of the whole flow. An entry holds the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown to the author, and the author's statement verbatim:

```
## approval 2026-12-02 15:40 +08:00

- version: 4
- FLOW.md: <the SHA-256 of FLOW.md as shown>
- SOURCES.md: <the SHA-256 of SOURCES.md as shown>
- Author's statement:
  > I approve this flow.
```

The two values are what `shasum -a 256 FLOW.md SOURCES.md` prints in the directory of the flow. A flow stands as approved while the SHA-256 of `FLOW.md` and of `SOURCES.md` equal those of the last entry of `APPROVALS.md`; after any change to either file it does not.

## The manuscript written from a flow

When the sentences of an article are written from a flow, the manuscript carries a marker before the text of each position. The marker is the one link between a position and its text: a skill that compares a manuscript with its flow finds the text of a position by its marker and by nothing else, and it does not guess which text carries which position in a manuscript that has no marker.

A LaTeX manuscript is one whose files have names that end in `.tex`. In it a marker is a comment line of one of two forms, alone on its line, with spaces allowed before the `%`:

- `% flow: <position id>`, or `% flow: <position id>, <position id>` with as many ids as needed, for positions set together in one sentence or one list. The text that follows carries the positions the marker names.
- `% flow: end`, which carries no position and ends the text of the marker before it.

A comment line that is of neither form is a marker problem when, after its `%` signs and any white space, it begins with the word `flow`, in any letter case, and then has a colon, the full-width `：` included, with or without white space before it, or, after white space, a position id: `%flow:K3.4`, `% Flow: K3.4`, `% flow：K3.4` and `% flow K3.4` are such lines, and `% the flow: a plan` is a plain comment. A marker problem names no position, and it ends the text of the marker before it. A marker stands on a line that TeX reads as source: a line of an environment that prints its lines as they are, such as `verbatim`, or of a `comment` environment holds no marker. Nor does a line that TeX passes over hold a marker or text: a line between `\iffalse` and its `\fi`, or after `\endinput` or `\end{document}`. The text of a marker holds no other marker: a footnote or an added sentence that carries a position of its own inside the text of another position shares one marker with it.

The text of a marker is the lines after it up to the line before the first of these: the next marker line of either form, the next marker problem, the next line that begins, after spaces, with one of the sectioning commands `\part`, `\chapter`, `\section`, `\subsection`, `\subsubsection`, `\paragraph` or `\appendix`, the whole name of the command, so that `\partial` is not one, or the end of its file. Blank lines and comment lines are not text. A heading therefore always ends the text of a marker.

Each position of `FLOW.md` whose text has been written is named by exactly one marker, and the markers stand in the order of the positions of `FLOW.md`, across the files of the manuscript in the order they are read: the markers of a file that another includes with `\input` or `\include` stand at the line of that command. A marker names only positions that `FLOW.md` holds. A line of the manuscript that is text and lies in the text of no marker is outside the flow, as an abstract, a heading or a caption written for no position is. A skill that compares a manuscript with its flow lists every such run of lines, by file and lines, and does not pass over it.

```tex
\section{Setting}
% flow: K3.4
The second ferry was withdrawn in March.
% flow: K4.1, K4.2
Two crossings remained: the early crossing and the evening crossing.
% flow: end
```

Lines of a manuscript and what they are:

| Line | What it is |
| ---- | ---------- |
| `% flow: K3.4` | a marker of `K3.4` |
| `% flow: K4.1, K4.2` | a marker of `K4.1` and `K4.2`, set together |
| `% flow: end` | the end of the text of the marker before it |
| `%flow:K3.4` | a marker problem: neither form |
| `% flow：K3.4`, with a full-width colon | a marker problem: neither form |
| `\section{Results}` | ends the text of the marker before it; outside the flow |
| `\begin{abstract}` before any marker | outside the flow |
| `The second ferry was withdrawn in April.` after `% flow: K3.4` | text of `K3.4` |

This document defines only the LaTeX form. A manuscript in another format needs a comment form of its own, which the typesetting does not print and which stands alone on a line, and a rule for where the text of a marker ends, both written here before a skill accepts it; until then a skill refuses a manuscript in another format and says why.

The text of a position differs from its content only in wording and in two deliberate ways, and these are the only deliberate differences:

1. A locator kept for checking: a page, section, equation or line of a cited work that the flow gives for the position and the text does not print. It is recorded in the flow itself, in the content or the source line of its position. A command that adds a checked citation adds only what it can look up, a page or a numbered thing such as a table; a section or a chapter is added by the author's decision with `flow:flow-revise`. The text cites a work as a whole, and prints a locator in three cases only: a direct quotation, a numbered result, equation, table or figure of the work that the sentence uses, and a book or report in which the reader could not otherwise find the passage.
2. A typesetting choice: positions set as a list, a table, a display or a footnote instead of as running sentences, with only the words that setting needs. It is recorded in a section note of `SOURCES.md` of the form `> note: typeset: <position ids>: <how they are set>`.

A check of agreement does not report a deliberate difference as a difference. Any other difference between the text and the content is one.

Two things that `flow:flow-write` puts into the text are no differences either:

- a placeholder, `{PENDING: <what is to be supplied>}`, which stands for something the author has still to give. It says nothing, so a check cannot tell yet whether the text of its position agrees: the result is `cannot-tell`, with the placeholder named in the note, unless the rest of the text differs, and no change of the flow is proposed because of it;
- the topic sentence of a paragraph. It stands in the text of the first position of its paragraph, after the marker, and adds nothing when it only says together what positions or the point of its idea say.

Differences and whether they are deliberate:

| Difference between the text and the position | Deliberate |
| -------------------------------------------- | ---------- |
| the page of a cited work is not printed | yes, a locator |
| `K4.1`, `K4.2` and `K4.3` are set as a list after `Three crossings ran:` | yes, a typesetting choice |
| the text says `April` where the position says `March` | no |
| the text adds `because the harbour was closed` | no |

Whether a manuscript says what its flow says is judged by `propositions:prop-proofread`, in its agreement check. Its report is saved under `readers/` as `v<version>-agreement-<first idea>-<last idea>-<integer>.md`, its integer one more than the largest integer of the agreement reports with that range and that version already in `readers/`, and 1 when there is none. An agreement report is not a reading: it counts for none of the four conditions of the last section.

A change that `flow:flow-sync` makes to bring the flow into line with its manuscript belongs to the current version: the version line does not change. It is recorded as a comment the author says to apply at once. `Author's words:` quotes the author's agreement to the changes shown and, for each position changed, the text of its marker as the author left it, each quotation after its file and line, so that a sentence check can judge the changed sentence against the author's words. `Read as:` names the agreement report. A change made after the version's sequential reading gives the entry its lines `Read again in:` like any other change.

### What follows the flow, and what follows the manuscript

Once there is text, a change begins on the side that decides it:

| What is to change | Changed first | Then |
| ----------------- | ------------- | ---- |
| a claim, a condition, a number, a source, an example, or the order | the flow, by `flow:flow-revise` | the text of the changed positions, by `flow:flow-write` |
| the wording of a sentence, and nothing it says | the manuscript | nothing: the flow does not change |
| a sentence the author has already rewritten in the manuscript, whatever it changes | the manuscript, as it stands | the flow, by `flow:flow-sync` |

The author can comment on either side and need not say which one is to be changed: whoever takes the comment sorts it by this table. When it is not plain whether a change of wording changes what is said, it is taken as a change of what is said.

## The record of the writing, WRITING.md

`flow:flow-write` keeps `WRITING.md` beside the flow. It is no part of the flow, a reader is not given it, and an approval does not cover it. It has these six sections, in this order, and a section with nothing in it says `none`:

- `## Written from`: the revision or the copy of the manuscript the writing began from, and one line for each section written so far, as below: the version, the SHA-256 of `FLOW.md` and of `SOURCES.md`, the heading of the last entry of `DECISIONS.md`, or `none`, all as they were when the text of the section was prepared, and whether the flow stood as approved then or the text is a working draft. The line is written anew when the section is brought into line with a later state of the flow, whether or not a sentence of it changed. What the flow changed since is read from the entries after that heading, and not from the version, since a correction, a comment applied at once and every change of `flow:flow-sync` stay within a version;
- `## Style rules`: the closed list the author gave, each rule with its id, in three parts, `used as it stands`, `set aside, with the reason`, and `the author's own`; or `none given`;
- `## Environments`: the table below, made once, before the first sentence was written;
- `## Changes of environments`: one line for each environment moved, reworded, taken apart, taken out or added since that table was made, with what decided it. `flow:flow-revise` or `flow:flow-sync` adds the line when it makes such a change, and `flow:flow-write` when the author decides one while text is written. The table itself is not made again;
- `## Placeholders and open places`: each `{PENDING: …}` in the text, with its position, and each change of the flow that the author declined for the text when its section was brought into line, with its position, the heading of its entry and the date. Such a row stays until the text has the change or the flow is changed back, and is taken up at the next update: the new line of the section under `## Written from` does not show it;
- `## Read by the author`: the ranges of positions whose text the author says they have read, with the date, only from the author's words. A later change of their text is shown to the author as old and new before it is written, also when only the wording changes.

```
## Written from

- began from: commit 4f1c2aa
- Section 2: version 3; FLOW.md <SHA-256>; SOURCES.md <SHA-256>; last entry 2026-12-02 16:20 +08:00, version 3; approved

## Environments

| Environment | In the manuscript | In the flow | What is done |
| ----------- | ----------------- | ----------- | ------------ |
| lemma `lem:fare` | main.tex | K5.2 | kept |
| theorem `thm:two` | main.tex | B1.4 | moved to Appendix B |
| table `tab:winter` | results.tex | none | not printed (the author, 2026-12-04: "leave the winter table out") |
| proposition, no label yet | none | K6.3 | new |

## Changes of environments

- lemma `lem:fare`: reworded, "at least 3 euros" is now "at least 4 euros" (2026-12-05 09:30 +08:00, version 4)
```

What is done is one of these six: `kept`, the body byte for byte; `moved to <place>`, the body byte for byte in another place; `reworded`; `taken apart`, its content now in positions of its own; `not printed`; and `new`. Each of the last five gives what decided it, unless the flow itself shows it by the place or the content of the position: the heading of the entry of `DECISIONS.md`, or, when the author decided it while the text was written and nothing the flow says changed, the author's words with the date, since `flow:flow-write` writes no entry. For an article without earlier text every row is `new`.

## A flow in an earlier format

A flow written before this format is recognized by its files: `FLOW.md` holds the version, notes about sections or, after ` || ` on a position line, the sources, and there is no `SOURCES.md`. No skill converts such a flow. It is taken up as a base text: `flow:flow-draft` lays out a new flow from it, as from a manuscript, and the earlier files stay as they are.

- The new flow has a directory of its own, begins at version 1, and has an empty `REMOVED.md`, no reports in `readers/` and no approval. Its ids are new, or are those of the earlier flow where they are well formed.
- The four conditions are asked of version 1 of the new flow and of the versions after it. They are not asked of the versions of the earlier flow, whatever its records say, and no id of the earlier flow has to stand in the new `FLOW.md` or `REMOVED.md`.
- A note about a section goes under the section it speaks of, judged by what it says and not by where it stands: an earlier file can hold the notes of a section before the heading of that section, that is, at the end of the section before. The new flow's first entry lists under `Left for the author:` each note that was moved so.
- Comment lines and rules that only separated parts of the earlier file are not notes and are not carried over.
- The version tags and the marks `new` and `author to decide` of the earlier flow are not carried over. The new flow marks its own positions: `new` for a content that is in no base text, the earlier flow being one, and `author to decide` where a decision is still open.
- A mention of an id of the earlier flow, in a content, a note or a source, is changed to the id its content has in the new flow. The first entry lists the changed mentions, and those whose content is in no position of the new flow.
- Text that belongs to no section, such as a history of the versions or a list of things to confirm, has no place in this format. It stays in the earlier file, and the first entry of the new `DECISIONS.md` names that file and says what it holds. A decision that is still open is listed under `Left for the author:`.

| In the earlier flow | In the new flow |
| ------------------- | --------------- |
| `> version: 7` in `FLOW.md` | `> version: 1` in the new `SOURCES.md` |
| `- K3.4 \| claim \| The second ferry was withdrawn in March. \|\| ledger: 0198f3a2` | the position in `FLOW.md`, and `- K3.4 \| ledger: 0198f3a2` in `SOURCES.md` |
| `> enters with: the two timetables.`, before the line `# Section 3. Results` and speaking of Section 3 | the same note under `# Section 3. Results`, listed in the first entry |
| `<!-- end of part 1 -->`, or a line `---` | nothing |
| a source `see K7.2`, whose content is now `K5.3` | `see K5.3`, listed in the first entry |
| a list of the changes made in versions 2 to 7 | nothing; the first entry names the earlier file that holds it |

## What the records say about a version

A version is complete when four conditions hold. The words of each condition are the text of its numbered item below up to the first colon, `N` being the version; the skills that ask about a version state each in these words. What follows the colon says how the records show it. `flow:flow-status` gives each condition in its report in its words followed by the first sentence after the colon; the sentences after that say more about the records.

1. Every change the version called for is in the files: each `Applied:` item of an entry headed version N, and each `To do in version N:` item of any entry, is shown in the files unless the author has left it. A changed position shows it by a tag of version N in its source line that names that change and the heading of the entry that holds its comment; two items on one position are two changes named in its one tag. A changed point, which has no source line, shows it by an item of its own in the `Applied:` line of an entry headed version N that gives `<idea id> point`, says what was changed, and, for a change that an earlier entry recorded as to do, names the heading of that entry; two changes to one point are two items. The words `<idea id> point` alone do not show a change. A dropped position shows it by standing in `REMOVED.md` under a heading of version N. An item for the field line is shown by the second line of `SOURCES.md`, and, when the field line was taken out, by its absence; when a version holds several such items, the last one is shown so, and it takes the place of the others. An item the author has left, as the fourth condition says, is not counted as missing here.
2. The whole flow has had a sequential reading by a reader who had read no earlier version: a report `v<version>-read-main-<integer>.md` for the main sections, which a flow with no idea before its first appendix line does not need, and a report `v<version>-read-appendix-<letter>-<integer>.md` for each appendix of `FLOW.md` that holds an idea. The main sections are everything before the first appendix line; a flow with no idea before its first appendix line needs no `main` report, and an appendix with no idea needs no report. Each report comes from a reader who had read no earlier version: `propositions:prop-proofread` gives each reading a fresh reader.
3. The corrections made after that reading have been read by another reader: every report that a line `Read again in:` of an entry headed version N names, and that no later entry releases, is in `readers/`. The corrections are every change recorded in an entry that carries `Read again in:`, as the decisions section above says. A version whose entries hold no such line has nothing to read again.
4. Every item that `DECISIONS.md` lists as to do for the version is done or carries the author's word to leave it: it is done when the files show it, and left when a later entry of `DECISIONS.md` quotes the author's word to leave it.

Version 1, as `flow:flow-draft` writes it, is read as follows. Its first entry records under `Applied:` that version 1 was laid out, with its new positions and the ideas it moved; that item needs no tag of version 1, and the files show it by what `flow:flow-draft` wrote and the marks it puts in the source lines: `new` for a position whose content is in no base text, and `author to decide` where the author has a decision to make. A part `analogy:` marks a step as the section "Support by analogy" says. Condition 1 is read for version 1 as for any version, that item excepted: each `Applied:` item of a later entry headed version 1, a change made within version 1, is shown in the files unless the author has left it. No entry lists an item as to do in version 1, since no entry precedes it and `flow:flow-revise` records each item to do under the version after the current one, or, for an item the author keeps when its entry is replaced, under the version that entry gave. Conditions 2, 3 and 4 are read as for any version.

Version 1 holds content that is not yet settled while a source line holds `author to decide`, or while its first entry lists under `Left for the author:` a claim with no support given, named by the id of its position, that no later entry settles. A later entry settles such a claim when it records the author's words about it and names the position under `Read as:`; words that leave the claim as it stands, as "this is a result of our own; keep it", settle it, and the entry then gives `Applied: none`. A first entry written before this rule can list such a claim without an id; it is then named by its words. The author settles this content before the flow is read, with `flow:flow-revise`, within version 1. Content that is not yet settled is not one of the four conditions: `flow:flow-draft` and `flow:flow-status` name `flow:flow-revise` as the next step while version 1 holds such content and has had no reading, `flow:flow-revise` and `flow:flow-approve` then name it first when they say what is missing, and a version 1 that was read with such content is judged by the four conditions like any other.

A finding of severity `HIGH` in a report under `readers/` is answered in two cases only: the position or the point it names was changed after the reading in answer to it, that is, an item of the entry of `DECISIONS.md` that records the change, found by the heading of the entry and the position id, or for a point the idea id and the word `point`, names the report and quotes the question of that finding in the clause of `Read as:` for that position or point; or an entry of `DECISIONS.md` records the author's word on it. A finding whose position or point was changed after the reading for another reason is not answered by that change, and neither is a finding whose question no such clause quotes. A change made at another place, a position added or another position or point changed, answers the finding when the item of that place, in its clause of `Read as:`, names the report and the position or point of the finding and quotes its question. `flow:flow-approve` shows the author every finding of severity `HIGH` that is not answered before it asks for an approval; such findings do not prevent it. Answered findings are not one of the four conditions.
