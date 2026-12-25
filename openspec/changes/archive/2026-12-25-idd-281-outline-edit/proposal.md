# Proposal: the records of an outline written by the tool

## Why

The outline skills write JSON by hand. A backslash before `"`, `\` or `/` that is written once instead of twice is
valid JSON and loses a character of the text, and no check sees it in a `says` or a `text`. Issue 281 is the
second of the three parts that issue 102 was split into on 2026-12-25.

## What Changes

- `propositions outline edit` reads a file of plain text with the records to add, change, move or remove, and
  writes the JSON. It checks the outline with the changes first, keeps copies of the files, and leaves the other
  lines as they are. `--new` makes the files of a new outline.
- Derive, draft and revise use it where the installed tool is 0.9.0 or later. `prop-outline-revise` pre-approves
  the Write tool, for the file of changes in the stage directory.

## Decided while building

- One command with four kinds of change in a file, not one subcommand for each: a merge removes two records and
  adds one, and only the result of all three passes the check.
- `dropped` is a key like any other (`dropped = <reason>`), so it has no command of its own.

## Impact

- Affected spec: `article-outline`. 0.9.0 is not released, so no user sees a difference yet. Without the tool the
  skills write the lines as before.
