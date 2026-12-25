## MODIFIED Requirements

### Requirement: Drafting keeps every claim of the base text

When `flow:flow-draft` lays out a flow from an existing manuscript, it SHALL keep every claim of the base text in some position, SHALL keep the body of each theorem-like environment unchanged as one position, SHALL write `new` in the sources of every position that says something the base text does not, and SHALL list those new positions and any problem it found in the base text for the author. It SHALL NOT state a result, a number or a citation that neither the base text nor the author supplied. It SHALL write the files only after showing the author what it will write and receiving the author's agreement, and SHALL NOT overwrite a flow that exists: a change to an existing flow is a revision. While it waits for the date for the heading of the entry of `DECISIONS.md` after the author's agreement, it SHALL write nothing yet, and its reply SHALL say that the agreement stands and that the date is still to come, distinct from the report of a stop that wrote nothing. It SHALL list a claim with no support given by the id of its position. Its report SHALL name `flow:flow-revise` as the next step when a position is marked `author to decide` or the entry lists a claim with no support given, and `propositions:prop-proofread` otherwise. A flow in an earlier format is a base text: `flow:flow-draft` SHALL lay out a new flow from it, in a directory of its own, as the section "A flow in an earlier format" of `plugins/flow/docs/FLOW.md` says.

#### Scenario: A new sentence is marked and listed

- **WHEN** `flow:flow-draft` adds a transition that the base text does not have
- **THEN** the source line of that position holds `new`, and the position is in the list shown to the author

##### Example: a transition the base text does not have

| Line of `FLOW.md` | Line of `SOURCES.md` | Shown to the author |
| ----------------- | -------------------- | ------------------- |
| `- K3.8 \| transition \| The next section asks what replaced it.` | `- K3.8 \| new` | `New positions: K3.8` |

##### Example: the next step after a draft

| What the draft holds | Next |
| -------------------- | ---- |
| a source line with `author to decide` | `flow:flow-revise`, within version 1, before the flow is read |
| a claim with no support given, listed for the author | `flow:flow-revise`, within version 1, before the flow is read |
| neither | `propositions:prop-proofread` |

#### Scenario: A lemma is one position

- **WHEN** the base text holds a lemma environment with a label and a name
- **THEN** the flow holds one position whose content begins `[lemma <label>: <name>]` and whose body is the body of the environment, unchanged, each further line of the body on a continuation line as it stands

##### Example: the beginning of the position of an environment

| The lemma of the base text has | The content of its position begins |
| ------------------------------ | ---------------------------------- |
| a label and a name | `[lemma <label>: <name>]` |
| a label and no name | `[lemma <label>]` |
| a name and no label | `[lemma: <name>]` |
| neither | `[lemma]` |

##### Example: a lemma of the base text and its position

| Line of the base text | Line of `FLOW.md` |
| --------------------- | ----------------- |
| `\begin{lemma}[Monotone fare]\label{lem:fare}` | none: it gives the label and the name |
| `The fare rises with the distance.` | `- K5.2 \| claim \| [lemma lem:fare: Monotone fare] The fare rises with the distance.` |
| `For every crossing it is at least 3 euros.` | `  For every crossing it is at least 3 euros.`, a continuation line |
| `\end{lemma}` | none |

#### Scenario: An existing flow is not overwritten

- **WHEN** `flow:flow-draft` is asked to lay out a flow in a directory that already holds `FLOW.md`
- **THEN** it writes nothing and names `flow:flow-revise`, or, when `SOURCES.md` is missing, itself, for a new flow in another directory with this one as its base text

##### Example: a directory that already holds a flow

| The directory holds | Files written | Skill named |
| ------------------- | ------------- | ----------- |
| `FLOW.md`, `SOURCES.md`, `REMOVED.md` and `DECISIONS.md` | none | `flow:flow-revise` |
| `FLOW.md` only | none | `flow:flow-draft`, with another directory |

#### Scenario: A file of a flow that appears before writing stops the draft

- **WHEN** `flow:flow-draft` has shown the author its draft and received the agreement, and a file of a flow has appeared in the directory since it first looked
- **THEN** it writes none of the four files, says which files of a flow the directory now holds, names a skill from all of them as it does for a directory that already holds a file of a flow, and gives no report of written files

##### Example: what appeared before writing

| Files of a flow that appeared before writing | Files written | Skill named |
| -------------------------------------------- | ------------- | ----------- |
| `FLOW.md` | none | `flow:flow-revise` |
| `SOURCES.md` | none | none |
| `FLOW.md` and `SOURCES.md` | none | `flow:flow-revise` |
| none | the four files | `propositions:prop-proofread` |

#### Scenario: A draft that waits for its date writes nothing yet

- **WHEN** the author agrees to write the files and the conversation gives no date for the heading of the entry of `DECISIONS.md`
- **THEN** `flow:flow-draft` writes none of the four files, says that the agreement stands and that the date is still to come, and does not give the report of a stop that wrote nothing

##### Example: replies of flow:flow-draft that write nothing

| What happened | First line of the reply |
| ------------- | ----------------------- |
| the author agreed, and the date is still to come | `flow/: nothing is written yet. The agreement to write the four files stands; the date for the heading of the entry of DECISIONS.md is still to come. Give the date, and the files are written as shown.` |
| `FLOW.md` appeared in the directory before writing | `flow/: nothing was written. It holds FLOW.md.` |

### Requirement: A flow is revised one version at a time

`flow:flow-revise` SHALL start a new version only when the previous version is complete, and otherwise SHALL list what is missing and stop. A version is complete when all four of these hold, and only these four are asked: every change the version called for is in the files; the whole flow has had a sequential reading by a reader who had read no earlier version; the corrections made after that reading have been read by another reader; every item that `DECISIONS.md` lists as to do for the version is done or carries the author's word to leave it. Within a version, only these SHALL be applied: the corrections, which are the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version; an item the version still owes; and a comment the author says to apply at once. A correction made after the version's sequential reading SHALL, like every other change made to `FLOW.md` after it, be recorded with its lines `Read again in:`. The author's comments on a version SHALL go to the next version unless the author says to apply one at once, or the comment settles a conflict or withdraws a request, which SHALL be recorded in an entry of the current version whether or not the same words also ask for a change, or it settles content of version 1 that was not yet settled and changes no position, which SHALL be recorded at once in an entry of version 1 that names each position under `Read as:` and carries `Applied: none`. The field line of `SOURCES.md` and the marks of support by analogy SHALL be written within the current version on the author's word: they change no line of `FLOW.md` and call for no line `Read again in:`.

In a revision, `flow:flow-revise` SHALL record the author's comments verbatim in `DECISIONS.md` before changing the flow, SHALL leave every position line that no comment touches unchanged byte for byte, SHALL add a version tag naming the comment to the source line of each position it changes, SHALL record each change of a point as an item of its own under `Applied:` that gives `<idea id> point`, says what was changed and, for a change that an earlier entry recorded as to do, names the heading of that entry, SHALL keep the identifier rules of the format, SHALL move dropped positions to `REMOVED.md`, and SHALL raise the version line by one. It SHALL NOT change the body of a theorem-like environment without the author's word for that environment. When the author's words settle a conflict that a sentence check reported, or withdraw a request that an earlier entry recorded, `flow:flow-revise` SHALL record it in the entry that records those words, which for words that ask for no change is a new entry of the current version, by a line `Supersedes:` that names the earlier entry by its heading and the position or point, written only from the author's words, and SHALL NOT change or remove the earlier entry. When the same words also ask for a change, the request SHALL take the branch it would take alone. Whether it is an item the version still owes SHALL be read from the entries and the tags and not from the content of the flow, so that a request that undoes an item applied in the current version is a new comment. When no entry of the run records those words, an entry of the current version SHALL be written for the settlement or the withdrawal alone, once it is known that no entry of the run records them: after the request has its branch and, when a new version was asked for, after that version was refused. That entry SHALL quote the author's whole sentence and SHALL say under `Read as:` which part it records and that the request is not recorded; a request is not recorded when no entry lists it as an item to do. A line `Supersedes:` replaces, and withdraws, every item of the earlier entry for that position or point; when the author withdraws one of two items to do that one entry records for one position or point, the entry that carries the line SHALL record the kept item anew under `To do in version <integer>:` with the same integer. A queued item that such a line withdraws SHALL NOT be applied; `flow:flow-revise` SHALL name it under `Not applied, and why:` with the heading of the entry that quotes the withdrawal, and it counts as left by the author's word. When the directory of the flow holds no `FLOW.md`, or holds no `SOURCES.md` whose first line gives the version, `flow:flow-revise` SHALL change no file and SHALL say what is missing. When a change ends the range of a reading that is still owed, one that a line `Read again in:` of an earlier entry for the version gives, that no line `Releases:` of a later entry names, and whose report is not in `readers/`, `flow:flow-revise` SHALL add to the entry a line `Releases:` that names that report. The range of a line `Read again in:` SHALL be fixed when its entry is completed, at the end of the run that began it, except for an entry written in one step; a later correction is a new entry with its own lines. An entry that `flow:flow-draft` writes, or that `flow:flow-revise` writes in one step to record comments, is completed when it is written; so is one it writes in one step for a settlement, a withdrawal or the author's word on content of version 1, and an entry written in one step carries no line `Read again in:`. When the author's words decide what a source line marks `author to decide`, `flow:flow-revise` SHALL take those words out of the source line in the same change, with no tag of its own for it. `flow:flow-revise` SHALL NOT change or remove a completed entry. When it has refused a new version and the author says to record the comments, it SHALL record them under `To do in version <next>`, change no other file, and reply with the entry that holds them, that no version was started, and which conditions the previous version lacks. When it refuses a new version, its reply SHALL say that no version was started and that no file of the flow was changed; when the run has recorded at once, in an entry of the current version, words that settle a conflict or withdraw a request, the reply SHALL instead name that entry and say that no other file of the flow was changed. Words that settle content of version 1 count there as a settlement, and the reply SHALL then say of which positions `author to decide` was taken out of the source line. While version 1 has had no reading and holds content that is not yet settled, the reply SHALL name that content first, with `flow:flow-revise`.

#### Scenario: A new version is refused while the previous one is incomplete

- **WHEN** `flow:flow-revise` is asked for version 4 and version 3 has had no reading of its corrections
- **THEN** it starts no version, names the missing reading and points to `propositions:prop-proofread`

##### Example: a refused version 4

| Records of version 3 | Line of the reply of `flow:flow-revise` |
| -------------------- | --------------------------------------- |
| an entry headed version 3 carries `- Read again in: v3-read-K3-K3-1.md`, and `readers/` does not hold it | `Missing: the reading v3-read-K3-K3-1.md (propositions:prop-proofread)` |
| an entry headed version 3 carries `- Read again in: v3-read-K3-K3-1.md`, a later entry carries `- Releases: v3-read-K3-K3-1.md` and `- Read again in: v3-read-K2-K4-1.md`, and `readers/` holds neither | `Missing: the reading v3-read-K2-K4-1.md (propositions:prop-proofread)` |

#### Scenario: Untouched positions are unchanged

- **WHEN** a revision applies one comment about idea `K3`
- **THEN** every position line of `FLOW.md` outside the positions that comment touches is byte for byte the line of the previous version

##### Example: lines before and after a comment on K3.4

| Line of version 2 | Line of version 3 |
| ----------------- | ----------------- |
| `- K3.4 \| claim \| The second ferry was withdrawn in March.` | `- K3.4 \| claim \| The second ferry was withdrawn on 4 March.`, which the comment touches |
| `- K3.5 \| support \| The timetable of April lists one ferry.` | the same, byte for byte |
| `- K4.1 \| question \| What replaced the second ferry?` | the same, byte for byte |

##### Example: what a version accepts

| Change asked during version 3 | Applied in |
| ----------------------------- | ---------- |
| a date a reader found wrong against the cited page | version 3 |
| a sign error in a derivation | version 3 |
| the author's wish to move an example later | version 4 |
| the author's wish to move an example later, with the words "apply it now" | version 3 |
| a unit missing after a number, as `2` written for `2 hours` | version 3 |
| a clause that no source supports, as "because the harbour was closed" in a position whose sources do not give it | version 3 |
| a move of `K2.3` after `K2.1` that answers an `ORDER` finding of `v3-read-main-1.md` | version 3 |
| the author's words "Keep the fare out of K4.2; the later request stands." after a sentence check reported a conflict on `K4.2`, and `K4.2` already gives no fare | recorded in version 3; nothing applied |
| the author's words "Keep the fare out of K4.2; the later request stands." after a sentence check reported a conflict on `K4.2`, `K4.2` gives the fare, and the author does not agree to record the request to drop it | the settlement recorded in version 3, nothing applied; the request to drop the fare goes to version 4 and is not recorded |
| the author's words "Put the fare back into K4.2; I withdraw my request to drop it." after version 3 dropped the fare at that request | the withdrawal recorded in version 3; the request to put the fare back is a new comment, not an item version 3 owes, and goes to version 4 |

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
- **THEN** the new entry, headed with the current version, carries a line `Supersedes:` only when the author's words say which request stands or withdraw one, and neither earlier entry is changed

##### Example: a line Supersedes and the words it comes from

| The author's words | Line `Supersedes:` in the new entry |
| ------------------ | ----------------------------------- |
| "Keep the fare out of K4.2; the later request stands." | `- Supersedes: (2026-12-01, version 2) for K4.2` |
| "I withdraw my request to add the fare to K4.2." | `- Supersedes: (2026-12-01, version 2) for K4.2` |
| "Look at K4.2 again." | none |

#### Scenario: A withdrawn item to do is not applied

- **WHEN** the entry `2026-12-01, version 2` records "add the fare to K4.2" under `To do in version 3`, a later entry carries `- Supersedes: (2026-12-01, version 2) for K4.2` from the words "I withdraw my request to add the fare to K4.2.", and version 3 is started
- **THEN** `K4.2` is not changed, and the line `Not applied, and why:` of the entry of version 3 names the item with the heading of the entry that quotes the withdrawal

##### Example: an item to do that the author withdrew

| Records before version 3 | `K4.2` in version 3 | `Not applied, and why:` of the entry of version 3 |
| ------------------------ | ------------------- | ------------------------------------------------- |
| `2026-12-01, version 2` records `To do in version 3: add the fare to K4.2`; `2026-12-02 09:10 +08:00, version 2` carries `- Supersedes: (2026-12-01, version 2) for K4.2` | unchanged | `add the fare to K4.2 (2026-12-01, version 2): withdrawn in 2026-12-02 09:10 +08:00, version 2` |
| `2026-12-01, version 2` records `To do in version 3: add the fare to K4.2`, and no line `Supersedes:` names it | gives the fare | none |

#### Scenario: Comments recorded after a refused version

- **WHEN** `flow:flow-revise` refused version 4 because version 3 has had no reading of its corrections, and the author says to record the comments
- **THEN** it records them in `DECISIONS.md` under `To do in version 4`, changes no other file, and replies that no version was started, naming the entry and what version 3 still lacks

##### Example: the reply after recording the comments

| Line | Text |
| ---- | ---- |
| first | `flow/: version 3; no version was started. The comments were recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3, under To do in version 4; no other file of the flow was changed.` |
| second | `Version 3 still lacks: the reading v3-read-K3-K3-1.md (propositions:prop-proofread)` |

#### Scenario: A refused version after a settlement recorded at once

- **WHEN** `flow:flow-revise` refused version 4 because version 3 has had no reading of its corrections, and the run has recorded at once, in the entry `2026-12-03 10:05 +08:00, version 3`, the author's words that settle the conflict a sentence check reported on `K4.2`
- **THEN** no other file of the flow is changed, and the first line of the reply says that no version was started, names that entry, and says that no other file of the flow was changed

##### Example: the reply of a refused version after a settlement recorded at once

| Line | Text |
| ---- | ---- |
| first | `flow/: version 3; no version was started. The settlement was recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3; no other file of the flow was changed.` |

##### Example: the first line of a reply of flow:flow-revise

| What the run did | First line of the reply |
| ---------------- | ----------------------- |
| started version 4 | `flow/: version 4, a new version.` |
| applied a correction within version 3 | `flow/: version 3, changes within the version.` |
| refused version 4 and recorded nothing | `flow/: version 3; no version was started and no file of the flow was changed.` |
| refused version 4 and recorded a withdrawal at once | `flow/: version 3; no version was started. The withdrawal was recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3; no other file of the flow was changed.` |
| recorded the comments, after the refusal, at the author's word | `flow/: version 3; no version was started. The comments were recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3, under To do in version 4; no other file of the flow was changed.` |

#### Scenario: One of two items to do is withdrawn

- **WHEN** the entry `2026-12-01, version 2` records "add the fare" and "name the harbour" under `To do in version 3` for `K4.2`, and the author says "Do not add the fare; do name the harbour."
- **THEN** the new entry carries `- Supersedes: (2026-12-01, version 2) for K4.2`, which withdraws both items, and records "name the harbour" anew under `To do in version 3`

##### Example: the item the author keeps

| Item of `2026-12-01, version 2` for `K4.2` | After the new entry |
| ------------------------------------------ | ------------------- |
| add the fare | withdrawn; left by the author's word |
| name the harbour | to do in version 3, by the new entry |

#### Scenario: Content of version 1 is settled without a change

- **WHEN** the first entry of version 1 lists `K5.1` as a claim with no support given, and the author says "K5.1 is a result of our own; keep it as it is."
- **THEN** `flow:flow-revise` records the words in an entry of version 1 that names `K5.1` under `Read as:` and carries `Applied: none`, and changes no line of `FLOW.md`

##### Example: what settles content of version 1

| Before version 1 is read | The author's words | `FLOW.md` | `SOURCES.md` | The entry of version 1 |
| ------------------------ | ------------------ | --------- | ------------ | ---------------------- |
| `K5.1` listed as a claim with no support given | "K5.1 is a result of our own; keep it as it is." | unchanged | unchanged | `Applied: none` |
| the source line of `K5.4` holds `author to decide` | "The crossing takes 40 minutes; put it into K5.4 now." | `K5.4` gives the 40 minutes | the tag of the change; `author to decide` is taken out | `Applied: K5.4 reworded` |
| the source line of `K5.4` holds `author to decide` | "Leave K5.4 without the number." | unchanged | `author to decide` is taken out | `Applied: none` |

### Requirement: Only the author's statement in the current message approves a flow

`flow:flow-approve` SHALL append an approval entry only when the author, in the message being answered, states approval of the flow that was shown. These five SHALL NOT count as approval, and only these five are excluded by rule: a statement in an earlier message; a reply such as "continue" or "fine" that does not name the flow; the skill's own inference; the absence of findings; an answer chosen from a list of options. `flow:flow-approve` SHALL NOT record an approval of a version that is incomplete under the four conditions of a version, and SHALL show the author the findings of severity `HIGH` that no later version or decision has answered before asking, answered as `plugins/flow/docs/FLOW.md` defines it; such findings do not prevent the approval. A statement of approval in the message that asks for `flow:flow-approve`, before the flow is shown, is a statement in an earlier message by the time the author is asked: no entry is appended for it, and the reply says why the author is asked again. An approval SHALL be of the whole flow. When the directory holds no `FLOW.md`, or holds `FLOW.md` and no `SOURCES.md` whose first line gives the version, `flow:flow-approve` SHALL stop, ask for no approval, record none, and say which is lacking. When the version is found incomplete before the flow is shown, its reply SHALL say which conditions do not hold and that no approval was asked for, and SHALL give no SHA-256 value and no list of findings. When the flow was shown, a value or the list differed while the four conditions still held, and the version is found incomplete when the flow is read again to be shown again, its reply SHALL say that approval was asked for in this run and is not recorded, and which conditions do not hold, and SHALL NOT say that no approval was asked for, and SHALL give no SHA-256 value and no list of findings. Before it records, it SHALL read `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` and the reports in `readers/` again; it SHALL compute the two SHA-256 values and the list of unanswered findings of severity `HIGH` again, the list from what it read again, and SHALL decide the four conditions again from it; when a condition no longer holds, it SHALL write no entry, ask nothing again, and say that approval was asked for and which condition no longer holds, whether or not a value or the list differs; when the four conditions still hold and either value or the list differs from what was shown, it SHALL write no entry, show the flow again and ask again, unless the version is found incomplete when the flow is read again to be shown again, when it shows nothing and asks nothing again.

A flow stands as approved while the SHA-256 of `FLOW.md` and of `SOURCES.md` equal those of the last entry of `APPROVALS.md`. When a condition of the version does not hold, the reply SHALL name the skill that does the next thing: first `flow:flow-revise`, within version 1, while version 1 has had no reading and holds content that is not yet settled.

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
| the two values, and no unanswered `HIGH` finding | the same two values, and one unanswered `HIGH` finding at `K4.2` | no: shown again |
| the two values | another value of `FLOW.md` | no: shown again |
| the two values, and one unanswered `HIGH` finding at `K4.2` | the same two values, and no unanswered `HIGH` finding, because a new entry of `DECISIONS.md` records the author's word on it | no: shown again |

#### Scenario: Nothing changed after the showing

- **WHEN** `flow:flow-approve` showed version 4, the author replies "I approve this flow.", and the two values, the list of unanswered findings of severity `HIGH` and the four conditions are, computed again, what was shown
- **THEN** one entry is appended to `APPROVALS.md`

##### Example: what is appended when nothing changed

| Shown before the question | Computed again before recording | Entry appended |
| ------------------------- | ------------------------------- | -------------- |
| the two values, and no unanswered `HIGH` finding | the same two values, and no unanswered `HIGH` finding | yes |

#### Scenario: A condition that no longer holds after the showing is said, and nothing is shown again

- **WHEN** `flow:flow-approve` showed version 4 with the four conditions holding and the author replies "I approve this flow.", and a condition no longer holds when the records are read again before recording, or holds then and no longer holds when the flow is read again to be shown again because a value or the list differs
- **THEN** no entry is appended, the flow is not shown again and the author is not asked again, and the reply says that approval was asked for and which condition does not hold

##### Example: a condition that no longer holds after the showing

| Shown before the question | Computed again before recording | Entry appended |
| ------------------------- | ------------------------------- | -------------- |
| the two values, and the four conditions hold | another value of `FLOW.md`, and the four conditions still hold; when the flow is read again to be shown again, a new entry of `DECISIONS.md` carries a line `Read again in:` whose report is not in `readers/`, so the third condition does not hold | no: says that approval was asked for in this run and which condition does not hold, not shown again |
| the two values, and the four conditions hold | another value of `FLOW.md`, and the third condition no longer holds | no: says which condition, not shown again |
| the two values, and the four conditions hold | the same two values, and the second condition no longer holds | no: says which condition, not shown again |

### Requirement: Reporting the state runs nothing and writes nothing

`flow:flow-status` SHALL report the version, which of the four conditions of the version hold and which do not, each condition given in the words of the last section of `plugins/flow/docs/FLOW.md`, the text of its numbered item up to the first colon, followed by the first sentence after the colon, including that a flow with no idea before its first appendix line needs no reading of main sections and that an appendix with no idea needs no reading, the positions whose source line holds `author to decide`, for version 1 the claims with no support given that no later entry settles, whether the flow stands as approved, and the one skill that does the next thing. When more than one thing is missing, it SHALL name the skill for the first of them in this order: a change or an item the version owes, content of version 1 that is not yet settled while version 1 has had no reading, a sequential reading of the whole flow, a reading of the corrections, a format problem, the author's approval. When the directory holds no file of a flow, it SHALL say so and name `flow:flow-draft`; when it holds a file of a flow but no `FLOW.md`, it SHALL say which files it holds and name no skill; in both cases it SHALL read nothing more and report no condition. When the directory holds `FLOW.md` and no `SOURCES.md`, or a `SOURCES.md` whose first line is not its version line, it SHALL say which of the two is lacking, name no skill, read nothing more and report no condition. A report that a line `Read again in:` names and that a line `Releases:` of a later entry names SHALL NOT be reported as missing. The one command it runs SHALL be the one that computes the two SHA-256 values; it lists files with the Glob tool and counts by reading. It SHALL invoke no skill and no agent and SHALL write no file.

#### Scenario: The next skill is named, not run

- **WHEN** `flow:flow-status` finds that the version owes no change and no item and has had no sequential reading
- **THEN** its report names `propositions:prop-proofread` as the next step and no agent has been started

##### Example: a version with no sequential reading

| Version 3 has had no sequential reading, and | Next |
| -------------------------------------------- | ---- |
| owes no change and no item | `propositions:prop-proofread` |
| still owes an item | `flow:flow-revise` |

##### Example: the last line of a report of flow:flow-status

| The next step | Last line of the report |
| ------------- | ----------------------- |
| a sequential reading | `Next: propositions:prop-proofread; this skill started no skill and no agent.` |
| the author's approval | `Next: flow:flow-approve; this skill started no skill and no agent.` |

#### Scenario: A directory without a flow is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds no `FLOW.md`
- **THEN** it reports no condition, says which files of a flow the directory holds, and names `flow:flow-draft` only when it holds none

##### Example: directories without a flow

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| no file of a flow | there is no flow to report on | `flow:flow-draft` |
| `SOURCES.md` and `readers/` only | there is no flow to report on; it holds `SOURCES.md` and `readers/` | no skill |

#### Scenario: The first missing thing names the next skill

- **WHEN** version 3 still owes an item and has had no sequential reading
- **THEN** the report names `flow:flow-revise` as the next step

##### Example: what is missing and the skill named

| What is missing in version 3 | Next |
| ---------------------------- | ---- |
| an item owed, and the sequential reading | `flow:flow-revise` |
| the sequential reading, and the reading of the corrections | `propositions:prop-proofread` |
| the reading of the corrections, and a format problem is listed | `propositions:prop-proofread` |
| only a format problem is listed | `flow:flow-revise` |
| nothing; the flow does not stand as approved | `flow:flow-approve` |
| nothing; the flow stands as approved | nothing in this plugin |

#### Scenario: Version 1 holds content that is not yet settled

- **WHEN** version 1 has had no reading, owes no change and no item, and the source line of `K5.4` holds `author to decide`
- **THEN** the report lists `K5.4` and names `flow:flow-revise` as the next step

##### Example: version 1 and the skill named

| Version 1 | Next |
| --------- | ---- |
| a source line holds `author to decide`; no reading | `flow:flow-revise`, within version 1 |
| `K5.1` is listed as a claim with no support given, and no later entry names it; no reading | `flow:flow-revise`, within version 1 |
| `K5.1` was listed so, and a later entry records the author's word that it stays as it is; no reading | `propositions:prop-proofread` |
| a source line holds `author to decide`; a reading of the whole flow is in `readers/` | `flow:flow-approve`: the content is listed, and is not one of the four conditions |

#### Scenario: A flow with main sections needs a reading of the main sections

- **WHEN** an idea of `FLOW.md` of version 3 stands in its main sections, the flow has one appendix, Appendix A, which holds an idea, and `readers/` holds `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding when `readers/` also holds `v3-read-main-1.md`, and otherwise as not holding, because there is no reading of the main sections

##### Example: the sequential reading of a flow with main sections

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| main sections and Appendix A | `v3-read-main-1.md`, `v3-read-appendix-A-1.md` | holds |
| main sections and Appendix A | `v3-read-appendix-A-1.md` | does not hold: no reading of the main sections |

#### Scenario: A flow of appendices only needs no reading of main sections

- **WHEN** the first idea of `FLOW.md` of version 3 stands after its first appendix line, the flow has one appendix, and `readers/` holds `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding

##### Example: the sequential reading of version 3

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| Appendix A only, with no idea before it | `v3-read-appendix-A-1.md` | holds |

#### Scenario: An appendix with no idea needs no reading

- **WHEN** an idea of `FLOW.md` of version 3 stands before its first appendix line, the flow has two appendices, Appendix A, which holds an idea, and Appendix B, which holds none, and `readers/` holds `v3-read-main-1.md` and `v3-read-appendix-A-1.md`
- **THEN** the report gives the condition of the sequential reading as holding, and no reading of Appendix B as missing

##### Example: the sequential reading of a flow with an appendix that holds no idea

| The flow | Reports in `readers/` | The condition |
| -------- | --------------------- | ------------- |
| main sections, Appendix A, and Appendix B with no idea | `v3-read-main-1.md`, `v3-read-appendix-A-1.md` | holds |

#### Scenario: A version that cannot be read is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds `FLOW.md` and a `SOURCES.md` whose first line is `# Section 1. Introduction`
- **THEN** it reports no condition, says that the first line of `SOURCES.md` is not a version line, and names no skill

##### Example: a first line that is not a version line

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| `FLOW.md`, and a `SOURCES.md` whose first line is not a version line | the version cannot be read; the first line of `SOURCES.md` is not a version line | no skill |

#### Scenario: A flow file without a sources file is reported and nothing more is read

- **WHEN** `flow:flow-status` is asked about a directory that holds `FLOW.md` and no `SOURCES.md`
- **THEN** it reports no condition, says that `SOURCES.md` is lacking, points to the section "A flow in an earlier format" of the format document, and names no skill

##### Example: directories whose version cannot be read

| The directory holds | The report | Next |
| ------------------- | ---------- | ---- |
| `FLOW.md` and no `SOURCES.md` | the version cannot be read; it holds `FLOW.md` and no `SOURCES.md` | no skill |
