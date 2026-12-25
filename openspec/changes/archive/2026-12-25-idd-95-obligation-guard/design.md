## Context

The guard was 90 pytest cases on a small table in memory and on the committed one. A sweep held that the 43 cases of two lists each named one message of their own. The other refusals had cases for some of their conditions: a note on issue 46 counts eleven refusals that could be taken out unseen, and three of the four gaps that were pinned then.

## Decisions

### Each refusal has a name

A problem holds the name of its refusal (`ObligationGuard.Refusal`, 67 of them) beside its message, and each name is reported in one place. A case says which refusal it tries. So a case fails when that refusal is gone, also when another message speaks of the same entry, and a test finds a refusal that has no case. Each of the 67 was taken out in turn on a copy: the tests failed every time.

### The cases change the committed table

The earlier cases changed a table of four entries. The committed table has no problem, which is a test, so a change of it shows what that change causes, and also the checks of completeness and of the review can be tried without a list of problems that the small table has anyway.

### The pinned entries are one list

The guard pinned one entry by all its keys, two gaps by three, and tests on the committed table pinned ten others. `ObligationGuard.reviewed` holds them together with the four that are information. Of the four gaps that issue 47 pinned, one is still a gap: `truth.cited-work-agrees` (#50). `truth.not-refuted` (#62), `index.structure-faithful` (#66) and `index.profile-fits-manuscript` (#70) have checks and are pinned with these. `motivation.called-for-by-prefix` (#141) is a gap that was pinned later. Each has a case by name.

### The number of the exception stays

Exceptions 4, 5 and 6 of the rule are cited by number in the outline procedure, in a test, in earlier entries of the rule and in comments on issues. Renumbering would make the comments wrong, which cannot be changed. The third is one line that says it has ended.

### What takes the place of each earlier case

The names stand without `test_obligations_`. Names in quotation marks are cases of `A change of the table is refused, and the message names it`.

| Earlier | Now |
| ------- | --- |
| `small_table_breaks_no_format_rule` | `The table has no problem`: the cases change the committed table, so there is no second one |
| `format_refusal_names_what_is_wrong`, 38 cases | `A change of the table is refused, and the message names it`, with the same names but for three: "groups out of order" is "groups in another order", "warning rule on a non-mechanical entry" is "warning rule on an entry that a reading decides", "unreviewed entry passing on a warning" is "entry passing on a warning nobody reviewed" |
| `each_refusal_case_names_one_message_of_its_own` | The same test: for every case, not only those of two lists, the unchanged table gives no such message and the changed one exactly one, and the message is told by its refusal too |
| `guard_reads_vocabularies_from_their_source` | `The vocabularies are those by which the validators judge` |
| `check_that_no_entry_names_is_reported` | "no entry for …", one case for each of the 56 checks |
| `new_vocabulary_value_has_to_be_placed`, 2 cases | "new value of …", one for each of the four fields, with the same two words |
| `value_is_placed_once` | "value named and listed", "value no longer listed" |
| `unconstrained_item_is_checked`, 3 cases | "item without a reason", "field not accounted", "listed value outside the vocabulary" |
| `reviewed_entries_are_required` | "… is gone" for each pinned entry and each layer that is not walked; "no entry on announcements"; the cycle and the thesis; "no gap owned by …" for 50, 55 and 141; "… without its mark" for the four entries with an outside source |
| `reviewed_entry_cannot_be_changed` | "dependence.cites-backward, another …" for each key; "a mark that the specification does not name"; "cited works asked of external propositions only"; "cited works owned by another issue" |
| `reviewed_info_entry_keeps_its_rule` | "index.arcs-do-not-cross, another on_warning", and the same for the other three |
| `document_cannot_copy_the_table` | `A document may name two entries and no third`, and a third id put into the committed document |
| `document_has_to_say_the_essentials` | `A document that lacks what it has to say is refused`: each outcome, issue, word and phrase taken out of the committed document |
| `document_terms_are_matched_whole` | `A term of the document is matched whole`, `A document may name two entries and no third` |
| `verification_document_points_to_the_obligations_document` | `A verification document without the pointer lacks each phrase`, `The two documents have no problem` |
| `guard_names_a_malformed_table`, 5 cases | `A table that is no table is named as one`, the same five and an object without keys; `An empty data file is refused` |
| `guard_names_a_value_of_the_wrong_type`, 5 cases | "id is a list", "class is a mapping", "mixed types in applies", "info on an entry with no id", "verified_by is text"; every check of the guard runs on each changed table |
| `loader_refuses_a_key_given_twice` | `A data file that holds a key twice is not read`, in an entry, in `applies` and at the top |
| `motivation_applies_is_locked` | "motivation asked of every claim" |
| `table_has_no_problem` | `The table has no problem` |
| `citation_graph_has_two_entries` | `The citation graph has an entry on cycles and one on uncited propositions` |
| `forward_citation_entry` | The pinned entry `dependence.cites-backward`, and `The forward-citation entry names what may point forward, and the document quotes it` |
| `placement_entries`, `placeholder_entry`, `verdict_entry`, `entry_decided_by_a_reading`, 10 cases | The pinned entries of these names: every key but `criterion`, a key that the entry does not have among them |
| `readings_document_has_every_reading` | `The document of the readings has every reading` |
| `records_of_a_reading_pass_the_validator_that_the_skills_run` | `The records in the document pass the validator that the skills run`; skipped, with the reason, where there is no Python 3.10 |
| `reviewed_entry_has_its_values`, 7 cases | The pinned entries for five, and `A reviewed check without a pinned entry has one entry, and its warning is judged` for `structure:S6` and `ledger:R1.5` |
| `document_has_no_problem` | `The two documents have no problem` |

New are cases for a group that is text, a group key that is not known, a missing `does`, a malformed axiom, an entry that is text, each required key, an id with a capital letter, an unknown unit, a blank criterion, an owner that is no issue number, a reading that no reader makes, the shape of an item under `unconstrained`, an entry of a layer that is not walked whose check or methods change, and the class or group of the entry on cycles.

### Nothing is lost

Both guards ran on the 298 changed tables. They refuse the same ones, and the messages of the checks on the format and on completeness are the same word for word. Those on the review differ in wording. The Swift guard also reports `external_source` on a pinned entry as a change of that entry.

## Risks / Trade-offs

- The table is read by the strict reader and no longer by PyYAML. `ObligationTableTests` compares the two where PyYAML is installed and says that it is skipped elsewhere. A form that YAML allows and the reader does not is refused, which is what the command does too.
