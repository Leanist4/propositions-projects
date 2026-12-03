## MODIFIED Requirements

### Requirement: Judging a flow belongs to prop-proofread and is done by agents that can only read

The request to have a flow judged SHALL be answered by `propositions:prop-proofread`, which judges and SHALL NOT change `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md`. It SHALL offer two procedures for a flow and run the one, or both, that the author asks for:

- the sequential reading: the agent `propositions:flow-reader` is given the path of `FLOW.md` and the part to examine and nothing else, reads the positions in order without looking ahead, and reports findings, each of one of the eight kinds `FORWARD`, `GAP`, `ORDER`, `RETURN`, `REPEAT`, `CONTRA`, `OVERCLAIM`, `WORDING`, with one of the severities `HIGH`, `MEDIUM`, `LOW`, the position, and the question a reader would ask there; at the end it lists the questions still open;
- the sentence check: the agent `propositions:flow-sentence-checker` is given the paths of `FLOW.md` and `DECISIONS.md` and the range of ideas to examine, and gives every point and every position of the range one line with one of `ok`, `finding` with the number of the item, or `cannot-tell`, against these five items and no other: (1) the sentence holds one main proposition; (2) what the sentence refers to can be identified from this sentence and the ones before it; (3) a sentence that states a gap or a criticism says what the problem is and whether the conclusion still holds; (4) every thread in the positions of an idea is in its point or has a recorded reason for being left out; (5) the sentence does what the author's recorded comment asks of it and no more. Item (5) applies to a sentence that a line `Applied:` of `DECISIONS.md` names as changed; a sentence that an entry names only under `To do in version <integer>:` holds a comment not yet applied, and item (5) does not apply to it. The checker SHALL judge item (5) against the author's words of the entries whose lines `Applied:` name the sentence, all of them together, and SHALL leave out every entry that a later entry supersedes for that sentence, that is, an earlier entry that the line `Supersedes:` of a later entry names, by its heading, for that sentence. An entry is among the entries that cannot all be met when it belongs to a group of the entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest. The checker SHALL take the remaining entries in this order: when an entry that is not among the entries that cannot all be met gives the author's words and the sentence does not do what it asks, item (5) does not hold, and the note names that request and the headings of the entries that cannot all be met, if any; otherwise, when some entries cannot all be met or any entry has no words of the author that say what was asked of the sentence, item (5) cannot be told, and the note names the headings of the entries that cannot all be met and of the entries without the author's words, so that the author decides; otherwise item (5) holds when the sentence does nothing that none of the entries asks, and does not hold when it does. The line SHALL then give one of the three results as for any sentence, so that it gives `cannot-tell 5` only when no item fails, and a finding lists every item that does not hold; when another item fails, the note also names what the note of item (5) names.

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

- **WHEN** the sentence check is run on ideas `K1` to `K3`, which hold three points and eleven positions, and in each row of the Example below no item fails but the one its line names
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

- **WHEN** the lines `Applied:` of `2026-12-01, version 2` and `2026-12-02, version 3` name `K4.2`, the first for adding the fare and the second for dropping it, and the line `Supersedes:` of the entry `2026-12-03, version 3` names `2026-12-01, version 2` for `K4.2`, or no entry supersedes it, and no other item fails for `K4.2`
- **THEN** with that line `K4.2` is judged against `2026-12-02, version 3` alone, and without it the two entries cannot all be met

##### Example: a superseded entry is left out

| Entries whose `Applied:` names `K4.2`, and what each asked | Line `Supersedes:` of `2026-12-03, version 3` | `K4.2` | Line of the report |
| ---------------------------------------------------------- | --------------------------------------------- | ------ | ------------------ |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | `(2026-12-01, version 2) for K4.2` | "The second ferry leaves at 7:10." | `K4.2 \| ok` |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | `(2026-12-01, version 2) for K4.2` | "The fare of the second ferry is 40 crowns." | `K4.2 \| finding 5 \| the fare, which 2026-12-02, version 3 drops` |
| `2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: drop the fare | none | "The fare of the second ferry is 40 crowns." | `K4.2 \| cannot-tell 5 \| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)` |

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

### Requirement: A flow is revised one version at a time

`flow:flow-revise` SHALL start a new version only when the previous version is complete, and otherwise SHALL list what is missing and stop. A version is complete when all four of these hold, and only these four are asked: every change the version called for is in the files; the whole flow has had a sequential reading by a reader who had read no earlier version; the corrections made after that reading have been read by another reader; every item that `DECISIONS.md` lists as to do for the version is done or carries the author's word to leave it. Within a version, only corrections of errors of fact, of mathematics and of citation, and the four items above, SHALL be applied; adding a unit that a number lacks and removing a clause that no source supports, as a reason no source gives, are corrections of this kind, and when they are made after the version's sequential reading they SHALL, like every other change made to `FLOW.md` after it, be recorded with their lines `Read again in:`. The author's comments on a version SHALL go to the next version unless the author says to apply one at once.

In a revision, `flow:flow-revise` SHALL record the author's comments verbatim in `DECISIONS.md` before changing the flow, SHALL leave every position line that no comment touches unchanged byte for byte, SHALL add a version tag naming the comment to the source line of each position it changes, SHALL record each change of a point as an item of its own under `Applied:` that gives `<idea id> point`, says what was changed and, for a change that an earlier entry recorded as to do, names the heading of that entry, SHALL keep the identifier rules of the format, SHALL move dropped positions to `REMOVED.md`, and SHALL raise the version line by one. It SHALL NOT change the body of a theorem-like environment without the author's word for that environment. When the author's words settle a conflict that a sentence check reported, or withdraw a request that an earlier entry recorded, `flow:flow-revise` SHALL record it in the new entry by a line `Supersedes:` that names the earlier entry by its heading and the position or point, written only from the author's words, and SHALL NOT change or remove the earlier entry. When the directory of the flow holds no `FLOW.md`, or holds no `SOURCES.md` whose first line gives the version, `flow:flow-revise` SHALL change no file and SHALL say what is missing.

#### Scenario: A new version is refused while the previous one is incomplete

- **WHEN** `flow:flow-revise` is asked for version 4 and version 3 has had no reading of its corrections
- **THEN** it starts no version, names the missing reading and points to `propositions:prop-proofread`

#### Scenario: Untouched positions are unchanged

- **WHEN** a revision applies one comment about idea `K3`
- **THEN** every position line of `FLOW.md` outside the positions that comment touches is byte for byte the line of the previous version

##### Example: what a version accepts

| Change asked during version 3 | Applied in |
| ----------------------------- | ---------- |
| a date a reader found wrong against the cited page | version 3 |
| a sign error in a derivation | version 3 |
| the author's wish to move an example later | version 4 |
| the author's wish to move an example later, with the words "apply it now" | version 3 |
| a unit missing after a number, as `2` written for `2 hours` | version 3 |
| a clause that no source supports, as "because the harbour was closed" in a position whose sources do not give it | version 3 |

#### Scenario: A directory without the flow file or the version is not revised

- **WHEN** `flow:flow-revise` is asked to revise a flow whose directory holds no `FLOW.md`, or holds `FLOW.md` and no `SOURCES.md`
- **THEN** it changes no file and says which file is missing

##### Example: what revising finds in the directory

| The directory holds | `flow:flow-revise` |
| ------------------- | ------------------ |
| `FLOW.md`, `SOURCES.md` with its version line, `REMOVED.md`, `DECISIONS.md` | revises |
| `SOURCES.md`, `DECISIONS.md` and no `FLOW.md` | changes no file; says `FLOW.md` is missing |
| `FLOW.md` and no `SOURCES.md` | changes no file; says the version cannot be read |

#### Scenario: A change of a point is an item of its own

- **WHEN** version 3 rewords the point of `K3` twice, once as the comment of its own entry asks and once for an item that the entry `2026-12-01, version 2` recorded as to do
- **THEN** the line `Applied:` of the entry headed version 3 holds two items for `K3 point`, each saying what was changed, and the second names `2026-12-01, version 2`

##### Example: items for a point under Applied:

| What version 3 did to the point of `K3` | Item under `Applied:` |
| --------------------------------------- | --------------------- |
| reworded it to name the second ferry, as the comment of the entry asks | `K3 point reworded to name the second ferry` |
| reworded it to drop the fare, an item the entry `2026-12-01, version 2` recorded as to do | `K3 point reworded to drop the fare (2026-12-01, version 2)` |

#### Scenario: An author's decision on a conflict is recorded by a line Supersedes

- **WHEN** a sentence check reported that `2026-12-01, version 2` and `2026-12-02, version 3` cannot all be met for `K4.2`, and the author answers
- **THEN** the new entry carries a line `Supersedes:` only when the author's words say which request stands or withdraw one, and neither earlier entry is changed

##### Example: a line Supersedes and the words it comes from

| The author's words | Line `Supersedes:` in the new entry |
| ------------------ | ----------------------------------- |
| "Keep the fare out of K4.2; the later request stands." | `- Supersedes: (2026-12-01, version 2) for K4.2` |
| "I withdraw my request to add the fare to K4.2." | `- Supersedes: (2026-12-01, version 2) for K4.2` |
| "Look at K4.2 again." | none |
