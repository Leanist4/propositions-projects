## ADDED Requirements

### Requirement: A rewrite can be read before its outline is approved

`propositions write prepare --rewrite --preview --outline <directory>` SHALL make the copies of a rewrite from an outline that passes `propositions outline check`, whether or not it stands as approved or was ever approved (one that never was has no approvals file), and whether or not a group of choices is open (issue 134). `--preview` without `--rewrite` is refused (exit 2). `write.json` records that the copies are a preview. Everything else `prepare` refuses for a rewrite it SHALL refuse for a preview.

`write check` on a preview SHALL look at the staged files of the tree only: that they are UTF-8, include no file `prepare` did not copy, and hold no banned phrasing of `article.json`; and that no input of the run, no file of the manuscript and not the ledger changed after `prepare`. It SHALL ask for no `outline-map.jsonl` and SHALL NOT judge the staged ledger or sidecars. It SHALL then list each live proposition of the ledger whose text is not in the staged tree, one line each with `not in the preview`, the id, the location and the text separated by tabs, and say when the manuscript does not have the text word for word either; a text whose white space alone differs is there, and a file the staged manuscript no longer includes is not part of the tree. It ends with `preview: <n> file(s) changed, <m> of <k> live proposition(s) not in it word for word`. The list changes no exit code: 0 without a problem, 1 with one.

`write commit` SHALL refuse a preview and write nothing, also when the outline was approved since. A preview whose mark was taken out of `write.json` is a rewrite, and passes the gate of a rewrite or is refused.

#### Scenario: The author reads the draft first

- **WHEN** the author wants to read the reorganized manuscript before approving its outline
- **THEN** the copies are made without an approval, the propositions that are not in them word for word are listed, and nothing can be written from them

##### Example: a preview before the outline is approved

- **GIVEN** the structure fixture and an outline of two records with no approvals file
- **WHEN** `write prepare --rewrite` runs, then with `--preview`; `write check` runs, one sentence is reworded in the copy, `write check` runs again, the outline is approved, and `write commit` runs
- **THEN** the first is refused and the second makes the copies; the first check lists nothing; the second lists the proposition of the reworded sentence with its location and exits with 0; and `commit` exits with 2, the manuscript as it was

##### Example: what a preview does not pass over

- **GIVEN** `--preview` without `--rewrite`; an outline that breaks the format; a preview of an outline approved without `whole` whose mark is taken out of `write.json`; and a preview whose manuscript changed after `prepare`
- **WHEN** `write prepare`, `write commit` or `write check` runs
- **THEN** the first two are refused by `prepare`, the third by `commit`, and the last is reported by `check` with exit 1
