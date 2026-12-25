# Proposal: the outline skills use the tool for the three checks it has

## Why

The write check, the locators and the status of an outline are written twice: as `jq` in the shared file of the
outline actions, and as subcommands of the tool. Only the status had ever been compared, sixteen times by hand.
Issue 102 asks the skills to call the subcommands, and to compare both first.

## Decided by the maintainer (2026-12-25)

- Split in three: first the three checks that have a subcommand; then the commands that write the outline files;
  then the other thirteen. This change is the first part.
- The tool is a macOS program. Machines without it keep the `jq` commands.

## What Changes

- The shared file asks once whether the tool is installed and is version 0.9.0 or later, and then uses
  `outline check`, `outline locators` and `outline status` in place of three `jq` commands. An older tool does
  not know every key of the format, so it is not used.
- `outline check` and `outline locators` take `--copies`, and `outline locators` takes `--list`, because the
  approve action checks copies and the premise check needs the list of files that were read.
- Tests run the `jq` commands and the tool on the same outlines.

## Impact

- Affected spec: `article-outline`. 0.9.0 is not released, so no user sees a difference yet.
- The two implementations stay, by the maintainer's decision; the tests keep them alike.
