## ADDED Requirements

### Requirement: Reorganize mode shows a preview before the approval

The `propositions:prop-reorganize` skill SHALL make a preview of the reorganized manuscript when the author asks to read it before approving the outline, through `propositions write prepare --rewrite --preview`, and SHALL say that nothing was written and that the outline still waits for its approval. It SHALL show the propositions that `write check` lists as not in the preview word for word, each with the reason. It SHALL keep a copy of the staged files as `prepare` made them and one of the text it showed. It SHALL bring the author's changes back to the outline one at a time with `propositions:prop-outline-revise`, telling the author of each change whether it changes a record or is wording only, and SHALL NOT derive the outline anew from the preview. After a change of the outline a preview shown again SHALL be a new one, in a staging directory of its own, that takes over the text of the earlier one, because `write check` reports an outline that changed after `prepare`. Accepting a preview SHALL NOT count as an approval of the outline. After the approval, the rewrite takes over the preview's text for every record that did not change since. Before it does, the skill SHALL compare the files of the rewrite with those the preview was made from, so that what the author changed in the manuscript in between is kept.

No executable check: the mode is instructions that a model follows; the commands it runs are tested under the capability `write`.

#### Scenario: The author edits the preview

- **WHEN** the author moves a paragraph in the preview and rewords a sentence of another
- **THEN** the skill proposes the move as a change of the outline and makes it when the author agrees, keeps the wording for the rewrite, and asks for the approval of the outline before anything is written
