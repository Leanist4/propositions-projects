# Proposal: commands for the check of the citations of a flow

## Why

The citations of a flow were checked with seven scripts whose paths belong to one manuscript (#145). Fourteen readers gave
235 quotations; looking each up on its page caught wrong page numbers and citations from memory, and several rules of the
scripts were wrong at first. Another manuscript could not use them.

## What Changes

Five subcommands of `propositions flow`, one for each step, and the form of a reader's answer: `cite-split`, `cite-works`,
`cite-quotes`, `cite-apply` and `cite-report`.

## Choices the author made by accepting the recommendations

- The text of a page comes from `pdftotext`, as in the check that was measured, and not from PDFKit. The commands can then
  be tested on Linux too.
- The library is read as the JSON its command line prints, `akashic get-entry --json`, and not from its store.
- Swift, and the format of a flow as `plugins/flow/docs/FLOW.md` has it now.

## Choices made here

- The names of the commands, and the wording of the nine verdicts. The issue names four exemptions without saying which;
  they are taken to be structure, own result, own definition and common knowledge.
- A result `on page <number>` is given for the page before and after only.
- A page and a quotation are compared with the matcher of `cite-check` (#220), without regard to letter case. The scripts
  compared letters and digits alone, and `-0.45` was then the same as `0.45`.
- `cite-apply` adds only the author, the year and the checked places of a work whose quotation was found. A reader can print
  in the content a page or a second work that no citation of the answer names.
- A printed page number is taken only when it, or the next number on the page beside it, stands in the text of the PDF. A
  manuscript without page numbers has no printed page to give.
- A place no command can look up, such as a section or a chapter, is not applied: the author adds it with
  `flow:flow-revise`. Two works of one author and year are applied only when the answer names the file.
- The matcher of `cite-check` no longer finds a passage that is cut inside a word or a number (`0.4` in `0.45`), and the
  specification `cite-check` says so.
- An added pair of parentheses may hold nothing of the old text: `not` would otherwise become `(not)`.
- `cite-apply` needs the heading of an entry of `DECISIONS.md` that is there, because a change of a flow has a tag that
  names one. It writes no entry: that is `flow:flow-revise`.
- A finished answer is one under its final name with no file `.partial` beside it. The issue also proposes a list of
  finished readers; one of the two is asked for, and this one needs no second file to be kept right.

## Not in this change

- A skill that runs the steps and dispatches the readers, and the second reader who does not know the first verdict. It
  comes with the release of the binary that has the commands.
- A trial on a real flow.

## Impact

- New specification `flow-citations`. New code: `BibFile.swift`, `FlowCite.swift`, `FlowCitePlaces.swift`, `FlowCiteRun.swift`; changed: `CLI.swift`.
- `pdftotext` has to be installed for `cite-quotes`; the command says so when it is not.
