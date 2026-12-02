---
name: prop-clarify
description: >-
  This passage is hard to read; rewrite it. For one passage the author points at in math/stats
  writing, from one confusing sentence up to a derivation, name the specific stall (unanchored
  term, definition-away-from-use, claim-without-reason, notation clash, non-standard terminology)
  and rewrite the passage self-contained, in one request. Trigger when the reader stalls on a
  technical passage: unclear / abrupt / "太突兀" / "看不懂" / "怎麼來的" / "這是正式說法嗎" /
  "難連結", "hard to read", "整理 / tidy this derivation", "organize this passage", or "is this the
  same as <standard result>". Needs no ledger. Reach for it even for a single sentence, over an ad-hoc inline
  rewrite. Not for listing where a reader stalls across a whole section without rewriting (the
  readability sweep of /propositions:prop-proofread), fixing the stumbles such a sweep listed
  (/propositions:prop-fix), per-proposition correctness (/propositions:prop-proofread), or how
  sentences connect or what each one does in its paragraph (/propositions:prop-structure).
---

# Clarify — this passage is hard to read; rewrite it

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/reader-stumbles.md` (the nine reader
stumbles, and the fix of each) and `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/rewriting-method.md`
(the procedure, voice and honesty, and examples). When either cannot be read, stop and name the
file that is missing; do not rebuild its text.

It needs no ledger: it works on the passage the author points at, in any state of the
manuscript.

## The one idea

Almost every "I can't follow this" in a derivation has the same root cause: **a
named or asserted thing is not connected to its concrete referent or its
reason.** The reader meets a symbol, a term of art, or a claim, and is silently
expected to supply the missing link. When they can't, they stall.

So the whole job is: **find the missing links and supply them — one at a time.**
You are simultaneously a *reader-stumble detector* (read as someone meeting this
cold, and notice where you'd stop) and a *bridge-builder* (write the one
sentence or formula that connects the named thing to what it actually is).

This is not grammar or style copy-editing. A passage can be grammatically
perfect and still unreadable because the connective tissue is missing.

## When you're invoked

- **Reactive** (most common): the user quotes a passage and signals a stumble —
  "看不懂", "太突兀", "怎麼來的", "這是正式說法嗎", "難連結", "這跟 X 一樣嗎".
  Fix *that* passage.
- **Tidy**: "整理 this derivation" — the passage is rewritten as § Organize last, not
  first says.

The deliverable is a diagnosis the user can see, plus a rewrite that removes the stumble.
Sweeping a whole section for stumbles is the readability sweep of `propositions:prop-proofread`,
which lists them and rewrites nothing; fixing the stumbles it lists is `propositions:prop-fix`.

## Relationship to the other propositions skills

This plugin audits a manuscript along several axes; this skill owns *readability*.
Don't confuse it with its siblings — they answer different questions:

| Skill | Question it answers | Driven by |
|-------|--------------------|-----------|
| `prop-extract` / `prop-validate` | Are the claims extracted atomically, with a valid dependency DAG? | JSONL + R1-R13 |
| `prop-proofread` | Is each proposition true, faithful, correctly typed, and supported by what it rests on? | JSONL, per-prop — L1-L5 (derivation) or E1-E10 (empirical) |
| `prop-audit` | Do main.tex / jsonl / code / bib stay consistent with each other? | cross-artifact R1-R4 |
| **`prop-clarify`** (this) | **Can a human reader follow the prose?** | **free-form, no JSONL needed** |

The practical tell: if the complaint is "this is *wrong* / inconsistent / a
citation is off", that's `prop-proofread` / `prop-audit`. If the complaint is
"this is *right* but I can't follow it", that's this skill. prop-clarify is
lightweight — it works on a pasted paragraph with no side-file, so it's the tool
for a quick "why is this hard to read" pass, not a full per-proposition walk.

## Diagnose and rewrite

Diagnose the stumble by the categories of `reader-stumbles.md`, then rewrite it by § Procedure
of `rewriting-method.md`, one stumble at a time, keeping to its § Voice and honesty; its
§ Examples show the result.

## Organize last, not first

When asked to "整理" / tidy a long passage, fix the *connective tissue first*
(the bridges above), and only then split into paragraphs. Reason: paragraph
breaks on top of a still-jumpy argument just cut one wall of text into several
smaller walls. Once every named thing is anchored, breaking into one-idea
paragraphs is the finishing move, not the fix.
