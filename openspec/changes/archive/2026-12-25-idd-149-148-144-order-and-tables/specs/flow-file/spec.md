## ADDED Requirements

### Requirement: The order of a flow has six properties

The section "The order of a flow" of `plugins/flow/docs/FLOW.md` SHALL give six properties of the order, each of which can be decided for a flow: cases are named, with their order, before the first is treated, are treated in that order, and cover what the claim is about; a topic is treated in one idea or in ideas next to each other, a discussion section that recalls a result to do something else with it being no return; a question the reader would ask at a position is answered before a step that depends on the answer; an order is changed only by named operations; the general case comes before the simple case that stands for it, unless the two differ in kind and the flow says in what; and a complete example or analysis that comes later can be announced, as a kind of road map, with its section and what it will do. It SHALL give three operations that leave the argument as it is: the exchange of two neighbouring ideas of which neither uses anything the other gives, the merging of an idea into the neighbouring idea of the same topic, and the moving of an idea to an earlier place before which everything it uses has been given. An operation SHALL move positions with their ids and sources and SHALL change no claim. Any other move of an idea SHALL be made only on the author's word for that move, and a request of the author to correct a finding that asks for the move is such a word; a single position is moved as any other change of it is made.

#### Scenario: The cases of an argument are framed

- **WHEN** an idea names calm days, windy days and storms, and the ideas after it treat windy days and then calm days
- **THEN** the order does not have the first property: the cases come in another order than the one named, and storms are not treated

##### Example: whether an order has a property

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

#### Scenario: An idea is moved earlier

- **WHEN** a comment asks to bring together two ideas about the fare, and the second uses only terms given before the first
- **THEN** the second is moved next to the first or merged into it, its positions keep their ids and sources, and no claim is changed

##### Example: the operations that leave the argument as it is

| Operation | Allowed when |
| --------- | ------------ |
| exchange two ideas that stand next to each other | neither uses anything the other gives |
| merge an idea into the idea next to it | both are about the same topic, and one point covers the positions of both |
| move an idea earlier | everything it uses has been given before its new place |

### Requirement: Two tables can stand beside the flow

The directory of a flow MAY hold `CONTRIBUTIONS.md`, one row for each thing the article claims to have done with the place where it holds, its status and the ideas that carry it, and `DISPLAYS.md`, one row for each figure and table with what it shows, the idea it serves and its state. Neither is above the flow or made from it: they are for checking it, and where a table and the flow differ, the author SHALL say which is changed. A flow without them is in the format, a reader of the flow SHALL be given neither, an approval does not cover them, and a directory that holds only these two holds no flow. `flow:flow-draft` SHALL write them for a new flow and `flow:flow-revise` for a flow that exists, each only when the author asks for it. The status SHALL be one of `proved here`, `computed here`, `shown by the data here`, `published elsewhere` and `from another manuscript`; the state one of `exists`, `to be made` and `to be redrawn`. The rules for when an idea needs a display SHALL be written as the format's own and SHALL name the *Publication Manual of the American Psychological Association* as their source without quoting it.

#### Scenario: A contribution that no idea carries

- **WHEN** `CONTRIBUTIONS.md` holds a row `C2` with no idea of `FLOW.md`
- **THEN** the check of the table lists `C2`, and neither the table nor the flow is changed without the author's word

##### Example: what the check of the contributions lists

| `CONTRIBUTIONS.md` and the flow | Listed |
| ------------------------------- | ------ |
| `C2` names no idea | `C2`: no idea carries it |
| `C1` names `B9`, and `FLOW.md` has no `B9` | `C1`: `B9` is not in the flow |
| the discussion states a contribution that no row holds | the position that states it |
| `B1b` is in no row and not in the list below the table | `B1b`: serves no contribution, and no reason is given |
| `C3` has the status `published elsewhere`, and `B4.2` states it as a result of this article | `C3` and `B4.2` |
| each contribution has an idea, and each idea a contribution or a reason | nothing |

### Requirement: An appendix records what it takes over from the main sections

Directly after the line of an appendix, `SOURCES.md` SHALL hold one note `> note: takes over: <idea id>: <what the appendix gives for it>` for each idea of the main sections that the appendix serves, or `> note: takes over: nothing: <why it is there>`. The main sections SHALL hold no such note, so that the list is kept in one place. The note is a section note of the kind `note` and needs no new kind of line. Two things SHALL be checked: every idea such a note names is an idea of the main sections, and every appendix has at least one such note; an appendix without one, as in a flow laid out before this rule, SHALL be listed for the author and SHALL NOT be a format problem. A note `> displays:` names figures and tables; one written before this rule that names an appendix stays as it is.

#### Scenario: The mapping stands at the appendix only

- **WHEN** Appendix B gives the proof of a claim of idea `K3`
- **THEN** `SOURCES.md` holds `> note: takes over: K3: …` under the line of Appendix B, and no note about it under the section of `K3`

##### Example: notes of an appendix

| Line of `SOURCES.md` | Under | In place |
| -------------------- | ----- | -------- |
| `> note: takes over: K3: the proof that two crossings a day are the most one ferry can run` | `# Appendix B. Proofs` | yes |
| `> note: takes over: nothing: the glossary` | `# Appendix C. Terms` | yes |
| `> note: the proof is in Appendix B` | `# Section 2. Setting` | no: the main sections do not repeat the list |

## MODIFIED Requirements

### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the properties of the order and the operations that change it, the five kinds of line of the sources file, the notes of an appendix, the two tables beside the flow, support by analogy and when it is marked, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, version 1 as `flow:flow-draft` writes it and the content of it that is not yet settled included, a flow in an earlier format, where the words of each condition end (the text of its numbered item up to the first colon), and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

#### Scenario: A skill of the flow plugin names the format document

- **WHEN** the `SKILL.md` of a skill of the `flow` plugin is read
- **THEN** it names `docs/FLOW.md` of the plugin as the format and holds no table of the kinds of line or of the roles

##### Example: what a skill of the flow plugin holds about the format

| Text in a `SKILL.md` of the `flow` plugin | Allowed |
| ----------------------------------------- | ------- |
| `First read ${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md, the format of a flow and of the files beside it.` | yes: it names the document |
| `Decide each from the records, as the last section of the format document says.` | yes: it refers to the document |
| a table whose rows give `title`, `section`, `idea`, `point` and `position` with their forms | no: it restates the kinds of line |
| a table of the nine roles with what each position does | no: it restates the roles |

#### Scenario: The agents state the line kinds as the document does

- **WHEN** the definitions of the agents that judge a flow are compared with `plugins/flow/docs/FLOW.md`
- **THEN** the five forms of line they state are, character for character, the five forms of the document

##### Example: forms of line in the document and in an agent

| Kind | Form in `plugins/flow/docs/FLOW.md` | Form in `propositions:flow-reader` |
| ---- | ----------------------------------- | ---------------------------------- |
| idea | `## <idea id> <name>` | `## <idea id> <name>` |
| point | `> point: <one proposition>` | `> point: <one proposition>` |
| position | `- <position id> \| <role> \| <content>` | `- <position id> \| <role> \| <content>` |

#### Scenario: Two skills name one place for an answered finding

- **WHEN** the `SKILL.md` of `flow:flow-approve` and of `flow:flow-status` are read
- **THEN** each refers to the last section of `docs/FLOW.md` for when a finding of severity `HIGH` counts as answered, and neither states the two cases itself

##### Example: how a skill refers to an answered finding

| Sentence in `flow-approve` or `flow-status` | Allowed |
| ------------------------------------------- | ------- |
| "the findings of severity HIGH that are not answered, as the last section of the format document defines it" | yes: it refers to the document |
| "a finding is answered when the position it names was changed after the reading in answer to it" | no: it states a case itself |

##### Example: when a finding of severity HIGH is answered

| What the records hold after `v3-read-main-1.md` found `HIGH` at `K3.4` | Answered |
| ---------------------------------------------------------------------- | -------- |
| the clause of `Read as:` for `K3.4` in the entry that records its rewording after the reading names `v3-read-main-1.md` and quotes the finding's question | yes |
| the report holds two `HIGH` findings at `K3.4`, and the clause quotes the question of one | only that one |
| an entry of `DECISIONS.md` records the author's word on that finding | yes |
| `K3.4` was reworded after the reading for another comment, and no entry names the report | no: the finding is listed with that change beside it |
| nothing about `K3.4` after the reading | no |
