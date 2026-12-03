## MODIFIED Requirements

### Requirement: Judging a flow belongs to prop-proofread and is done by agents that can only read

The request to have a flow judged SHALL be answered by `propositions:prop-proofread`, which judges and SHALL NOT change `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md`. It SHALL offer two procedures for a flow and run the one, or both, that the author asks for:

- the sequential reading: the agent `propositions:flow-reader` is given the path of `FLOW.md` and the part to examine and nothing else, reads the positions in order without looking ahead, and reports findings, each of one of the eight kinds `FORWARD`, `GAP`, `ORDER`, `RETURN`, `REPEAT`, `CONTRA`, `OVERCLAIM`, `WORDING`, with one of the severities `HIGH`, `MEDIUM`, `LOW`, the position, and the question a reader would ask there; at the end it lists the questions still open;
- the sentence check: the agent `propositions:flow-sentence-checker` is given the paths of `FLOW.md` and `DECISIONS.md` and the range of ideas to examine, and gives every point and every position of the range one line with one of `ok`, `finding` with the number of the item, or `cannot-tell`, against these five items and no other: (1) the sentence holds one main proposition; (2) what the sentence refers to can be identified from this sentence and the ones before it; (3) a sentence that states a gap or a criticism says what the problem is and whether the conclusion still holds; (4) every thread in the positions of an idea is in its point or has a recorded reason for being left out; (5) the sentence does what the author's recorded comment asks of it and no more. Item (5) applies to a sentence that a line `Applied:` of `DECISIONS.md` names as changed; a sentence that an entry names only under `To do in version <integer>:` holds a comment not yet applied, and item (5) does not apply to it. Item (5) does not apply to a sentence when every entry whose line `Applied:` names it is superseded for that sentence by a later line `Supersedes:`; such a sentence is treated as one that no line `Applied:` names. A withdrawn request does not by itself ask the sentence to undo the change: asking for that is a new comment, recorded with its own line `Applied:` or `To do in version <integer>:`. The checker SHALL judge item (5) against the author's words of the entries whose lines `Applied:` name the sentence, all of them together, and SHALL leave out every entry that a later entry supersedes for that sentence, that is, an earlier entry that the line `Supersedes:` of a later entry names, by its heading, for that sentence. An entry is among the entries that cannot all be met when it gives the author's words for the sentence and belongs to a group of such entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest; an entry without the author's words is never in such a group. The checker SHALL take the remaining entries in this order: when an entry that is not among the entries that cannot all be met gives the author's words and the sentence does not do what it asks, item (5) does not hold, and the note names that request and the headings of the entries that cannot all be met, if any; otherwise, when some entries cannot all be met or any entry has no words of the author that say what was asked of the sentence, item (5) cannot be told, and the note names the headings of the entries that cannot all be met and of the entries without the author's words, so that the author decides; otherwise item (5) holds when the sentence does nothing that none of the entries asks, and does not hold when it does. The line SHALL then give one of the three results as for any sentence, so that it gives `cannot-tell 5` only when no item fails, and a finding lists every item that does not hold; when item (5) cannot be told and another item fails, the note also names what the note of item (5) names.

Both agents SHALL be shipped by the `propositions` plugin and SHALL have the tool `Read` and no other. A reader SHALL be a fresh agent for each reading and SHALL NOT be given `SOURCES.md`, `REMOVED.md`, the conversation, an earlier version or an earlier report. The main sections and each appendix SHALL be read by separate readers, the appendix reader reading the main sections first as context. A flow with no idea before its first appendix line has no main sections to read: its whole flow is its appendices. A sequential reading of the whole flow SHALL dispatch one reader for each part that holds an idea: the main sections when an idea stands before the first appendix line, and each appendix that holds an idea; a part with no idea SHALL get no reader, and the reply SHALL name it and say that it holds no idea. Each agent SHALL be dispatched in the foreground, and what it returns SHALL be saved only after it has returned; no wake-up SHALL be scheduled for it. A request to read the corrected ideas again SHALL be taken as a sequential reading over the ranges that the lines `Read again in:` of the entries for the current version name, leaving out a report that a line `Releases:` of a later entry names, without asking the author for a part. When the part the author names holds no idea, the main sections of a flow with no idea before its first appendix line, or a section or an appendix without ideas, no agent SHALL be dispatched and nothing saved, and the reply SHALL say that the part holds no idea. When the directory of the flow holds no `FLOW.md`, no agent SHALL be dispatched. `propositions:prop-proofread` SHALL save each finished report under `readers/` of the flow, named as the format gives, and SHALL write no other file of the flow; a reply that examined nothing, an empty reply and a reply that is not a finished report SHALL NOT be saved: a sequential-reading report is finished when it ends with its line `Read:`, and a sentence report when every point and every position of the range has its line. For a reply that examined nothing, the reply to the author SHALL give the reason the agent gave; for an empty reply or a reply that is not a finished report, it SHALL show the author what came back and say that the reading, or the check, is to be run again. A point or position that a sentence report does not list has not been examined.

#### Scenario: The reader is not given the sources

- **WHEN** `propositions:prop-proofread` dispatches `propositions:flow-reader`
- **THEN** the task message names `FLOW.md` and the part to examine, and names no other file

##### Example: the task message of a reader

| Part to examine | Task message | Files it names |
| --------------- | ------------ | -------------- |
| the main sections | `flow/FLOW.md; part: the main sections` | `FLOW.md` |
| Appendix B | `flow/FLOW.md; part: appendix B` | `FLOW.md` |
| ideas `K3` to `K5` | `flow/FLOW.md; part: K3-K5` | `FLOW.md` |

#### Scenario: A finding has a kind from the list

- **WHEN** a reader reports that a position uses a term defined two ideas later
- **THEN** the finding is of kind `FORWARD`, has a severity, names the position and is written as a question

##### Example: a finding line of a reader's report

| What the reader met at `K4.2` | Line of the report |
| ----------------------------- | ------------------ |
| "the second ferry", which only `K5.1` introduces | `FORWARD \| HIGH \| K4.2 \| What is the second ferry, which only K5.1 introduces?` |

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

- **WHEN** the sentence check is run on ideas `K1` to `K3`, which hold three points and eleven positions, and in each row of the Example below no item fails but the one its line names
- **THEN** the report holds fourteen lines, one for each, and each line gives `ok`, `finding` with an item number, or `cannot-tell`

##### Example: lines of a sentence report

| Sentence | Line of the report |
| -------- | ------------------ |
| a point that joins three unrelated statements | `K2 point \| finding 1 \| three statements: ...` |
| a position that says "its inequality" with no inequality named before | `K2.3 \| finding 2 \| "its inequality": none named in K2.3 or before` |
| a position with one statement and nothing unnamed | `K2.4 \| ok` |
| a point that a line `Applied:` names as changed, when the one entry that names it gives no words of the author for that change | `K3 point \| cannot-tell 5 \| Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change` |

#### Scenario: The flow is unchanged by a judging

- **WHEN** `propositions:prop-proofread` finishes a procedure on a flow
- **THEN** the SHA-256 of `FLOW.md` and of `SOURCES.md` are what they were before, and the only new files are under `readers/`

##### Example: the directory before and after a sequential reading of the main sections

| File | Before | After |
| ---- | ------ | ----- |
| `FLOW.md` | SHA-256 `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5` | SHA-256 `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5` |
| `SOURCES.md` | SHA-256 `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | SHA-256 `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` |
| `readers/` | `v3-read-appendix-A-1.md` | `v3-read-appendix-A-1.md` and `v3-read-main-1.md` |

#### Scenario: A flow of appendices only is read without a reading of the main sections

- **WHEN** the first idea of `FLOW.md` stands after its first appendix line and the author asks for a sequential reading of the whole flow
- **THEN** one reader is dispatched for each appendix that holds an idea and none for the main sections

##### Example: the readers of the whole flow

| The flow | Readers for the whole flow |
| -------- | -------------------------- |
| main sections and Appendices A and B | three: the main sections, Appendix A, Appendix B |
| main sections and no appendix | one: the main sections |
| Appendix A only, with no idea before it | one: Appendix A |
| main sections, Appendix A, and Appendix B with no idea | two: the main sections, Appendix A |

#### Scenario: A reader is waited for in the foreground

- **WHEN** `propositions:prop-proofread` dispatches a reader
- **THEN** it waits for the reader to return before it saves the report, and schedules no wake-up for it

##### Example: one reading, dispatched and saved

| Step | What happens |
| ---- | ------------ |
| 1 | `propositions:flow-reader` is dispatched in the foreground for Appendix A of version 3 |
| 2 | the skill waits for it; no wake-up is scheduled |
| 3 | the reader returns a report that ends `Read: 4 points and 17 positions, from A1 to A4.` |
| 4 | the report is saved as `v3-read-appendix-A-1.md` |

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
| a line `Applied:` names `K2.3` only in entries that a later line `Supersedes:` replaces for `K2.3` | does not apply |

#### Scenario: Two entries that agree on a sentence are both met

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` both name `K4.2`, the first asking it to name the second ferry and the second asking it to give that ferry's departure time, and no other item fails for `K4.2`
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

- **WHEN** the lines `Applied:` of the entries `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first for adding the fare and the second for dropping it, and `K4.2` joins three unrelated statements, and no item other than item 1 fails for `K4.2`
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

#### Scenario: A superseded entry is left out of item 5

- **WHEN** the lines `Applied:` of `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first for adding the fare and the second for giving the departure time without the fare, and the line `Supersedes:` of the entry `2026-12-03, version 3` names `2026-12-01, version 2` for `K4.2`, or no entry supersedes it, and no other item fails for `K4.2`
- **THEN** with that line `K4.2` is judged against `2026-12-02, version 3` alone, and without it the two entries cannot all be met

##### Example: a superseded entry is left out

| Entries whose `Applied:` names `K4.2`, and what each asked | Line `Supersedes:` of `2026-12-03, version 3` | `K4.2` | Line of the report |
| ---------------------------------------------------------- | --------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare | `(2026-12-01, version 2) for K4.2` | "The second ferry leaves at 7:10." | `K4.2 \| ok` |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare | `(2026-12-01, version 2) for K4.2` | "The fare of the second ferry is 40 crowns." | `K4.2 \| finding 5 \| the fare, which 2026-12-02, version 3 leaves out` |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare | none | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: A sentence whose every entry is withdrawn has no item 5

- **WHEN** the only entry whose line `Applied:` names `K4.2` is `2026-12-01, version 2`, which added the fare, the line `Supersedes:` of `2026-12-03, version 3`, written from the words "I withdraw my request to add the fare to K4.2.", names it for `K4.2`, and no other item fails for `K4.2`
- **THEN** item 5 does not apply to `K4.2`, and the line of `K4.2` gives `ok` whether or not `K4.2` gives the fare

##### Example: a sentence whose every entry is withdrawn

| Entries whose `Applied:` names `K4.2`, and what each asked | Line `Supersedes:` of `2026-12-03, version 3` | `K4.2` | Line of the report |
| ---------------------------------------------------------- | --------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare | `(2026-12-01, version 2) for K4.2` | "The fare of the second ferry is 40 crowns." | `K4.2 \| ok` |
| `2026-12-01, version 2`: add the fare | `(2026-12-01, version 2) for K4.2` | "The second ferry leaves at 7:10." | `K4.2 \| ok` |

#### Scenario: A conflict with a further entry that is not met gives finding 5

- **WHEN** the lines `Applied:` of `2026-12-01, version 2`, `2026-12-02, version 3` and `2026-12-02, version 3 (2)` name `K4.2`, the first two adding and dropping the fare and the third asking for the departure time of the second ferry, `K4.2` gives no departure time, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 5`, and its note names the departure time asked for and both conflicting entries by their headings

##### Example: a conflict with a further entry that is not met

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare; `2026-12-02, version 3 (2)`: give the second ferry's departure time | "The fare of the second ferry is 40 crowns." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 (2) asks for; conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

#### Scenario: An entry without the author's words while the others conflict

- **WHEN** the lines `Applied:` of `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2` for adding and dropping the fare, the line `Applied:` of `2026-12-02, version 3 (2)` names `K4.2` and that entry holds no words of the author that say what was asked of it, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `cannot-tell 5`, and its note names the two conflicting entries and the entry without the author's words

##### Example: an entry without the author's words while the others conflict

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare; `2026-12-02, version 3 (2)`: no words of the author | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare); 2026-12-02, version 3 (2) gives no words of the author for its change` |

#### Scenario: More than one entry without the author's words

- **WHEN** the lines `Applied:` of `2026-12-01, version 2`, `2026-12-02, version 3` and `2026-12-02, version 3 (2)` name `K4.2`, the first two hold no words of the author that say what was asked of `K4.2`, the third asks for the departure time of the second ferry, and no other item fails for `K4.2`
- **THEN** the line of `K4.2` gives `finding 5` when `K4.2` gives no departure time, and `cannot-tell 5` naming both entries without words when it gives one

##### Example: more than one entry without the author's words

| Entries whose `Applied:` names `K4.2`, and what each asked | `K4.2` | Line of the report |
| ---------------------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: no words of the author; `2026-12-02, version 3 (2)`: give the second ferry's departure time | "A second ferry also runs." | `K4.2 \| finding 5 \| no departure time, which 2026-12-02, version 3 (2) asks for` |
| `2026-12-01, version 2`: no words of the author; `2026-12-02, version 3`: no words of the author; `2026-12-02, version 3 (2)`: give the second ferry's departure time | "The second ferry leaves at 7:10." | `K4.2 \| cannot-tell 5 \| 2026-12-01, version 2 and 2026-12-02, version 3 give no words of the author for their changes` |

#### Scenario: A part that holds no idea is not dispatched

- **WHEN** the author asks for a sequential reading of the main sections of a flow whose first idea stands after its first appendix line
- **THEN** no reader is dispatched, nothing is saved, and the reply says that the main sections hold no idea

##### Example: parts that hold no idea

| The author asks to read | The flow | Dispatched |
| ----------------------- | -------- | ---------- |
| the main sections | its first idea stands after `# Appendix A. Proofs` | nothing: the part holds no idea |
| Section 3 | `# Section 3. Data` is followed by `# Section 4. Results`, with no idea between them | nothing: the part holds no idea |
| Appendix B | `# Appendix B. Tables` is the last line of the flow | nothing: the part holds no idea |
| Section 2 | Section 2 holds `K2` to `K4` | one reader, over `K2` to `K4` |

#### Scenario: An unfinished report is not saved

- **WHEN** the sentence check of `K1` to `K3`, which hold three points and eleven positions, returns thirteen lines and none for `K3.4`
- **THEN** nothing is saved, the author is shown what came back, and the reply says that the check is to be run again

##### Example: replies that are and are not finished reports

| Procedure | What came back | Saved |
| --------- | -------------- | ----- |
| sequential reading of the main sections | findings, then `Read: 3 points and 11 positions, from K1 to K3.` | yes |
| sequential reading of the main sections | findings, and no line `Read:` at the end | no |
| sentence check of `K1` to `K3` | fourteen lines, one for each point and position | yes |
| sentence check of `K1` to `K3` | thirteen lines, none for `K3.4` | no |

### Requirement: Only the author's statement in the current message approves a flow

`flow:flow-approve` SHALL append an approval entry only when the author, in the message being answered, states approval of the flow that was shown. These five SHALL NOT count as approval, and only these five are excluded by rule: a statement in an earlier message; a reply such as "continue" or "fine" that does not name the flow; the skill's own inference; the absence of findings; an answer chosen from a list of options. `flow:flow-approve` SHALL NOT record an approval of a version that is incomplete under the four conditions of a version, and SHALL show the author the findings of severity `HIGH` that no later version or decision has answered before asking, answered as `plugins/flow/docs/FLOW.md` defines it; such findings do not prevent the approval. A statement of approval in the message that asks for `flow:flow-approve`, before the flow is shown, is a statement in an earlier message by the time the author is asked: no entry is appended for it, and the reply says why the author is asked again. An approval SHALL be of the whole flow. When the directory holds no `FLOW.md`, or holds `FLOW.md` and no `SOURCES.md` whose first line gives the version, `flow:flow-approve` SHALL stop, ask for no approval, record none, and say which is lacking. When the version is found incomplete before the flow is shown, its reply SHALL say which conditions do not hold and that no approval was asked for, and SHALL give no SHA-256 value and no list of findings. Before it records, it SHALL read `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` and the reports in `readers/` again; it SHALL compute the two SHA-256 values and the list of unanswered findings of severity `HIGH` again, the list from what it read again, and SHALL decide the four conditions again from it; when a condition no longer holds, it SHALL write no entry, ask nothing again, and say that approval was asked for and which condition no longer holds, whether or not a value or the list differs; when the four conditions still hold and either value or the list differs from what was shown, it SHALL write no entry, show the flow again and ask again.

A flow stands as approved while the SHA-256 of `FLOW.md` and of `SOURCES.md` equal those of the last entry of `APPROVALS.md`.

#### Scenario: An earlier yes is not an approval

- **WHEN** the author stated approval of version 3 in an earlier conversation, and `flow:flow-approve` shows version 4 and the author replies "continue"
- **THEN** no entry is appended for version 4, and the reply says that "continue" does not name the flow

##### Example: replies and whether they approve

In the first five rows the message is the author's reply after version 4 was shown.

| The author's message | An entry is appended |
| -------------------- | -------------------- |
| "I approve this flow." | yes |
| "Version 4 is approved; go on to the sentences." | yes |
| "continue" | no |
| "fine" | no |
| the second option of a list the skill offered | no |
| "I approve this flow.", in the message that asked for this skill, before version 4 was shown | no |

#### Scenario: A changed flow no longer stands as approved

- **WHEN** one word of `FLOW.md` is changed after an approval
- **THEN** `flow:flow-status` reports that the flow does not stand as approved

##### Example: the last approval and the files now

| SHA-256 in the last entry of `APPROVALS.md` | SHA-256 now | Stands as approved |
| ------------------------------------------- | ----------- | ------------------ |
| `FLOW.md` `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | `FLOW.md` `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | yes |
| `FLOW.md` `9995fb9c0ea57b55cd255f6e8e054bd32c9eb18c23ddf3301d29b7cc6c2335b5`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | `FLOW.md` `8b41dd1f18bb570caf9f68657712490391237d4b5fd8b2565a2e992023eed47c`, `SOURCES.md` `4cee9503f5ee2027abc5ae2882f873b9e964db6762ed59b9e7b24cd829de94ab` | no |

#### Scenario: An incomplete version is not shown for approval

- **WHEN** `flow:flow-approve` is asked to record an approval of version 3 and `readers/` holds no report of a sequential reading of version 3
- **THEN** it records no approval, says that the second condition does not hold and that no approval was asked for, and its reply gives no SHA-256 value and no list of findings

##### Example: replies of flow:flow-approve that ask for nothing

| The directory | First line of the reply |
| ------------- | ----------------------- |
| version 3, with no sequential reading | `flow/: version 3 is not complete; no approval was asked for and none was recorded.` |
| `FLOW.md` and no `SOURCES.md` | `flow/: no approval was asked for and none was recorded. It holds FLOW.md and no SOURCES.md.` |
| `SOURCES.md` and `readers/`, and no `FLOW.md` | `flow/: no approval was asked for and none was recorded. There is no FLOW.md; it holds SOURCES.md and readers/.` |

#### Scenario: Findings that changed after the showing are shown again

- **WHEN** `flow:flow-approve` showed version 4 with no unanswered finding of severity `HIGH`, a reading saved a report with one before the author replied, and the author replies "I approve this flow."
- **THEN** no entry is appended; the flow is shown again with that finding, and the author is asked again

##### Example: what is computed again before recording

| Shown before the question | Computed again before recording | Entry appended |
| ------------------------- | ------------------------------- | -------------- |
| the two values, and no unanswered `HIGH` finding | the same two values, and no unanswered `HIGH` finding | yes |
| the two values, and no unanswered `HIGH` finding | the same two values, and one unanswered `HIGH` finding at `K4.2` | no: shown again |
| the two values | another value of `FLOW.md` | no: shown again |
| the two values, and one unanswered `HIGH` finding at `K4.2` | the same two values, and no unanswered `HIGH` finding, because a new entry of `DECISIONS.md` records the author's word on it | no: shown again |
| the two values, and the four conditions hold | another value of `FLOW.md`, and the third condition no longer holds | no: says which condition, not shown again |
| the two values, and the four conditions hold | the same two values, and the second condition no longer holds | no: says which condition, not shown again |
