# The rewriting method

How a reader stumble is rewritten, shared by `propositions:prop-clarify` (the passage the author
points at) and `propositions:prop-fix` (the stumbles of a readability sweep that the author asks
it to fix). The skill that rewrites a stumble has also read `reader-stumbles.md` of this directory:
the categories, and the fix of each, are there. § Where an added sentence goes stands on its own:
`propositions:prop-fix` uses it for paragraphs of one sentence, and `propositions:prop-write` for
the paragraph it writes. Below, "this skill" is the skill that reads this file.

## Procedure

Work one stumble at a time — do not batch a dozen edits into one pass. Each
fix is small and independently verifiable, and the user is reviewing.

1. **Diagnose out loud.** Name the category and the exact missing link. The user
   learns the pattern and can confirm you've read their intent.
2. **Explain the mathematics first, in chat.** Before touching the manuscript,
   make sure *you* (and the user) actually understand the object. A rewrite built
   on a shaky understanding will be wrong-but-fluent, the worst outcome. If you
   are not sure a claim is true, verify it (derive it, check the sign/direction,
   look up the source) before writing it. Never fluently assert what you have not
   checked.
3. **Rewrite to anchor.** Supply the missing bridge / move the definition / give
   the why / use the standard term. Keep the author's voice. A sentence that is added goes where
   § Where an added sentence goes says.
4. **Verify — and remember that a clean compile is not proof.** If it's LaTeX,
   compile (build → bib → build → build) and confirm 0 undefined refs, 0 errors,
   and that the intended text rendered (spot-check with a PDF-to-text pass).
   That checks what you *added*. It does not check what silently *disappeared*.
   Anything touching the preamble — a package, a font, an encoding — can delete
   content while reporting success: loading `fontspec` into a document whose math
   relies on legacy encodings makes bold Greek capitals resolve against a Unicode
   text font, which drops them. The log says only `Missing character: ^^C`, the
   build exits 0, and 28 symbols are gone from the PDF. So when you touch the
   preamble, **diff the rendered output**: extract the text of the new and old
   PDFs and compare counts for the glyphs the document depends on. A rewrite that
   doesn't compile is not done; a preamble change that wasn't diffed isn't
   verified.
5. **Confirm the connection actually lands.** Re-read the rewritten passage as a
   cold reader: is the named thing now reachable? If not, the bridge is still
   missing.

## Where an added sentence goes

An added sentence goes into a paragraph that is already there. A paragraph of one sentence is
written, or left, only with a reason. Try these places in this order and take the first that fits:

1. the paragraph before or after it, when that paragraph speaks of the same matter;
2. when the sentence explains a definition or a result, the paragraph that leads to that definition
   or result. Read that paragraph again with the sentence in it: it must not name anything that is
   defined only later;
3. neither fits: a paragraph of its own. Write the reason in the report, in one sentence that says
   why the paragraphs of 1 and 2 do not take it.

This is a preference of the author and not a rule for every manuscript (issue #219). It does not
hold for a manuscript whose `article.json` says `"single_sentence_paragraphs": false`. That file is
beside the ledger or in the outline directory (`docs/OUTLINE.md` of this plugin, "article.json"); a
manuscript without one keeps the preference.

Four cases are not paragraphs of one sentence, and these four only: the statement of a
theorem-like environment, an item of a list, the caption of a figure or a table, and a sentence
followed by a display with more text after the display.

## Voice and honesty (reference, don't reinvent)

This skill governs *what to fix*, not house-style. For the writing voice —
plain prose, no em-dash asides, no "顯然"/"clearly", no AI-cliché — defer to the
author's own style guide (`colleague-che-cheng-math` and
`colleague-che-cheng-academic`). For higher-level structural rules like
theorem-vs-remark altitude placement, defer to `che-axiom-systems`
`mathematical-writing`. Do not duplicate those here; this skill is the *process*
of closing reader-stumbles.

Two honesty rules are load-bearing enough to restate:
- **Never assert what you haven't verified.** Fluent-but-wrong is worse than a
  visible gap. Check the math, then write it.
- **Concede the weaker sufficient condition.** When a specific choice isn't
  strictly necessary, say what *is* necessary, then motivate the choice. This is
  what makes the writing survive a hostile reader.

## Examples

**Example 1 — unanchored result → connect to the familiar form**
Input: "…gives the update θ_{k+1} = θ_k + α_k (JᵀWJ)⁻¹JᵀW g, which is the
Gauss–Newton step."
Output: "…gives the update θ_{k+1} = θ_k + α_k δ, that is, θ_{k+1} = θ_k +
α_k (JᵀWJ)⁻¹JᵀW g, the weighted Gauss–Newton step: ordinary Gauss–Newton with
the weight W inserted, the unweighted case being W = I."

**Example 2 — asserted claim → honest reason**
Input: "The ridge vanishes as n grows, so the first-order asymptotics are
unchanged."
Output: "Any vanishing rate sends the weight to its target and leaves the
first-order asymptotics unchanged; the order n^{-1/2} is chosen because it
matches the O_p(n^{-1/2}) sampling error of the weight, so the ridge stays the
size of the noise it regularizes."

**Example 3 — notation collision**
Input: update written with index k; family called "K-step method"; relation
never stated.
Output: add "Running the update for k = 0,…,K−1 from the starting point gives
the K-step estimate θ_K."
