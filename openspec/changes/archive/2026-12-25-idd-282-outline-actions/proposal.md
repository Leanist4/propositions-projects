# Proposal: a command of the tool for each block of the outline actions

## Why

The shared file of the outline actions finds the repository, the ledgers and the sources, compares, and records
approvals with long shell and `jq` commands. Issue 282 is the last of the three parts of issue 102.

## Decided by the maintainer (2026-12-25)

- Machines without the tool keep the `jq` commands, so the blocks stay.

## What Changes

- Twelve calls: `outline begin`, `manuscript`, `ledgers`, `root`, `confirm`, `sources`, `references`, `place`,
  `ids`, `keep`, `approve`, and `outline status --differences`.
- The shared file has one table that says which call stands for which block. What it says about the answers holds
  for both, so the text beside the blocks is not written twice.
- Tests run the blocks and the commands on the same repositories and outlines.

## Decided while building

- `outline ledgers` lists the ledgers and compares each with the manuscript in one call.
- `outline approve` replaces the approvals file in one step; the block appends with `cat`, which a full disk can cut.
- Taking an edit back stays a `cp`, on every machine.

## Impact

- Affected spec: `article-outline`. 0.9.0 is not released, so no user sees a difference yet.
