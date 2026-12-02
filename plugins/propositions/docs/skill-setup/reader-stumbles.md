# The nine reader stumbles

The categories of what stalls a reader, which three skills share. The readability sweep of
`propositions:prop-proofread` lists the stumbles of a section by these categories and rewrites
nothing. `propositions:prop-clarify` diagnoses the passage the author points at by them, and
`propositions:prop-fix` uses them for the stumbles of a sweep that the author asks it to fix.
Each category ends with its fix; only those two skills, which rewrite, apply it, by
`rewriting-method.md` of this directory.

## The reader-stumble taxonomy

Diagnose which of these is happening. Most stumbles are the first one.

### 1. Unanchored name or term (the missing bridge — the big one)

A symbol, object, or term of art is used without connecting it to its concrete
form or meaning. The tell: the reader can define the word but can't see *which
concrete thing in front of them it refers to*.

- An increment `δ` is solved for, then the update is written out in full — the
  reader can't see the big expression *is* `α·δ`. → Write `θ⁺ = θ + α δ`, then
  the expanded form: "that is, [full expression]".
- "which is the Gauss–Newton step" — named but not tied to the form the reader
  knows. → "the weighted Gauss–Newton step: ordinary Gauss–Newton with the
  weight `W` inserted; the unweighted case is `W = I`."
- "equivalently Fisher scoring" — asserted, not shown. → give the reason
  (e.g. the Hessian splits into `JᵀWJ` plus a term that vanishes in expectation).
- A term of art ("Armijo step", "ADF weight") dropped with no grounding. → say
  what it *is* in one clause (a backtracking-chosen step length; the empirical
  fourth-moment covariance) and, where possible, name whose result it is.

**Fix:** add the one clause/formula that connects the name to its concrete
referent. Prefer showing the reduction to a familiar special case.

### 2. Definition away from first use

A symbol is defined pages before (or after) it is first used, so the reader
either forgets it or meets it undefined. The tell: you scan back/forward to find
where something was defined.

**Fix:** move each definition to where the symbol is first used. A symbol used
only in §3 should be defined in §3, not parked next to unrelated definitions in
§2.

### 3. Claim asserted without its reason — and the honest-boundary trap

A design choice or equivalence is stated as fact with no "why". The subtle
failure mode: over-claiming that a *specific* choice is *necessary* when a weaker
condition actually suffices. A sharp reader (or reviewer) will object "but any X
would do — why this one?".

**Fix:** give the reason, and be honest about the boundary. If any vanishing
rate preserves the first-order law, *say so*, then justify the specific rate on
its real grounds (e.g. it matches the sampling noise it regularizes).
Volunteering the weaker sufficient condition and then motivating the choice is
more convincing than hiding it — it disarms the objection instead of inviting it.

### 4. Colliding or overloaded notation

The same letter (up to case) carries two meanings, or two things look alike. The
classic: lowercase `k` as an iteration index and uppercase `K` as a count/family
parameter, with the relation never stated. The tell: the reader conflates them.

**Fix:** state the relation explicitly ("iterate `k = 0,…,K−1` to get the K-step
estimate `θ_K`"). If it stays confusing, rename one symbol.

A quieter variant is an **accent that has gone stale**. Accents carry meaning —
tilde for a √n-consistent preliminary, hat for the refined estimator — so when
the framing changes they need re-auditing. If a reframing promotes the
preliminary from scaffolding to a full member of the family, its tilde now tells
the reader something false. And if one accent is carrying two distinctions at
once (preliminary-versus-refined *and* numerical-output-versus-exact-minimizer),
one of them has to give: keep the accent for the distinction that still earns it,
and let a subscript or superscript carry the other.

### 5. Non-standard terminology

A home-grown phrase where a term of art exists. It reads as understandable but
slightly off, and it fails to plug the passage into the literature the reader
knows. Example: "first-order law" where the field says "first-order equivalent".

**Fix:** use the standard term. Bonus: the term of art often *names a whole
theory* (e.g. "first-order equivalent" invokes one-step-estimator theory), so
the reader places your result for free.

### 6. Un-signposted transition

A new sentence silently assumes the reader carried a result forward. The tell:
"wait, where did this come from?".

**Fix:** one signpost sentence naming the carried thing ("This increment `δ` is
the search direction. Stepping along it gives …").

### 7. Unexpanded abbreviation or unexplained operator

An initialism or operator is used before — or without ever — being expanded:
`PF(0.50)`, `GMM`, `vech`. Unlike category 1 this one is mechanical: list every
capitalised initialism and every custom operator in the document and ask where
each is introduced.

The tell you cannot rely on is your own familiarity. `vech` is invisible to
anyone who works with covariance structures and opaque to everyone else, and it
is often load-bearing: `q = p(p+1)/2` is *the number of entries `vech` returns*,
so a reader who does not know the operator cannot see where `q` came from.

**Fix:** expand at first use, then delete any later duplicate definition. Put the
words before the short form, not after — "the conventional single-start
principal-factor ADF, written PF(0.50)–ADF", not "PF(0.50)–ADF … started from a
principal-factor solution".

### 8. Prose that misdescribes the implementation

The passage documents what the code does, and documents it wrongly. Example: text
saying a comparator starts from "initial communalities at 0.50" when the
implementation sets initial *uniquenesses* to 0.50 times the observed variances.
The two coincide at 0.50 and diverge everywhere else, so the error is invisible
until someone opens the code.

This is the one class you cannot diagnose from the prose. When a passage
documents an implementation — a design grid, an algorithm's constants, a
comparator's definition, a random-number scheme — **read the code**; do not
reason about what the description probably meant.

**Fix:** say what the code does, in the code's own terms.

### 9. Attribution the cited work itself contradicts

"X's algorithm", "the criterion derived by X" — an eponym or credit the cited
source does not support. This is a precision failure, not only a discourtesy, and
it is at its worst when the misattributed person is the reader.

**Fix:** read what the cited paper says about its own contribution. Authors are
usually explicit ("a novel estimator was developed in the early 2000s by …", "we
show that …"), and their own bibliography is the authoritative source for the
metadata of the earlier work — better than reconstructing it from memory, which
is how invented titles and affiliations get in. Credit each layer separately: who
introduced the object, who proved the property, who supplied the form actually
being used.
