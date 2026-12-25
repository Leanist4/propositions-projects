# Proposal: the rule questions of flow and propositions that were left open

## Why

Readers of earlier rounds found places where two texts agree but leave a choice open (#179), content of version 1
that is to be settled before the first reading while two skills send the author to the reading (#202), and no rule
for a flow written before the present format (#178). The author decided each as the issue's list of recommendations
proposed.

## What Changes

- Words that both settle and ask (#179, points 1 to 5): one rule in `docs/FLOW.md`. The settlement is always
  recorded in the current version; the request takes the branch it would take alone; whether it is owed is read from
  entries and tags; the entry quotes the whole sentence; it is written once no other entry is known to hold it.
- `flow:flow-approve` speaks of a point as of a position, gives its reason for leaving out the values and the list,
  and two Example rows stand under scenarios whose condition they meet (6, 8, 9, 19).
- "The tree is in place" has a test in the text of `propositions:prop-annotate`: `validate-structure.py --partial`
  exits with 0 and `structure-metrics.py` counts no `pending` head (10). One term is used (11), the count of 100 says
  what it counts (12), and the test of `docs/SCHEMA.md` finds a nested `retired` key (13).
- The rules for the section of `CHANGELOG.md` stand before the tag in the release procedure (14), and a release has
  one section (15).
- A finding of severity `HIGH` is answered at a position or a point by one sentence (16); one of two items for a
  position can be kept (17); an entry written in one step is excepted from the end of the run (18).
- Version 1 with content not yet settled names `flow:flow-revise` as the next step; the author's word alone can settle
  it; `author to decide` leaves the source line when it is decided (#202).
- A flow in an earlier format is a base text for `flow:flow-draft` and is not converted (#178).

## Not in this change

- The refusal of a `pending` head by `structure-batch.py split --moves-only` (10). The repository takes no new code in
  Python, so it waits for the port of that script to Swift. Until then the text of the skill is the rule.
- A run of the skills on a complete flow with an appendix (#178, point 8).

## Impact

- Affected specs: `flow-file`, `flow-skills`, `article-construction`, `plugin-release-flow`.
- Affected text: the format document, four skills and the README of the `flow` plugin, `prop-annotate`,
  `docs/RELEASE-FLOW.md`. No code changes, and no version changes.
