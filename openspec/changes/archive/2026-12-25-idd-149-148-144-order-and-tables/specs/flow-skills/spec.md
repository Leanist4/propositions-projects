## ADDED Requirements

### Requirement: The flow skills arrange the order and check the tables beside the flow

`flow:flow-draft` SHALL arrange the ideas of a base text by the properties of the order that `plugins/flow/docs/FLOW.md` gives, SHALL move an idea only by one of the three operations, and SHALL show the author each idea moved with its operation and each place where a property would need another move. `flow:flow-revise` SHALL use the same operations when a comment asks for an order, SHALL name the operation in the tag, and SHALL make another move only when the author's words name that move. `flow:flow-draft` SHALL offer the rows of `CONTRIBUTIONS.md` and `DISPLAYS.md` that the base text gives when neither file is there, and SHALL write either file only when the author asks for it. `flow:flow-status` SHALL list what does not agree between the flow and the tables and notes beside it; such a difference is not one of the four conditions and does not change the next skill. When `flow:flow-revise` merges or splits an idea that a table or a note `> note: takes over:` names, it SHALL change the id there, and SHALL change nothing else in the tables without the author's word.

`propositions:flow-reader` SHALL report the properties with the eight kinds it has and with no new kind: cases that are not named, not treated or do not cover the claim as `GAP`; cases in another order than named, and a simple case before the general case it stands for, as `ORDER`; a topic taken up again as `RETURN`, a discussion section that does something else with a result being no finding; and an announcement of a later example or analysis SHALL NOT be reported as `FORWARD` while no step before that place needs it.

#### Scenario: A later analysis is announced

- **WHEN** a position of Section 1 says that Section 5 works through one winter timetable, and nothing before Section 5 uses its result
- **THEN** the sequential reader reports no finding of kind `FORWARD` for it

##### Example: the order and the kind of finding

| What the reader met | Finding |
| ------------------- | ------- |
| `K2` names three cases and the flow treats two | `GAP` |
| the cases are treated in another order than named | `ORDER` |
| one ferry is treated, and then any number of ferries, with no difference in kind | `ORDER` |
| the fare is closed in `K3` and taken up again in `K5` | `RETURN` |
| the discussion compares the change of the fare with an earlier study | none |
| `K1` announces the analysis of Section 5 | none |
| `K1` uses a number that only Section 5 derives | `FORWARD` |
