# Proposal: the batch tool refuses moves without a tree

## Why

`structure-batch.py split --moves-only` carries a head that is still `pending` into the batch without a word (#179, point 10).
The path that annotates only moves is for sidecars whose tree is in place, and only the text of the skill kept it so.

## What Changes

- `propositions structure split` and `merge` are the port of `structure-batch.py`, with the same options and the same files.
- With `--moves-only` both refuse while the tree is not in place, and name each place that shows it.

## Choices the author made by accepting the recommendation

- The refusal is the tool's, and the tool is ported to Swift first. A new check is not added to the Python script
  (`.claude/rules/swift-is-the-implementation-language.md`, exception 2).

## Choices made here

- "In place" is what the text of `propositions:prop-annotate` has said since #274: no error of a rule other than S9 in the
  sidecars read as a draft, and no head that is `pending`. The two commands of the skill become one.
- The exit code of the refusal is 1, so that a skill can tell it from an input that cannot be read, and take the full annotation.
- A merge has to cover the ledger once, and every paragraph. The Python tool takes every `input-NN.json` of the directory,
  also one that an earlier split left there.
- An answer without a `head` is refused when the tree is annotated: the Python tool takes it for a root, so answers about
  moves, merged without `--moves-only`, would take every head away.
- Sidecars of another `structure_version` are an invalid input for the moves alone, as for the validator that the skill runs.

## Not in this change

- The skill calls the Python script until the binary with this command is released, and runs its two commands before it.
- `structure-batch.py` stays as it is.
- A comparison on the two reference manuscripts.
