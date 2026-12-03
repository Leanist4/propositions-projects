## MODIFIED Requirements

### Requirement: Judging a flow belongs to prop-proofread and is done by agents that can only read

The request to have a flow judged SHALL be answered by `propositions:prop-proofread`, which judges and SHALL NOT change `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md`. It SHALL offer two procedures for a flow and run the one, or both, that the author asks for:

- the sequential reading: the agent `propositions:flow-reader` is given the path of `FLOW.md` and the part to examine and nothing else, reads the positions in order without looking ahead, and reports findings, each of one of the eight kinds `FORWARD`, `GAP`, `ORDER`, `RETURN`, `REPEAT`, `CONTRA`, `OVERCLAIM`, `WORDING`, with one of the severities `HIGH`, `MEDIUM`, `LOW`, the position, and the question a reader would ask there; at the end it lists the questions still open;
- the sentence check: the agent `propositions:flow-sentence-checker` is given the paths of `FLOW.md` and `DECISIONS.md` and the range of ideas to examine, and gives every point and every position of the range one line with one of `ok`, `finding` with the number of the item, or `cannot-tell`, against these five items and no other: (1) the sentence holds one main proposition; (2) what the sentence refers to can be identified from this sentence and the ones before it; (3) a sentence that states a gap or a criticism says what the problem is and whether the conclusion still holds; (4) every thread in the positions of an idea is in its point or has a recorded reason for being left out; (5) the sentence does what the author's recorded comment asks of it and no more. Item (5) applies to a sentence that a line `Applied:` of `DECISIONS.md` names as changed; a sentence that an entry names only under `To do in version <integer>:` holds a comment not yet applied, and item (5) does not apply to it. When the lines `Applied:` of more than one entry name a sentence, the checker SHALL judge it against the author's words of all of those entries together, and SHALL hold item (5) met only when the sentence does what each of them asks and does nothing that none of them asks. When those entries cannot all be met, the checker SHALL give `cannot-tell 5` if no item fails and the finding of that item if another item fails, and in either case its note SHALL name the headings of the entries that cannot all be met, so that the author decides. When one of those entries has no words of the author that say what was asked of the sentence, the checker SHALL hold that item (5) does not hold when the sentence fails what another of them asks, and otherwise that item (5) cannot be told; the line SHALL then give one of the three results as for any sentence, so that it gives `cannot-tell 5` only when no item fails, and a finding lists every item that does not hold.

Both agents SHALL be shipped by the `propositions` plugin and SHALL have the tool `Read` and no other. A reader SHALL be a fresh agent for each reading and SHALL NOT be given `SOURCES.md`, `REMOVED.md`, the conversation, an earlier version or an earlier report. The main sections and each appendix SHALL be read by separate readers, the appendix reader reading the main sections first as context. A flow with no idea before its first appendix line has no main sections to read: its whole flow is its appendices. Each agent SHALL be dispatched in the foreground, and what it returns SHALL be saved only after it has returned; no wake-up SHALL be scheduled for it. A request to read the corrected ideas again SHALL be taken as a sequential reading over the ranges that the lines `Read again in:` of the entries for the current version name, without asking the author for a part. When the directory of the flow holds no `FLOW.md`, no agent SHALL be dispatched. `propositions:prop-proofread` SHALL save each finished report under `readers/` of the flow, named as the format gives, and SHALL write no other file of the flow; a reply that examined nothing, an empty reply and a reply that is not a finished report SHALL NOT be saved. A point or position that a sentence report does not list has not been examined.

#### Scenario: The reader is not given the sources

- **WHEN** `propositions:prop-proofread` dispatches `propositions:flow-reader`
- **THEN** the task message names `FLOW.md` and the part to examine, and names no other file

#### Scenario: A finding has a kind from the list

- **WHEN** a reader reports that a position uses a term defined two ideas later
- **THEN** the finding is of kind `FORWARD`, has a severity, names the position and is written as a question

##### Example: findings and their kinds

| What the reader met | Kind |
| ------------------- | ---- |
| a symbol used before the position that defines it | `FORWARD` |
| a claim whose reason is not given before the next claim builds on it | `GAP` |
| an example placed before the question it illustrates | `ORDER` |
| a topic closed in one idea and taken up again three ideas later | `RETURN` |
| a sentence that says again what an earlier position said, with no new use | `REPEAT` |
| two positions that give the same quantity two different signs | `CONTRA` |
| a point that states more than its positions support | `OVERCLAIM` |
| a sentence the reader cannot parse | `WORDING` |

#### Scenario: A sentence report lists every sentence it examined

- **WHEN** the sentence check is run on ideas `K1` to `K3`, which hold three points and eleven positions
- **THEN** the report holds fourteen lines, one for each, and each line gives `ok`, `finding` with an item number, or `cannot-tell`

##### Example: lines of a sentence report

| Sentence | Line of the report |
| -------- | ------------------ |
| a point that joins three unrelated statements | `K2 point \| finding 1 \| three statements: ...` |
| a position that says "its inequality" with no inequality named before | `K2.3 \| finding 2 \| "its inequality": none named in K2.3 or before` |
| a position with one statement and nothing unnamed | `K2.4 \| ok` |
| a point that a line `Applied:` names as changed, when no entry gives the author's words for that change | `K3 point \| cannot-tell 5 \| Applied: names it as changed; no entry gives the author's words for that change` |

#### Scenario: The flow is unchanged by a judging

- **WHEN** `propositions:prop-proofread` finishes a procedure on a flow
- **THEN** the SHA-256 of `FLOW.md` and of `SOURCES.md` are what they were before, and the only new files are under `readers/`

#### Scenario: A flow of appendices only is read without a reading of the main sections

- **WHEN** the first idea of `FLOW.md` stands after its first appendix line and the author asks for a sequential reading of the whole flow
- **THEN** one reader is dispatched for each appendix and none for the main sections

##### Example: the readers of the whole flow

| The flow | Readers for the whole flow |
| -------- | -------------------------- |
| main sections and Appendices A and B | three: the main sections, Appendix A, Appendix B |
| main sections and no appendix | one: the main sections |
| Appendix A only, with no idea before it | one: Appendix A |

#### Scenario: A reader is waited for in the foreground

- **WHEN** `propositions:prop-proofread` dispatches a reader
- **THEN** it waits for the reader to return before it saves the report, and schedules no wake-up for it

##### Example: dispatching and saving

| How the agent was dispatched | When the report is saved |
| ---------------------------- | ------------------------ |
| in the foreground, waited for | after the agent has returned |
| in the background with a wake-up scheduled | not done: the procedure does not dispatch so |

#### Scenario: A comment not yet applied is not judged by item 5

- **WHEN** an entry of `DECISIONS.md` names `K2.3` only under `To do in version 4:` and the sentence check runs on version 3
- **THEN** the line of `K2.3` does not give `finding 5`

##### Example: when item 5 applies

| What `DECISIONS.md` says of `K2.3` | Item 5 for `K2.3` |
| ---------------------------------- | ----------------- |
| a line `Applied:` names `K2.3` as reworded | applies |
| only a line `To do in version 4:` names `K2.3` | does not apply |
| no entry names `K2.3` | does not apply |

#### Scenario: Two entries that agree on a sentence are both met

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` both name `K4.2`, the first asking it to name the second ferry and the second asking it to give that ferry's departure time
- **THEN** item 5 of `K4.2` is judged against both entries together: it holds when `K4.2` does what each of them asks and nothing that neither of them asks, and it does not hold when `K4.2` leaves one of them undone

##### Example: two entries that agree on a sentence

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: name the second ferry; `2026-12-02, version 3`: give its departure time | "The second ferry leaves at 7:10." | `K4.2 \| ok` |
| `2026-12-01, version 2`: name the second ferry; `2026-12-02, version 3`: give its departure time | "A second ferry also runs." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 asks for` |

#### Scenario: Two entries that conflict on a sentence go to the author

- **WHEN** the line `Applied:` of the entry `2026-12-01, version 2` names `K4.2` for adding the fare, the line `Applied:` of the entry `2026-12-02, version 3` names `K4.2` for dropping the fare, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `cannot-tell 5`, and its note names both entries by their headings

##### Example: two entries that conflict on a sentence

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: Reading the corrected ideas again takes its ranges from the records

- **WHEN** the author asks to read the corrected ideas again
- **THEN** the skill asks for no part, runs one sequential reading for each report named by a line `Read again in:` of an entry for the current version that is not yet in `readers/`, and runs none when there is no such report

##### Example: the readings of the corrections

| Lines `Read again in:` of version 3 and `readers/` | Readings run |
| -------------------------------------------------- | ------------ |
| `v3-read-K3-K3-1.md`, not in `readers/` | one, saved as `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` and `v3-read-B2-B2-1.md`, neither in `readers/` | two |
| `v3-read-K3-K3-1.md`, already in `readers/` | none: that reading has been made |
| no such line | none |

#### Scenario: A conflict on a sentence that fails another item gives that finding

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first for adding the fare and the second for dropping it, and `K4.2` joins three unrelated statements
- **THEN** the line of `K4.2` gives `finding 1`, and its note also names both entries by their headings

##### Example: a conflict on a sentence that fails another item

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | "The second ferry leaves at 7:10, the harbour café opens at six, and the fare is 40 crowns." | `K4.2 \| finding 1 \| three statements: the departure, the café and the fare; conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: An entry without the author's words among several

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first holds no words of the author that say what was asked of `K4.2`, and the second asks `K4.2` to give the departure time of the second ferry, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 5` when `K4.2` gives no departure time, and `cannot-tell 5` when it gives one

##### Example: an entry without the author's words among several

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: give the second ferry's departure time | "A second ferry also runs." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 asks for` |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: give the second ferry's departure time | "The second ferry leaves at 7:10." | `K4.2 \| cannot-tell 5 \| 2026-12-01, version 2 gives no words of the author for its change` |
