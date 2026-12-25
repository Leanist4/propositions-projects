# Proposal: read the reorganized draft before approving its outline

## Why

A manuscript is rewritten from an outline approved as a whole. An author with a long outline would rather read
the rewritten pages, and the commands allowed no copy before the approval, so a preview was made by hand outside
the plugin, without its checks (issue 134).

## Decided by the maintainer (2026-12-25)

- The command makes the preview, with `--preview`.
- The skill carries the author's changes back to the outline one at a time.
- Accepting a preview is not an approval of the outline.

## What Changes

- `write prepare --rewrite --preview`, the list of propositions that are not in the preview from `write check`,
  and a `write commit` that refuses a preview.
- A part "Preview" in `prop-reorganize`.

## Impact

- Affected specs: `write`, `article-construction`. 0.9.0 is not released: until then the skill says that it
  cannot make a preview.
- The rewrite itself, its gate and its commit are as they were.
