# cite-check.jsonl

The records of one check, one JSON object on a line. There is one record of the kind `entry` for each entry of the bibliography, and at least one of the kind `citation` for each key at each citation command. `cite-check list --tex <main file> --records` prints them with everything the manuscript gives filled in and the judgments empty.

A key that is `null` counts as one that is not there. Page numbers count the pages of the file from 1, as a PDF reader does. They are not the numbers printed on the pages.

## `entry`: one entry of the bibliography

| Key | When | What |
|---|---|---|
| `key` | always | the citation key |
| `work` | always | `same`: every field the entry gives is what the work prints. `different`: at least one is not. `unconfirmed`: the full text was not read |
| `differences` | with `different` | a list of `{"field", "listed", "printed"}` |
| `fulltext` | unless `unconfirmed` | the text of the work, a path inside the directory of the full texts |
| `page`, `quote` | unless `unconfirmed` | the lines of the work that print its authors and title, copied from `fulltext` |
| `notice` | always | `none`, `corrected`, `retracted`, `withdrawn`, or `unconfirmed` when no source could be asked |
| `notice_source`, `notice_on` | unless `unconfirmed` | where it was looked up, and the day of the page or record that was read, `YYYY-MM-DD` |
| `access` | always | `available` when a reader can get the work, bought or free; `not available` for an internal draft and the like |
| `reason` | with `unconfirmed` or `not available` | why |
| `suggestion` | when the author has to see the entry | what to do about it |
| `decision` | after the author has decided | see below |

## `citation`: what the manuscript says a work says, at one place

| Key | When | What |
|---|---|---|
| `key`, `file`, `line` | always | the place, as `cite-check list` prints it |
| `note` | always | the optional arguments as written, `[see][Lemma~3]`; `""` when there are none |
| `claim` | always | what the manuscript says the work says here |
| `verdict` | always | see below |
| `page`, `quote` | with `supported`, `partly supported`, `wrong place`; otherwise when a passage shows it | the deciding passage, copied from the full text, in one piece |
| `fulltext` | when it is not the text of the entry record | the text that was read, for example another version |
| `challenge` | unless `unconfirmed` | what the second reader tried against the verdict, and found |
| `reason`, `suggestion` | unless `supported` | why the verdict is not `supported`, and what to change |
| `version` | when the work was retracted or withdrawn and `note` is not empty | the version by which the place in `note` is numbered |
| `without` | when `access` of the entry is `not available` | a wording that stands without the citation |
| `decision` | after the author has decided | see below |

A citation that makes two claims has two records with the same place. A command with several keys, `\cite{A,B}`, has a record for each key, and its optional arguments stand in each.

| Verdict | Meaning |
|---|---|
| `supported` | the passage says it, with the same conditions and the same strength |
| `partly supported` | the passage says part of it, or it takes an inference to get there |
| `not supported` | the work was read and says something else, or nothing about it |
| `wrong place` | the work says it, but not at the lemma, theorem, section or page the citation names |
| `cannot tell` | the work was read and the question stays open |
| `unconfirmed` | the full text was not read |

## `decision`: the author's own word

`{"words": "<what the author wrote>", "on": "YYYY-MM-DD"}`. It is written only after the author has seen the item and decided on it, in the author's words. The item then no longer waits for the author. Nobody else's words are a decision, and it takes no other key out of the record.

## The full texts

A text is either the JSON file that `akashic fulltext text` writes, or plain text in UTF-8 as `pdftotext` writes it, where each page ends with a form feed. The paths are relative to the directory given with `--fulltext`, or to the directory of the records, and stay inside it. A PDF, or a scan without letters, is no text.

A passage is found with compatibility forms resolved and white space and hyphens left out, so that a line of the work may end inside a word. It may run on to the next page. Capital letters count, and so does every other character. It holds at least 10 characters.

The full texts belong to their publishers: keep them outside every git repository.

## What `cite-check check` reports

| Code | What |
|---|---|
| C1 | a line that is no record, or a record of another shape |
| C2 | a record for an entry or a citation that the manuscript does not have |
| C3 | an entry or a citation without a record |
| C4 | a judgment without a full text, or a passage that is not in it or not on the page named |
| C5 | a judgment without what it needs beside it, as the tables above say |
| C6 | a file the manuscript names that was not read |

After these comes a table of what waits for the author, and a last line that begins `cite-check: CLEAR` or `cite-check: STOP`. With `--all` the table has every record. Exit codes: 0, clear; 1, stop; 2, an input cannot be read or an argument is wrong.
