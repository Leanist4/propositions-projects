## ADDED Requirements

### Requirement: An abstract is outside the flow, and a content that no role names plainly has one

An abstract SHALL have no section line and no position in `FLOW.md`; it is outside the flow. `flow:flow-draft` SHALL list for the author each claim that only the abstract of the base text makes. The format document SHALL say which of the nine roles is given to an assumption, a step of a method, the body of an environment and a statement about a figure or a table, and SHALL add no role for them.

#### Scenario: A base text with an abstract and a method

- **WHEN** `flow:flow-draft` lays out an article whose abstract makes a claim that no section makes, and whose second section says how the crossings were counted
- **THEN** the flow has no section for the abstract, the claim is listed for the author, and the way of counting is a position with the role `claim`

##### Example: contents and their roles

| Content | Role |
| ------- | ---- |
| "We assume that no ferry runs in a storm.", before any claim that it limits | `claim` |
| "This holds when no ferry runs in a storm.", after the claim | `scope` |
| "Passengers were counted at each departure." | `claim` |
| the body of a proof in an appendix | `support` |
| "Figure 2 shows the winter crossings.", which says nothing about them | none: part of the position that uses the figure |

### Requirement: A finding can be answered by a change made at another place

A finding of severity `HIGH` SHALL count as answered also when the change made in answer to it stands at another place than the one it names, as a position added for it does, when the item of that place names, in its clause of `Read as:`, the report and the position or point of the finding and quotes its question. A range of ideas SHALL run from its first idea to its last in the order of `FLOW.md`, and not by their numbers.

#### Scenario: A position is added for a missing step

- **WHEN** `v3-read-main-1.md` holds a finding `GAP | HIGH` at `K3.4`, and the entry that adds `K3.8` in answer to it says under `Read as:`, for `K3.8`, that it answers `v3-read-main-1.md` at `K3.4` and quotes the question
- **THEN** the finding is answered, although `K3.4` did not change

##### Example: a change at another place

| The clause of `Read as:` for the added `K3.8` | The finding at `K3.4` is answered |
| --------------------------------------------- | --------------------------------- |
| names `v3-read-main-1.md` and `K3.4`, and quotes the question | yes |
| names `v3-read-main-1.md` and quotes no question | no |
| names no report | no |

##### Example: a range in the order of the flow

| Ideas in the order of `FLOW.md` | Range | Ideas of the range |
| ------------------------------- | ----- | ------------------ |
| `K1`, `K2`, `K4`, `K3` | `K1-K3` | `K1`, `K2`, `K4`, `K3` |
| `K1`, `K2`, `K3`, `K4` | `K1-K3` | `K1`, `K2`, `K3` |
