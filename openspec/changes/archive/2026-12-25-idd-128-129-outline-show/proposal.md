# Proposal: the outline to approve is a page written by a program

## Why

Before an approval the skill shows the outline by typing it into the reply. For an outline of a
hundred records that is ten thousand words, hard to read and hard to search, and nothing compares
what the author reads with the copies the approval is recorded from (#128, #129). Moving a section
has the model type every moved record again (#128).

## What Changes

- `propositions outline show` makes the page from the display copies, by the rules of the approve
  action: never approved in full, changed by its differences, unchanged in one line, and for the
  whole outline its order and the sections removed or added. With `--out` it is a `.md` file, and
  the command prints the counts for the reply.
- The page goes where the caller says, not into the directory of the outline, which holds three
  files. The approve action already has a stage directory outside the repository for its copies.
- A note that several records share is printed once, and named after that.
- `propositions outline reorder` puts whole lines in the order of a list of section ids. The order
  of the records inside a section stays an edit.

## Impact

- Affected spec: `article-outline`.
- Affected code: `OutlineShow.swift`; `OutlineStatus.swift` (its reading of the approvals is shared);
  `Outline.swift`; `CLI.swift`.
- An approval record does not hold a hash of the page: the approve action already refuses when the
  outline differs from the copies the page is made from.
- Not in this change: the skills still show the outline in the reply. The released tool (`cli.lock`)
  has neither command; derive, approve and revise change when the lock moves to 0.9.0.
