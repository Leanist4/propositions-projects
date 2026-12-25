## MODIFIED Requirements

### Requirement: Write mode writes from an approved outline record, read back by a reader

`propositions:prop-write` SHALL, when the author asks to write from the outline, take its plan from one paragraph record of the outline: by default the first record in the paragraph file that does not carry `dropped`, that is in no option of a group which is open or whose choice is another, whose section stands as approved (`propositions outline status`), and that `outline-trace.jsonl` does not name (`propositions outline trace`); another record only when the author names it. When there is none, the skill stops and says that the section has to be approved with `propositions:prop-approve`. The paragraph says the record's points in order and nothing the points do not say, except as the next paragraph allows; a point with `pending` gets `{PENDING: <its pending text>}`; a record that carries `carry` is the block its `from` names, copied with only the changes its `edits` lists; the first record of a section whose heading is not in the draft comes with that heading line (`write prepare --heading`). `write prepare` runs with `--outline` and `--outline-paragraph`.

For a record that carries `enters_with` or `hands_on` and does not carry `carry`, the skill MAY do three things more, and SHALL do nothing else because it is like one of them: open the paragraph with one topic sentence that says what the paragraph is for; write linking sentences that lead the reader from one point to the next, or from the text before the paragraph into it or on to the text after it; and, when the record carries `"order": "free"`, make the points in another order. Neither kind of sentence SHALL make a claim that no point states (a result, a number, a citation, a reason, a comparison, a limit or a definition). In the ledger each is a `commentary`, and its `move` in the discourse sidecar is `transition`. The skill shows the author each such sentence and each changed order before asking.

After the gates of write mode pass and before the author is asked, the skill SHALL write the paragraph record and the new paragraph to two files in the staging directory and dispatch the agent `propositions:outline-point-reader` (Read only) with those two paths and nothing else. The agent reports, as a closed list of three kinds, a point the paragraph does not say (or says in part, or contradicts); a result, number or citation the points do not state, which for a record that says what its paragraph is for is any claim the points do not state and any sentence that is neither a point, a topic sentence nor a linking sentence; and points in another order when the record does not leave the order free. Its findings are shown to the author with the rest, as a reader's judgment; they are not entered in the obligations table. The skill does not write `outline-trace.jsonl`; `write commit` appends to it, and the skill runs `outline trace` after the commit.

No executable check: the mode is instructions that a model follows; the commands it runs are tested under the capabilities `write` and `article-outline`.

#### Scenario: A paragraph is written from the outline

- **WHEN** the author asks to write from an outline whose first untraced record is in an approved section, and confirms what is shown
- **THEN** the skill writes it through `write commit` with `--outline`, shows the reader's findings before asking, and `outline trace` lists the record afterwards

#### Scenario: A paragraph needs a sentence no point states

- **WHEN** a record carries `enters_with` and its points can be linked only by a sentence that gives a reason no point states
- **THEN** the skill does not write that sentence, and tells the author that the reason is a new point, to be planned with `propositions:prop-outline-revise`

##### Example: what a paragraph may add to its points

The record of the first five rows carries `enters_with` "Does spacing still help when the test comes a week later?", `hands_on` "The benefit differs between the delays, so the reader asks why." and `order` `free`, and has two points: `p-4.1` "Spaced review led to better recall than massed review after one week." and `p-4.2` "The difference was smaller after one day.". The record of the last row has the same two points and none of the three keys.

| The paragraph | Finding |
| --- | --- |
| opens with "This paragraph asks whether spacing still helps after a week." and then says both points | none: a topic sentence |
| opens with "Spacing is the best method known for long delays." and then says both points | kind 2: the first sentence makes a claim that no point states |
| says `p-4.1`, then "The next comparison is at the shorter delay.", then `p-4.2` | none: a linking sentence |
| says `p-4.1`, then "Because memories fade at a constant rate, the delay matters.", then `p-4.2` | kind 2: the linking sentence gives a reason that no point states |
| says `p-4.2` and then `p-4.1` | none: the order is free |
| says `p-4.2` and then `p-4.1`, for the record without the three keys | kind 3, naming `p-4.1` |
