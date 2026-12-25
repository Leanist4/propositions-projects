## Context

The table, the four outcomes, applicability and the definition of soundness are in `article-obligations`. Seven points there bind the rules. Issue 71 lists 19 cases that text alone did not settle; issue 47 has 29 worked cases with answers, decided against rules under which nothing could pass.

## Goals / Non-Goals

- Goal: never call an entry `passed` where that was not shown. Where the documents leave something open, the reading that keeps the unit `unverified` is taken.
- Goal: everything that is known of a single check stands in one file, `ObligationChecks.swift`, so that a new check is one line and a new layer of the walk is one in `Reading`.
- Non-goal: the sessions that produce the reports.

## Decisions

### The 19 open cases of issue 71

| # | Case | Settled by | Rule | Test in `ObligationOutcomesTests` |
| - | ---- | ---------- | ---- | ---- |
| 1 | The warning `disagreement` has no rule id | #62 | The Swift validator prints none. Its `not-refuted` names every verdict on the proposition and is the check of an entry | cases 1, 14 and 19 |
| 2 | A finding on a proposition whose applicability cannot be read | here | It is listed at that proposition, which stays `unverified`, and counts nowhere else: the unit already keeps the article from being sound, and whether the finding is one under this entry is not known | cases 2 and 17 |
| 3 | A check that only warns: is a warning judged right a failure | here | Yes. The judgement is the record against the unit that point 3 asks for | cases 3 and 15; case 3, the other checks |
| 4 | R1 does not show whether there is a `retired` key; a missing text under a malformed block | here | The key is read from the ledger, not from the message. A malformed block retires nothing, so the missing text fails the entry on texts, and the block fails the entry on retirements. With the text in place R1 warns of the block alone, which has to be judged. `null` is no retirement | case 4 |
| 5 | A malformed block: a unit for the ledger validator, retired for the structure rules | #68 and here | The report of the structure rules lists the proposition as skipped with that reason, so it is `unverified` there. A record that it has in the sidecar is one of no live proposition, an error of S1 for the article. Correcting the block, which the entry on retirements names, resolves all of them | case 5 |
| 6 | Two propositions with one id: whose finding is it | #68 | Reports name each by its line. A rule that reads one of them alone lists the other as skipped | cases 6 and 18 |
| 7 | A run that stops before any rule | #68 | Its report has `not_run` for each rule and no inputs. It does not count, and the reason is that of the run | case 7 |
| 8 | What `--partial` prints in place of errors and warnings, or not at all | #68 and here | The report has `partial` in its mode and does not count. Nothing of it has to be told apart | worked cases 14 to 20 |
| 9 | The lines of R13 on propositions it could not place | #68 | They are `skipped` in the report, so the unit is `unverified`. They are no findings | case 9 |
| 10 | Two styles of labels under `audit:R2`; a third FYI under `audit:R3` | #68 and here | Both styles have the rule id `R2`, which is the entry on leaked labels. The third FYI is a finding on a name in a document, so it counts for the entry on names the code defines and has to be judged | cases 10 and 16 |
| 11 | S5 on a thesis id that names no live proposition, and on what the abstract opens | #47 and here | The second has an entry of its own by now. The first counts for the entry on the thesis: such an id does not show that a thesis is stated, and the criterion on the plans does not speak of it | case 11 |
| 12 | V1 also judges `evidence_ref` and the newer fields | here | A finding counts for the only entry of its check, whether or not the criterion speaks of it | case 12 |
| 13 | The article as one more unit of an entry verified by methods | here | There is no such unit. A record names a proposition, and a verdict on one that is retired, or to which the entry does not apply, changes no outcome of the entry | case 13 |
| 14 | Which verdict is the latest | #62 | "Which verdict counts" in `verification-records`; only records of the earlier format go by date | cases 1, 14 and 19 |
| 15 | A warning under `judge` that nobody judged, and one judged right | here | `unverified`, then `failed`. A warning says that someone has to look; nobody has said yet that the criterion is broken, and point 3 asks for something that stands against the unit | cases 3 and 15 |
| 16 | Which finding counts for an `info` entry | here | The one that the entry was reviewed for, told by its kind. Anything else counts for the other entries of the check, or, under S7, which has one entry, has to be judged | cases 10 and 16; worked case 29 |
| 17 | Does the finding of case 2 count for the article too | here | No, see 2 | cases 2 and 17 |
| 18 | A proposition without an id, or with a shared one | #47, #68 | Named by its line. A ledger with a line without an `id` stops the validators, so every entry of theirs is `unverified` | cases 6 and 18 |
| 19 | A `refuted` record while the entry on verdicts is a gap | #62 | It is no gap any more. The entry is `failed` | cases 1, 14 and 19 |

### The worked cases of issue 47

All 29 are tests. The answers are those of issue 47 except where that round could not give `passed`, or the table has changed since:

- 5, 9, 10 (the two live propositions), 12 (the third proposition), 13 (the entry on texts), 15, 16 (each proposition), 17 and 18 (the other entry) and 29 are `passed`: the report says that the unit was examined.
- 12: the article is no unit more. The report names every proposition on a cycle, which the printed line does not.
- 17: a commitment that the abstract opens fails the entry on the abstract, which was split from the plans since.
- 25: the entry whose check was a gap owned by #46 has a check.
- 26: `failed`, because the entry on verdicts has a check.

### A favourable judgement by a model needs a second one

`docs/OBLIGATIONS.md` gives the reason for entries that a model decides: a judgement by a language model needs a second reading by another model. A judgement that sets a warning aside lets an entry pass in the same way, so the same is asked. A person's judgement is enough alone. An unfavourable one stands whoever made it.

### A verdict against a walk stands against each check the walk covers

A record has one status for all its `covers`. When it is `partial`, one of the layers found something, and the record does not say which. Calling the others `unverified` would leave a proposition that was read and refuted without a single failed layer. The remedy is the same in both readings: read again, layer by layer if need be, and name the earlier record in `supersedes`.

### An outdated verdict against a proposition

`verification-records` lets a verdict on an earlier version stop counting, and `validate verification` names it with `set-aside` while no current verdict lists everything it listed. Such a verdict does not fail an entry: it is not about the article as it is. It does not leave the entry free to pass either: two later readings that leave out what was found wrong would pass it, and nothing would show that anyone looked there again. So the entry is `unverified`, with the record named as the reason, until a record answers it by reading the same things or by naming it. The same holds for a judgement that a warning is right. The rule goes by the verdict of one method and one reading, as `verification-records` does: a reading of fewer or more checks does not answer it, and a record of another method cannot name it.

### Nothing to compare where something was not read

A rule that has nothing to compare settles the unit, except where its `scope` says that it did not read something, as `docs/CHECK-REPORT.md` has it: a citation command without keys could be the one that has a label in its note.

### What a favourable record has to have read

`verification-records` calls a record current when its inputs have not changed and the proposition is among them. For two kinds of checks that is not enough to see a change of what the proposition was compared with, so the rule asks for more: L4 is about the cited propositions, and the empirical layers about the artifacts that the proposition names. `propositions records proofread` writes the first by itself and the second with `--artifact-root` or `--input`.

### The coverage check and the body

The severity `error` of the coverage check is taken as a warning, as the last text version of the rules had it: every manuscript has uncovered runs, such as the bibliography, and an error could never be set aside. The report is asked for each line of the body, since a run names the lines it was given. A file that `\subfile` or `\import` brings in is outside the input tree, and so outside every run: the entry stays open while there is one, since a judgement that `placeholders` asks for says nothing about its text.

### A second file reader for the table was not written

The reader of the vocabulary refuses what it does not know, which is what the table needs too. It now takes three more forms of a value and the nested keys, only for the table, so that the vocabulary is read as before.

## Risks / Trade-offs

- A judgement is matched by the words of the finding. When a later version of a check words it otherwise, the judgement no longer applies and the warning is open again. That errs on the safe side.
- What a `scope` names as not read is no finding, so no record can judge it. Where the rule had nothing to compare, the entry stays `unverified` until the manuscript or the reader is changed.
- Some entries stay `unverified` for some articles whatever is done, because their rule does not run there: R9 without a labelled theorem-like environment, the profile of a ledger without `_meta.json`. The rules do not guess; the reports would have to say `nothing_to_compare`.
- The command trusts the reports and the records as they are written. Both can be compared with the files and are no proof against forgery, as the maintainer decided for the records.
- Entries that other branches add have to be known here: a check that is not in `ObligationChecks.all` or `Reading` makes the command refuse the table, and a test fails.
