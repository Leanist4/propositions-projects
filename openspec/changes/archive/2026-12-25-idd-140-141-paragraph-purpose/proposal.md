# Proposal: a paragraph record can say what its paragraph is for, and the premise check looks for two more things

## Why

A paragraph written from an outline can be right sentence by sentence and not read as a paragraph (#140).
The record holds what the paragraph states and not why a reader meets it there, and the writing skill
may say nothing but the points, in their order: no topic sentence, no link. Nothing checks an outline for
an example, a definition or a result that nothing before it asks for either (#141).

## What Changes

- Three optional keys on a paragraph record: `enters_with`, `hands_on` and `order`. An outline without them is
  read and written as before.
- A paragraph written from a record with one of the first two may hold a topic sentence and linking
  sentences, and with `"order": "free"` make its points in another order. The list is closed, and no such
  sentence may make a claim that no point states. `outline-point-reader` reports what goes beyond it, and
  now an order the record does not leave free.
- The premise check has a seventh kind (not called for, #141) and an eighth (does not connect, #140), both
  judged by `outline-checker`.
- The vocabulary of moves has `transition` for the new sentences.
- Draft asks once what the article promises its reader, and writes the answers as `opens` and `discharges`:
  the part of #52 that no other issue covers.
- `docs/OUTLINE.md` says how an outline and a flow stand to each other, and `docs/OBLIGATIONS.md` how the
  kinds of `flow-reader` stand to the groups (points 3 and 4 of #142).

## Decided by the maintainer (2026-12-25)

The two fields are optional and old outlines are not filled in; the writing rule is relaxed only for a
paragraph whose record says what it is for (#140). The seventh kind of the premise check comes first, and the
layer of the walk waits for #62; figures, tables, quotations and notation are written down as out of scope (#141).

## Decided here

- `order` counts only together with one of the two fields, so that nothing is relaxed by `order` alone.
- The two kinds leave out the abstract, and the eighth does not compare across `part`.
- Neighbours are compared across a section boundary too, since the reader goes on there.

## Impact

- Affected specs: `article-outline`, `article-construction`, `article-obligations`, `skill-division`.
- Affected code: `OutlineCheck.swift`; the write check in `outline-actions.md`.
- Left: the format check of the three keys by the pinned tool comes with 0.9.0. The entry
  `motivation.called-for-by-prefix` stays a gap of #141.
