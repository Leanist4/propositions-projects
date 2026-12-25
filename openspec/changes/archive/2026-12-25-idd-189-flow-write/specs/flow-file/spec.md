## ADDED Requirements

### Requirement: What the text needs from the flow is recorded in section notes and in WRITING.md

`SOURCES.md` MAY hold, after a section line, one note `> note: paragraph: <position ids>: <topic sentence>` for each paragraph of an idea, in the order of the text, and one note `> note: destination: <main text, appendix or supplement>` for a section or an appendix. The positions of a paragraph SHALL stand next to each other in `FLOW.md`; when an idea has such notes, each of its positions SHALL be in exactly one; and a topic sentence SHALL state nothing its positions lack. Without a destination note a section is main text and an appendix is an appendix. Both are of the kind `note` and need no new kind of line.

`WRITING.md` SHALL be kept beside the flow by `flow:flow-write`, with the six sections `## Written from`, `## Style rules`, `## Environments`, `## Changes of environments`, `## Placeholders and open places` and `## Read by the author`. It is no part of the flow, a reader is not given it and an approval does not cover it. What is done with an environment SHALL be one of `kept`, `moved to <place>`, `reworded`, `taken apart`, `not printed` and `new`.

Once there is text, a change of what is said SHALL begin in the flow, a change of wording alone in the manuscript, and a sentence the author has already rewritten SHALL be brought into the flow from the manuscript. A text SHALL cite a work as a whole and SHALL print a locator only for a direct quotation, a numbered result, equation, table or figure that the sentence uses, and a book or report in which the reader could not otherwise find the passage.

#### Scenario: A comment on the manuscript changes what is said

- **WHEN** the author writes on the printed text that a claim holds for the winter timetable only
- **THEN** the flow is changed first by `flow:flow-revise`, and then the text of that position by `flow:flow-write`

##### Example: where a change begins

| What is to change | Changed first | Then |
| ----------------- | ------------- | ---- |
| a claim, a condition, a number, a source, an example, or the order | the flow, by `flow:flow-revise` | the text of the changed positions, by `flow:flow-write` |
| the wording of a sentence, and nothing it says | the manuscript | nothing: the flow does not change |
| a sentence the author has already rewritten in the manuscript, whatever it changes | the manuscript, as it stands | the flow, by `flow:flow-sync` |

##### Example: notes for the text

| Line of `SOURCES.md` | In the format |
| -------------------- | ------------- |
| `> note: paragraph: K3.1, K3.2: Until March two ferries ran the crossings.` | yes |
| `> note: paragraph: K3.1, K3.4: Until March two ferries ran the crossings.`, with `K3.2` and `K3.3` between them | no: the positions do not stand next to each other |
| `> note: destination: supplement` under `# Appendix C. The program` | yes |

## MODIFIED Requirements

### Requirement: The order of a flow has six properties

The section "The order of a flow" of `plugins/flow/docs/FLOW.md` SHALL give six properties of the order, each of which can be decided for a flow: cases are named, with their order, before the first is treated, are treated in that order, and cover what the claim is about; a topic is treated in one idea or in ideas next to each other, and a statement stands at one position, where the reader first needs it, a discussion section that recalls a result to do something else with it being no return; a question the reader would ask at a position is answered before a step that depends on the answer; an order is changed only by named operations; the general case comes before the simple case that stands for it, unless the two differ in kind and the flow says in what; and a complete example or analysis that comes later can be announced, as a kind of road map, with its section and what it will do. It SHALL give three operations that leave the argument as it is: the exchange of two neighbouring ideas of which neither uses anything the other gives, the merging of an idea into the neighbouring idea of the same topic, and the moving of an idea to an earlier place before which everything it uses has been given. An operation SHALL move positions with their ids and sources and SHALL change no claim. Any other move SHALL be made only on the author's word for that move.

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

### Requirement: The format is written in one document

The file `plugins/flow/docs/FLOW.md` SHALL state the five kinds of line, the identifier rules, the nine roles, the two point exceptions, the properties of the order and the operations that change it, the five kinds of line of the sources file, the notes of an appendix, the two tables beside the flow, the record of the writing, support by analogy and when it is marked, the removed file, the decisions file, the report names, the approval entry, what the records show about each condition of a complete version, version 1 as `flow:flow-draft` writes it and the content of it that is not yet settled included, a flow in an earlier format, where the words of each condition end (the text of its numbered item up to the first colon), and when a finding of severity `HIGH` counts as answered. The skills of the `flow` plugin SHALL name that document for the format and SHALL NOT restate its tables. The skill and the agents of the `propositions` plugin that judge a flow cannot read a file of another plugin; they SHALL state only what they need (which file a reader is given, which is never given, and the five kinds of line), in the words of that document.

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
