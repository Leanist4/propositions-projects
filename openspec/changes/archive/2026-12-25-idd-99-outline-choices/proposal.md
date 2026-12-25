# Proposal: paragraphs of which only some will stay

## Why

An author plans one paragraph that could stand in either of two places, or two versions of it, and has not
decided. Issue 80 tried a key on the paragraph record, `alternative_to`; four rounds of verification found, at
every other rule of the outline, a case that lost data or misled the author, because the key made it uncertain
whether a record is in the article. Issue 99 asks for another shape.

## Decided by the maintainer (2026-12-25)

A file of its own, `outline-choices.jsonl`, with one line for each group and `chosen` only once the author chose.
An outline that carries the old key is converted once by its author.

## What Changes

- The format of the file, and what `outline check` reports about it.
- Which records are in the article is worked out from the groups by every command that reads an outline.
- An approval keeps the groups that name its paragraphs. It covers every option, so a choice made later is no
  change; sections that share an open group are approved together.
- No text is written from a paragraph that waits for a choice or was not chosen.
- The premise check judges each option in its place.

## What this changes in earlier behaviour

- `outline status` prints one more line, `groups that wait for a choice`, also for an outline without the file.

## Impact

- Affected specs: `article-outline`, `write`, `article-construction`.
- The binary the plugin fetches (0.8.1) does not know the file. Until 0.9.0 is released, `prop-write` and
  `prop-reorganize` look at it themselves.
