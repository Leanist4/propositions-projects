# Article obligations

`catalog/obligations.yaml` states, one entry at a time, what a manuscript's
ledger and sidecars have to get right and what the article owes its reader. For
each entry it names the check that verifies it. This document explains how to
read the table and what it means for an article to be **sound**.

`propositions obligations`, a command of the Swift package at the root of the
repository, computes the outcomes: which entries an article keeps, and whether
it is sound. It is in the source of the binary 0.9.0, which is not released, so
no skill calls it yet. [Computing the outcomes](#computing-the-outcomes) says
how to run it and what its rules are. The rules in full are in the
specification `obligation-outcomes`, where tests hold them (issue #71). This
document holds the definitions those rules have to keep, so that "sound" means
the same thing wherever it is used.

The table is the only list of entries. This document does not repeat it: it
quotes two entries as examples and no more.

## An entry

| Key | Present | Meaning |
|---|---|---|
| `id` | always | `<prefix>.<name>`, unique. The prefix is `index` for a precondition and the group for an obligation |
| `class` | always | `precondition` or `obligation` — see [Two classes](#two-classes) |
| `group` | obligations only | One of the eight groups — see [Eight groups](#eight-groups) |
| `unit` | always | What the entry is decided for: `proposition` or `article` |
| `applies` | optional | Which units the entry applies to — see [Applicability](#applicability) |
| `criterion` | always | One line saying what has to hold. The definition of the check stays in the check's own document |
| `check` | always | `gap`, or the id of an implemented check — see [Checks](#checks) |
| `owner` | gaps only | The number of the issue that will supply the check |
| `verified_by` | always | `[mechanical]`, or the verification methods the entry needs, all of them |
| `on_warning` | mechanical entries only | `judge` or `info` — see [Mechanical entries](#mechanical-entries) |
| `external_source` | entries that need one | `true` when the check has to consult a source outside the manuscript's repository — see [Gaps](#gaps) |

```yaml
- id: dependence.cites-backward
  class: obligation
  group: dependence
  unit: proposition
  applies:
    cites: [present]
  criterion: "Every proposition this one cites comes earlier in reading order, or the forward reference is a roadmap or a promissory note, or is made in the abstract."
  check: order:cites
  verified_by: [mechanical]
  on_warning: judge
```

This entry is an obligation of the group `dependence`. It is decided for each
proposition that cites at least one other. Its check is `order:cites`, which
warns about every citation of a proposition that comes later in reading order.
The check is mechanical, and a warning from it has to be judged before the
entry passes: a roadmap and a promissory note may point forward, and so may the
abstract, which states results before the article gives them. A version of the
command after 0.8.1, which is not released yet, lists these three apart from the
warnings when it can tell them from the rest:

- The abstract: the forward citations made by its propositions, when the section
  list of `structure.json` can be read (`section_role`, under
  [Applicability](#applicability)). The command takes that file from the ledger's
  directory, or from `--structure`. It takes the abstract from that list alone, so
  after a change of the ledger these lines are only as right as `structure.json`:
  run its validator first, and judge them again when it reports S1.
- A roadmap and a promissory note: the forward citations of a sentence that opens
  a `plan` or an `announcement`, when the command is given the discourse sidecar
  (`--discourse`), which no skill passes yet.

Without a section list that can be read, the command does not know the abstract,
and a forward citation made there is a warning like any other. The one exception
is a sentence of the abstract that opens a `plan` or an `announcement` in the
sidecar given with `--discourse`: its citation is listed with those of a roadmap.
A discourse sidecar that passes check S5 has no such sentence.

### Units

A unit is what an entry is decided for.

- `proposition`: each proposition of the ledger that is not retired. A
  proposition is retired only when its `retired` key holds a block that is
  well formed by the ledger validator's test, so one whose `retired` key holds
  `null` or a malformed block is a unit.
- `article`: the manuscript as a whole, once.

A proposition is named by its id. Where a proposition has no `id` that is a
non-empty string, or two propositions that are not retired share one, the id
does not single out a unit, and such a unit is named by its line in the
ledger.

The precondition on retirements is decided for the article and covers every
`retired` key, also one that holds a malformed block: that entry is where a
malformed block is reported.

## Two classes

- A **precondition** is an entry whose failure is corrected in the ledger, a
  structure sidecar or the verification records. It asks whether those files
  are a faithful index of the manuscript.
- An **obligation** is an entry whose failure is corrected in the manuscript,
  or needs a decision by the author. It asks what the article owes its reader.

The class is written on each entry. It does not follow from which tool runs the
check: one check can cover both, and the table then holds one entry for each,
naming the same check. The structure validator's S5, for example, checks both
that the section and paragraph plans are well formed (a precondition) and that
the article states its thesis (an obligation). S5 sees only whether the
sidecar lists the propositions that carry the thesis, so an article without a
thesis and a sidecar that has not recorded it look the same to it.

The distinction matters when reading a result. "Every rule of the ledger
validator passes" says that the index is right. It says nothing yet about the
article.

Two preconditions decide which obligations are asked at all, and no script can
check them. The first is that the structure sidecars record what each
proposition does in the manuscript. The commitments a proposition opens and the
role of its section are annotations. A proposition whose hypothesis was never
annotated opens nothing, so the entries about commitments do not apply to it.
Until a reading has compared the annotations with the text (issue #66), the
outcomes of the obligations that apply by them are not to be trusted.

The second concerns the ledger itself: that its profile fits the manuscript. The
entries on numbers, samples and figures apply only in a ledger with the
empirical profile. The profile belongs to the whole ledger, and a verification
record is about one proposition, so the entry is decided for each proposition of
a ledger with the default profile: that it reports no number and no result from
the manuscript's own data (issue #70). The ledger fits when that holds for every
one of them. The other direction is not asked: an empirical ledger whose
manuscript reports no data leaves no number unread. Both readings are described in
[`READINGS.md`](READINGS.md).

For this rule the manuscript includes the repository's documents and analysis
code that the audit's code pass compares: a finding of that pass is corrected
there, which is why its two entries are obligations.

There is no third class. A finding that is reported for information only has an
entry of its own, in whichever class fits what would be corrected if someone
acted on it, and its warning rule says that it is information.

## Eight groups

Each obligation belongs to one group. A group protects one thing and answers to
at most one axiom of the `che-axiom-systems` plugin. The table names the axiom
and does not restate it.

| Group | Protects | Axiom |
|---|---|---|
| `dependence` | Every sentence depends only on what has already appeared | `academic-writing/A1_no_forward_dependence` |
| `motivation` | Every element arrives after the text before it has raised the question it answers | `academic-writing/A2_motivated_by_prefix` |
| `commitment` | Every commitment made to the reader is kept | not written yet |
| `support` | Every claim is carried by the grounds given for it | not written yet |
| `consistency` | No two statements of the article conflict | not written yet |
| `truth` | What the article says is true, and its numbers and citations can be traced to a source | not written yet |
| `placement` | Content sits in the section whose role fits it | not written yet |
| `completeness` | The manuscript holds nothing left unfinished | not written yet, and possibly none |

`motivation` is a property of the sequence rather than of one sentence: an example, a definition
or a result can be true, cited and backward-dependent and still arrive before the reader holds the
question it answers. It is a group of its own rather than part of `placement`, which is about the
section a piece of content belongs in, not about when it appears (#139). Its one entry covers
definitions, examples and results, and only the axiom's first half: that something earlier asks
for the element. It does not cover figures, tables, quotations or notation that is not a
definition, nor the axiom's second half (that the element, or the sentence just before it, names the
question it answers, or that it comes right after the sentence that raises it), so an entry that passes does not show that the group's principle holds. In
a default-profile ledger a result and a step of a derivation are both `claim`, and the claim type
cannot tell them apart, so the entry does not cover those results either: listing `claim` would
make every derived sentence answer to it, including the ones the axiom says are not elements. Its
check is a gap owned by #141, which is also where default-profile results are to be covered.

What exists today looks at the plan and not at the text: the seventh kind of the premise check of
an outline ("Not called for", `docs/OUTLINE.md`) reports a point that gives an example, a
definition or a result which nothing before it asks for. It is not a check of this entry. The
entry is about propositions of a written ledger, and a verdict on one is a record in
`verification.jsonl` that covers a check of this entry (`covers`, #62). No reading of the text makes
such records yet, so the entry stays a gap; the layer of the walk that judges it then
tells a stated result of a default-profile ledger from a step of a derivation by the theorem-like
environment it stands in (`containing_block`). The premise check gives its reasons for leaving out
notation, quotations, figures and tables, and the axiom's second half.

**The kinds a flow's reader reports.** `propositions:flow-reader` reads a flow, not a ledger, and
its findings fill no entry of this table either. Its eight kinds were compared with the groups here
(#142), so that a finding there and an obligation here mean the same thing where they use the same
words.

| Kind of `flow-reader` | Group | How they stand to each other |
|---|---|---|
| `FORWARD` | `dependence` | The same principle, on positions instead of propositions |
| `ORDER` | `motivation` | The same principle for an example, a definition or a result; `ORDER` also covers any other steps in the wrong order |
| `GAP` | `support` | A missing step is a claim whose grounds are not given; `support` also judges whether given grounds are enough |
| `OVERCLAIM` | `support` | The claim is stronger than its grounds |
| `CONTRA` | `consistency` | The same principle |
| `RETURN` | none | `placement` is about the section a piece of content belongs in, not about taking a closed topic up again |
| `REPEAT` | none | No group forbids saying a thing twice |
| `WORDING` | none | Readability is no obligation of this table |

A question that no earlier position raises is not a kind of its own there: the reader notes the
questions still open at the end, and reports an element that arrives too early as `ORDER`. An
element that no question ever asks for is therefore not reported from a flow, while the seventh
kind reports it from an outline. The groups `commitment`, `truth` and `completeness` have no kind:
the reader sees no commitments, sources or placeholders.

The table is checked whether or not `che-axiom-systems` is installed: the
criteria a check can act on live here, the principles live there.

## Applicability

`applies` maps a key to a list of allowed values. A proposition satisfies it
when, for every key present, its own value is in the list. An entry without
`applies` applies to every unit.

| Key | The proposition's value |
|---|---|
| `profile` | The profile of its ledger |
| `claim_type`, `evidence_class` | Its fields in the ledger |
| `cites` | `present` when its `cites` list is not empty, otherwise `absent`. An id in the list that names no proposition still makes it `present` |
| `opens` | It opens at least one commitment of a listed kind |
| `section_role` | The role of the section that contains it |

Keys combine with "and". There is no negation and no "or" between keys: a
criterion that needs "or" is split into two entries. An entry whose unit is
`article` uses `profile` only, and for the article `profile` is the profile of
the manuscript's ledger.

When the value a key needs cannot be read for a unit, the entry is `unverified`
for that unit, not `not_applicable`, unless another key whose value can be read
already rules the unit out.

A value is read from the ledger and the sidecars themselves. No run of a
validator is needed to read it, and a run that was not given a file, or that
stopped before it reported anything, changes nothing about what can be read.
A value can be read only under the conditions below. In every other case it
cannot be read, and a condition that cannot be established counts as not
holding.

The conditions use two terms.

- A proposition is **live** when its ledger entry carries no `retired` key.
  That is the structure validator's test. It is narrower than the test for a
  unit: a proposition whose `retired` key holds `null` or a malformed block is
  a unit and is not live.
- The ledger's ids are **usable** when three things hold: each line of the
  ledger is a JSON object, apart from a line that is empty or starts with `//`
  once the white space around it is removed; every proposition in the ledger,
  retired or not, has an `id` that is a non-empty string; and no two live
  propositions share an id. A line that holds the `id` key twice is read as
  the validators read it, with the last value. The sidecars refer to a
  proposition by its id. Two propositions that share an id
  leave the ids usable when at most one of them is live; a value that needs
  usable ids can then be read for the live one, and not for the other, which
  is not live.

| Key | Its value can be read when |
|---|---|
| `profile` | The ledger has no `_meta.json`, or its `_meta.json` is a JSON object without a `profile` key: the profile is then `default`. Or its `_meta.json` is a JSON object with a `profile` that the ledger validator accepts: the profile is then the one declared |
| `claim_type`, `evidence_class` | The field holds a value of its vocabulary for the ledger's profile. When the profile cannot be read, a value of the vocabulary of either profile can be read |
| `cites` | The field is absent, which reads as `absent`, or it holds a list |
| `opens` | All of these hold: the ledger's ids are usable; the proposition is live; the discourse sidecar exists and each of its lines that is not blank is a JSON object; exactly one of its records names the proposition; and that record has no `opens` key, or its `opens` is a list in which every item is an object whose `id` and `kind` the structure validator both accepts |
| `section_role` | All of these hold: the ledger's ids are usable; the proposition is live; `structure.json` can be parsed as a JSON object and carries the structure version that the structure validator reads; and its section list is usable |

Some cases that follow from the table, since they have been misread before:

- `profile`: the ledger validator rejects a `profile` key that holds `null`,
  a name that is not one of its profiles, and a profile declared under a
  schema version that does not allow one. In all three the profile cannot be
  read.
- `claim_type`, `evidence_class`: a field that is left out, one that holds
  `null` and a misspelled class cannot be read. A misspelled class is not a
  value outside the entry's list. The vocabularies are the ledger validator's,
  and the copy of `SCHEMA.md` pinned next to each ledger lists them. The
  evidence classes `measured`, `tested`, `descriptive`, `not_computable` and
  `external`, and the claim types `result` and `interpretation`, are values of
  the empirical profile only. Every value of the default profile is also a
  value of the empirical profile. From schema version 1.10 on, `SCHEMA.md`
  requires `claim_type`, and `evidence_class` unless the `claim_type` is
  `connective`, `reference`, `scope_qualifier` or `commentary`, which assert
  nothing. `propositions validate ledger` reports a proposition of such a
  ledger that leaves one out; the Python validator, which the skills run,
  reports none. Whatever the version is, a field that is left out cannot be
  read.
- `cites`: `null` and a string cannot be read. A proposition without the field
  cites nothing; whether it relies on something it does not declare is what
  the entry for the layer L3 asks.
- `opens`: the value is the kinds in the record's list. A record without
  `opens`, or with an empty list, opens nothing, and that is a value. A
  proposition with no record, or with two, has no value that can be read. The
  structure validator accepts an `id` of 1 to 64 lower-case letters, digits and
  hyphens that does not start with a hyphen, and a `kind` of its vocabulary; a
  list with one item it does not accept cannot be read.
  Whether the commitments are otherwise in order, for instance an id opened
  twice or a commitment opened inside the abstract, is asked by other entries
  and does not change what is read.
- `section_role`: the list and the ledger's order place a proposition in a
  section; a discourse record is not needed for that.

The section list is unusable exactly when one of these eleven holds. They are
the errors that the structure validator reports under S5 about the list
itself.

1. `sections` is not a non-empty list;
2. an item is not an object;
3. an item's `id` is not a non-empty string;
4. two items share an id;
5. an item's `heading` is not a string, or is empty or holds only white space;
6. an item's `role` is not a value of the vocabulary;
7. an item's `first_prop` is not the id of a live proposition;
8. an item with the role `abstract` is not the first item;
9. an item's `first_prop` does not come after the `first_prop` of the item
   before it in the ledger's order;
10. the ledger has no live proposition;
11. the first item's `first_prop` is not the first live proposition.

Nothing else that the structure validator reports under S5 makes the section
list unusable. There are four kinds: about the thesis, about a section's
`parent`, about a commitment opened inside the abstract, and about the
paragraph plan.

The relation of a record is not a key. The root of a paragraph has none, and
no entry's requirement differs by the relation of the other records except
that a `basis` edge needs a citation, which one entry asks of every
proposition.

The move and the paragraph type are not keys. The sidecars leave them optional,
so an entry keyed on one of them would treat an unannotated proposition as not
applicable. `opens` is optional too and is a key; that is why the table holds
the precondition on the sidecars described under [Two classes](#two-classes).

The empirical layers of the proofread skill apply with two keys:
`profile: [empirical]` and
`evidence_class: [measured, tested, descriptive, not_computable]`. Those four
classes mark a claim made about data. The skill says that its layers E1 to E8
do not apply to an `external` proposition, which has no artifact to re-run;
the table gives the entries for E9 and E10 the same limit. `not_computable`
is one of the four because it marks a quantity the data cannot produce, and
the entry for E2 is the one that fails it. Without the `profile` key, a
proposition of a ledger with the default profile that leaves `evidence_class`
out would be unverified under these entries instead of not applicable; without
the evidence classes, every proposition of an empirical ledger that has no
artifact would stay unverified.

A proposition of an empirical ledger that carries any other evidence class is
outside these entries, also when its text interprets data. That a proposition
which reports a number or a result from the manuscript's own data carries one
of the four is asked by a precondition of its own, decided for every
proposition of an empirical ledger. That precondition asks nothing of a
sentence that reports no number and no result from the manuscript's own data:
one that only reports another work's result, which is `external`, or one that
only interprets a result. A sentence that reports both a result of its own and
another work's is asked, because of its own result. A reading of its own decides
it ([`READINGS.md`](READINGS.md)): the layer L5 states a test for `derived` and for
`verified` and none for the four (issue #57).

Three points say what counts as reporting a result from the manuscript's own
data.

- To report a result is to present it as coming from the manuscript's data,
  whether or not the data can produce it. A quantity that cannot be computed
  from the dataset is reported in this sense, and `not_computable` is the
  class for it.
- The manuscript's own data includes the output of its own models and
  simulations.
- A number computed from the manuscript's own numbers, such as the difference
  of two means, is a number from its data.

The derivation layers are not limited by profile, so a proposition of an
empirical ledger that carries one of the four has to pass both walks.

Numbers are compared with artifacts only in a ledger with the empirical
profile. Whether a manuscript that reports data has that profile is the second
precondition described under [Two classes](#two-classes).

Some criteria concern only propositions with a feature that no key selects:
one assigned to a theorem-like block, one with a `basis` edge, one that cites a
figure, one whose text cites a work. Such an entry is not narrowed to those
propositions. It applies to every proposition that its `applies` admits, and
to every proposition when it has none. How a check reports a unit of which the
criterion asks nothing is in [`CHECK-REPORT.md`](CHECK-REPORT.md): it is listed as
examined with nothing to compare, apart from the units that the check skipped.

`unconstrained` at the end of the table lists every value of `claim_type`,
`evidence_class`, the commitment kinds and the section roles that no entry's
`applies` names, with the reason. A value is either named by an entry or listed
there, never both, so a value added to one of these four vocabularies cannot
go unnoticed. The profiles and the two values of `cites` are not accounted for
in this way.

## Checks

`check` is `gap` or the id of an implemented check. An id carries its source,
because two sources number their rules R1, R2, R3: `ledger:R2` (a cited id
resolves) and `audit:R2` (the citation audit) are different checks.

### The inventory

The inventory is closed. What its members have in common is that each reports
findings, or leaves records, about units under an id of its own.

| Ids | Reported by | Defined in |
|---|---|---|
| `ledger:R1`, `R1.5`, `R2`, `R3`, `R4`, `R7` to `R13` | `validate-propositions.py`; `propositions validate ledger` makes the same checks, in the source of the next binary | The copy of `SCHEMA.md` pinned next to each ledger |
| `ledger:profile` | `validate-propositions.py`, its check that a profile declared in `_meta.json` is one it accepts under the ledger's schema version. It reports nothing for a ledger that declares none | The same |
| `structure:S1` to `S9` | `validate-structure.py`; `propositions validate structure` makes the same checks, in the source of the next binary | `docs/STRUCTURE.md` |
| `records:V1` to `V6` | `validate-verification.py`; `propositions validate verification` makes the same checks, in the source of the next binary | `docs/VERIFICATION.md` |
| `records:not-refuted` | `propositions validate verification`, a command of the Swift package at the root of the repository, which reports each proposition on which the verdict of some method, by some reading, is `refuted` or `partial`. It is in the source of the binary 0.9.0, which is not released; where the pinned binary does not have it the check does not run, and the entry is unverified | `docs/VERIFICATION.md`, "Which verdict counts" |
| `coverage:text` | `check-extraction-coverage.py`; `propositions validate coverage` makes the same check, in the source of the next binary | The extract skill |
| `order:ledger` | The dry run of `propositions ledger-order` | The batched path of the annotate skill (`propositions:prop-annotate`) |
| `ledger:replaced-by` | `propositions revise check`, a command of the Swift package at the root of the repository, which reports each `retired.replaced_by` (schema v1.8) that does not name a live proposition, of the ledger or, for an item `{"ledger", "id"}` (v1.9), of the ledger it names | `docs/SCHEMA.md`, `retired` |
| `order:cites` | `propositions cite-order`, a command of the Swift package at the root of the repository, which warns about each citation of a proposition that comes later, except those it lists apart (see [An entry](#an-entry)). A plugin session fetches the binary on macOS; where the pinned binary is not there the check does not run, and the entry is unverified | The spec `citation-order` |
| `placement:hypothesis`, `placement:interpretation` | `propositions placement`, a command of the Swift package at the root of the repository, which reports a proposition of a discussion section that opens a hypothesis, and one of a method section whose claim type is `interpretation`. It is in the source of the binary 0.9.0, which is not released; where the pinned binary does not have it the check does not run, and the entry is unverified. In a ledger with the default profile no claim type says that a sentence interprets a result: the command lists the propositions of method sections as not checked, and an entry of their own names the reading `proofread:interpretation` | The spec `section-placement` |
| `placeholder:left` | `propositions placeholders`, a command of the Swift package at the root of the repository, which lists each `{PENDING: …}` in the files of the manuscript's input tree; a command that names a file it does not read makes the check incomplete. It is in the source of the binary 0.9.0, which is not released; where the pinned binary does not have it the check does not run, and the entry is unverified | The spec `placeholders` |
| `audit:R1`, `R2`, `R3` | `propositions audit symbols`, `propositions audit citations` and `audit-code-manuscript.py`, in that order; `propositions audit code` makes the check of the last, in the source of the next binary. `audit:R2` stands for both rules of the citation audit, which it labels R2 and R2-bis | `rules/manuscript-consistency-audit.md` |
| `proofread:L1` to `L5`, `proofread:E1` to `E7` | The per-proposition walk of the proofread skill | The proofread skill |
| `proofread:contradiction` | The reading of contradictions of the proofread skill, which leaves a verification record for each proposition, as the four below do. It starts from the groups that `propositions comparison-groups` lists, a command in the source of the binary 0.9.0, which is not released; where the pinned binary does not have it the reading is not made, and the entry is unverified | [`READINGS.md`](READINGS.md) |
| `proofread:structure`, `proofread:profile`, `proofread:data-class`, `proofread:interpretation` | The other readings of the proofread skill: the sidecars against the text, the manuscript's own data in a ledger of either profile, and a method section in a ledger with the default profile | The same |

### What is not in the inventory

- The fourth pass of the cross-artifact audit. It runs the ledger validator.
- The theorem-boundary audit. It compares what `ledger:R9` compares. It also
  reports environments it could not close and propositions whose block it
  could not resolve, which R9 passes over in silence; that difference belongs
  to issue #68.
- The dry run of the location refresh. It has no rule id of its own. It
  searches the manuscript for each proposition's text and reports every
  `location` that differs from where it finds the text, which is more than
  `ledger:R13`, the check on that field, reports. What R13 passes over in
  silence belongs to issue #68.
- The link catalog's currency check. Its subject is a file of this plugin, not
  a manuscript.
- The checks of the `tschema-check` plugin. They belong to another plugin.
- The stumble categories that `propositions:prop-clarify` and the readability
  sweep of `propositions:prop-proofread` use, the counts in the summary of
  `propositions:prop-annotate` and the states that `propositions:prop-status`
  reports. None of them leaves a
  finding or a record for a unit under an id.
- The `location` layer of the proofread walk. It is a spot-check of the field
  that `ledger:R13` checks, and the skill's layer table names R13 as its
  mechanical form.
- The warning of `validate-verification.py` that two methods disagree on a
  proposition. It has no rule id of its own, and what it reports is part of what
  `records:not-refuted` reports, which takes its place in the Swift command.
- That command's lines `stale`, `set-aside` and `same-model`. They say which
  records are about an earlier version, which propositions have a verdict against
  them that no longer counts for that reason and that nothing replaced, and which
  second reading is by the model of the first. They settle no entry by
  themselves: the outcome rules use them to say which records count.
- `propositions comparison-groups`. It lists what is worth reading for a
  contradiction and judges nothing; the check is the reading.
- The proofread layers E8, E9 and E10. The layer table of the proofread skill
  defines them, but its per-proposition walk does not list them, so a verdict
  does not show that they were read. Each has an entry that is a gap.

### Gaps

An entry whose `check` is `gap` states something that has to hold and that
nothing verifies yet. Its `owner` is the issue that will supply the check. The
change that implements the check adds its id to the inventory and replaces
`gap` in the entry, in the same change.

For a gap, `unit`, `verified_by` and `on_warning` say how the entry is expected
to be verified. They are provisional: the change that supplies the check sets
them to what the check does.

Four entries need a source outside the manuscript's repository: that the cited
works exist, that the support outside the paper can be found, that it says
what is taken from it, and that each work a proposition's text cites says what
the proposition takes from it. Each carries `external_source: true`. The mark
is a key of its own because it says where the check looks, not who decides:
two of the four are decided by a script and two by a reading. All four are
gaps today, owned by issue #50, and each keeps the mark when its check is
supplied.

The last of the four has no `applies`. The two entries on support outside the
paper apply by the evidence class `external`, which only the empirical profile
has; a proposition of a ledger with the default profile that relies on a
theorem of another paper has to be asked too. In an empirical ledger, an `external`
proposition whose text cites a work falls under the last entry and under the
one before it. Whether those two are merged is for issue #50 to decide when
it supplies the checks.

The two entries on support outside the paper are keyed on the evidence class
alone, without `profile`. A proposition of a ledger with the default profile
that leaves `evidence_class` out is therefore `unverified` under them and not
`not_applicable`, although no value of that ledger's vocabulary would make
them apply. The entries are left as the maintainer reviewed them; issue #50
settles their keys together with the question of merging.

## How an entry is verified

### Mechanical entries

`verified_by: [mechanical]` means that a script decides, whether the script is
in this plugin or looks something up in an external source.

A warning, in this document, is what a check reports about a unit without
reporting it as an error, whatever the script itself calls it: a warning, an
FYI, information. The level says how the script treats what it reports, not
whether the criterion is violated. Some checks only warn, and what they warn
of is that the criterion does not hold. The lines `ANNOUNCED` and `ABSTRACT` of
`order:cites` are no warnings: they list what the criterion allows.

`on_warning` records what the maintainer decided a warning does to the entry:

- `judge`: the unit cannot pass until someone has judged the warning.
- `info`: the warning is listed in a report. It neither keeps the unit from
  passing nor makes the entry fail for the unit.

`info` is the one setting that sets a warning aside without a judgment, so it
is allowed only on entries the maintainer has reviewed for it. There are four,
one for each of these warnings: a proposition that no other cites and whose
claim type the orphan check does not exempt (`ledger:R3`), crossing
arcs (`structure:S7`), a code symbol that the documents never mention
(`audit:R3`) and a bibliography entry that is never cited (`audit:R2`). Every
other mechanical entry says `judge`, including an entry whose check reports no
warning today: if the check starts to report one, the warning has to be
judged.

The criterion of each of the four states the condition that its warning
reports. A unit can therefore pass one of these entries while the criterion
does not hold for it. That is the maintainer's decision: the condition is
worth listing, and an article can be sound without it. The entry is in the
table so that the finding has a place there.

```yaml
- id: index.arcs-do-not-cross
  class: precondition
  unit: proposition
  criterion: "No two arcs of the proposition's paragraph, or of its section, cross."
  check: structure:S7
  verified_by: [mechanical]
  on_warning: info
```

`info` covers that one warning and nothing else that the check reports. Three
of the four checks are also named by entries that say `judge`, so the rule
that says which entry a finding counts for keeps the four warnings on the four
entries reviewed for them.

Which findings are errors and which are warnings, which entry a finding counts
for when several entries name its check, which unit it counts for, and what a
judgment does to the outcome are said under
[Computing the outcomes](#computing-the-outcomes).

### Entries verified by methods

Otherwise `verified_by` lists verification methods from
`docs/VERIFICATION.md`, and the entry needs every one of them. An entry that
lists `proofread` also lists `cross_model`: each proofread layer and reading is done by a
language model, and a judgment by a language model needs a second reading by
another model. A prover, a certificate, a computer-algebra system and a human
review are the methods of those names.

## The outcome of an entry for a unit

An entry has exactly one of four outcomes for a unit.

| Outcome | Meaning |
|---|---|
| `not_applicable` | The entry does not apply to the unit |
| `passed` | The entry applies to the unit and is settled in the unit's favour |
| `failed` | The entry applies to the unit and is settled against it |
| `unverified` | None of the other three is established |

What settles an entry in a unit's favour or against it, that is, what the
entry's check has to report or its verification records have to hold, is said
under [Computing the outcomes](#computing-the-outcomes).

### What the outcome rules have to keep

Seven points are fixed here. A change of the rules has to keep them.

1. `unverified` is what remains. Whenever none of the other three outcomes is
   established, the outcome is `unverified`.
2. `passed` needs the entry's check to have examined the unit. It is not
   proof that the criterion holds: a check can be weaker than the criterion it
   serves, and that difference is corrected in the check, not by rewording the
   criterion to follow the code.
3. `failed` needs a finding of the entry's check, or a record of one of its
   methods, that stands against the unit. Where there is none, the outcome is
   not `failed`.
4. Under `on_warning: info`, the warning that the entry was reviewed for is no
   reason against `passed` and no reason for `failed`.
5. Under `on_warning: judge`, a warning that nobody has judged keeps the unit
   from `passed`.
6. A `supported` record counts only for the checks that its reading
   performed.
7. With the released tools no outcome is `passed`.
   [Why nothing passes yet](#why-nothing-passes-yet) gives the reason.

### What the table decides by itself

Three outcomes follow from the table and from the manuscript's ledger and
sidecars, without the output of any check. The first rule that fits decides.

1. A value that `applies` needs can be read for the unit and is not in the
   entry's list: `not_applicable`.
2. A value that `applies` needs cannot be read for the unit: `unverified`.
3. `check` is `gap`: `unverified`.

Rule 2 follows from the definitions. When the value cannot be read, whether
the entry applies to the unit is not established, so none of the other three
outcomes is. That holds also when a check printed something about the unit.
The ledger validator, for example, reports every character of a `cites` that
is a string as an id that does not resolve; the entry on resolving ids is
still `unverified` for that proposition.

For every other entry and unit, the outcome is `passed`, `failed` or
`unverified`, and the rules of the next section decide which.

## Computing the outcomes

`propositions obligations` runs no check. It reads the table, the reports that
the checks wrote, the verification records, and the ledger with its sidecars,
and gives each entry one outcome for each of its units. It writes nothing.

### The runs that are needed

Run each check with `--report`, then the command, all from one directory: a
report names its files by the paths that the check was given. Until the binary
is released, `propositions` is the one that `swift run` builds from the source.

```bash
D=manuscript/propositions; T=manuscript/main.tex; R=reports; mkdir -p "$R"
propositions validate ledger --jsonl $D/main.jsonl --meta $D/_meta.json --tex $T --report $R/ledger.json
propositions validate structure --jsonl $D/main.jsonl --vocabulary "$PLUGIN/catalog/vocabulary.yaml" --report $R/structure.json
propositions validate verification --records $D/verification.jsonl --ledger $D/main.jsonl --report $R/records.json
propositions validate coverage --tex $T --lines <first>-<last> --jsonl $D/main.jsonl --report $R/coverage.json
propositions ledger-order --jsonl $D/main.jsonl --tex $T --report $R/order.json
propositions cite-order --jsonl $D/main.jsonl --tex $T --discourse $D/discourse.jsonl --report $R/cites.json
propositions placement --jsonl $D/main.jsonl --report $R/placement.json
propositions placeholders --tex $T --report $R/placeholders.json
propositions audit symbols --manuscript-root manuscript --report $R/symbols.json
propositions audit citations --manuscript-root manuscript --report $R/citations.json
propositions audit code --manuscript-root manuscript --code-root code --report $R/code.json
propositions revise check --jsonl $D/main.jsonl --report $R/replaced.json

propositions obligations --jsonl $D/main.jsonl --tex $T --code-root code \
  --table "$PLUGIN/catalog/obligations.yaml" --report $R/*.json
```

`$PLUGIN` is the directory of this plugin. The coverage check reads one file at
a time: a manuscript with several files needs one run for each, and a run on an
included file needs `--main $T` too, because the locations in the ledger are
written from the directory of the main file. The lines
between `\begin{document}` and `\end{document}`, and every line of an included
file, have to be in a run.

It prints the reports that do not count, each entry that is failed or
unverified with its units and the reasons, how many outcomes there are of each
kind, and whether the article is sound. `--json` prints every outcome of every
unit. The exit code is 0 when the article is sound, 1 when it is not, and 2 when
the outcomes cannot be computed, because a file cannot be read or the table or a
report is not in its form.

### When a report counts

A report counts when all of these hold. One that does not is listed with the
reason, and its rules decide nothing.

- Every file that it judged is as it was: the digest in the report is that of
  the file now. The date of a file does not matter.
- The version of the tool that wrote it is the one that reads it. After an
  update the checks have to be run again: a rule may ask for more now.
- It judged the files of this article and not copies of them: the ledger, and what
  else the command needs of the manuscript, the sidecars, the records and
  `_meta.json`. A copy with the same bytes can have another bibliography or other
  artifacts beside it. A run of
  the ledger validator without `--meta` skips the rules on the vocabularies, so
  it does not count when the ledger has that file.
- Its `mode` asks for no less than the rules do. A run of the structure
  validator with `--partial` does not count, nor does a run of the coverage check
  on an included file without `--main`.
- For the code pass, the scripts and the documents are those that are there now.
  `--code-root` says where the scripts are.

A unit is checked when a report that counts has it under `examined` or
`nothing_to_compare`; under the second only when the rule's `scope` names nothing
that was not read. While a command such as `\subfile` or `\import` brings in a
file that the checks do not read, the entries on uncovered text and on sections
without a proposition stay `unverified`. One under `skipped`, one that no list has, and every unit
of a rule that did not run are not.

### What a finding does

- An **error** fails the entry for the unit.
- A **warning** under `judge` leaves the unit `unverified` until someone has
  judged it. A judgment that the check is right fails the entry, and one that
  the criterion holds all the same sets the warning aside. This is so for the
  checks that only warn, too: what they warn of can be that the criterion does
  not hold, but no one has said so yet.
- The warning that an `info` entry was reviewed for is listed under that entry
  and changes nothing.
- What a check lists because the criterion allows it is no warning: a forward
  citation that the sentence announces or that the abstract makes, the text of a
  retired proposition that is gone, and a claim type that need not be cited.

The severity in the report decides which of these it is, with two exceptions.
The coverage check calls each uncovered run an error, and a finished ledger has
some, such as the bibliography: a run has to be judged. A verdict that stands
against a proposition is a warning of `records:not-refuted`, and fails the entry:
it is a judgment already. A later record that names it in `supersedes` replaces
it.

A judgment is a record with `judges` (`docs/VERIFICATION.md`). One against the
unit counts as other unfavourable records do. One in its favour counts when its
`inputs` name the proposition and what else was read, when none of them has
changed, and when it is by a person, or by a `proofread` and a `cross_model`
record of two different models. For a finding on anything but a proposition, at
least one of the inputs is a file, and each file of the article that the finding
names is among them.

A judgment against the unit that is about an earlier version fails nothing, and
the warning is not set aside until it is answered: by a judgment of the same
method that lists everything the earlier one lists, or that names it in
`supersedes`.

### Which entry and which unit

A finding counts for the entries that name its check. Where several do, the kind
of the finding tells them apart: a cycle from an uncited proposition, a `setup`
from the other commitments, the thesis from the plans and from what the abstract
opens, a label in a citation from a key without an entry, a name that the code
lacks from one that the documents do not mention. A text that is missing under a
malformed `retired` block counts for both entries of `ledger:R1`. A finding of a
kind that no entry is written for counts for all entries of the check, and never
as information. So does one that says that a file was not read or that no name
was taken from it.

Under an entry for the article, every finding counts for the article. Under one
for propositions, a finding counts for the proposition it is on. One on something
else, such as a retired proposition or a record that belongs to none, counts for
the article, which is then one unit more of that entry. Where it cannot be read
whether the entry applies to a proposition, a finding on it is listed there and
the outcome stays `unverified`.

### What a reading does

Under an entry that lists methods, the verdicts count by the rule in
`docs/VERIFICATION.md`, "Which verdict counts", and only those of a reading whose
`covers` holds the entry's check.

- `failed`: a verdict of one of the methods is `refuted` or `partial`. A verdict
  is one on all that its reading covers, so it fails each of those entries.
- `passed`: each of the methods has a `supported` record that shows the version it
  read and that this is the present one, and the `cross_model` record is by
  another model than the `proofread` record; both name their model. Both name among
  their `inputs` what the check compares the proposition with, since a change of it
  would go unseen otherwise: for `proofread:L4` each cited proposition, for the
  empirical layers at least one artifact and every file that the proposition's
  `artifacts` name, and for the readings of [`READINGS.md`](READINGS.md) every file
  of the manuscript and what the table below lists.
- `unverified`: everything else. A verdict against the proposition that is about an
  earlier version is part of it. It fails nothing, and the entry does not pass
  until a later record of the same method and the same `covers` lists everything it
  lists, each as it is now, or names it in `supersedes`. The validator prints such a
  verdict as `set-aside`, and the entry on verdicts is `unverified` for the
  proposition too.

| Check | Named among the `inputs`, besides the proposition and the manuscript |
|---|---|
| `proofread:contradiction` | Each proposition that is in a comparison group with it |
| `proofread:structure` | The structure file and the discourse file |
| `proofread:profile` | `_meta.json`, when the ledger has one |
| `proofread:data-class` | Nothing more |
| `proofread:interpretation` | The structure file, which gives the section its role |

The command forms the comparison groups itself, from the ledger as it is now and
without a limit on their size; no report of `propositions comparison-groups` is
needed. A proposition that was added to a group after the reading is therefore
missing in the record, and the entry is `unverified` until the group is read again.
So is a proposition that is in no group, or that has a field the groups are formed
from and that cannot be read: nothing says what it was compared with. One that
asserts nothing needs no comparison.

### Why nothing passes yet

An entry is settled in a unit's favour only by a check that examined the unit
(point 2), or by readings that say what they covered and read (point 6). No
released tool shows either.

- **Mechanical checks.** What a check prints names a unit that has a finding or
  that it sets aside, and not the units it examined. A line that says a
  rule passed, a count, and a header that names an input file do not say it
  either: the ledger validator prints a pass line for R9 and for R13 while it
  passes over propositions in silence, the coverage check reads only the line
  range it is given, and the structure validator relaxes several rules when
  run with `--partial`. Reading the scripts turned up several hundred paths on
  which a check leaves a unit unexamined without saying so. With the option
  `--report` a check says it (issue #68, which takes in issue #63 on R9): for
  each rule, the units it examined, those that gave it nothing to compare and
  those it skipped, the mode it ran in, and the digest of each file it judged.
  [`CHECK-REPORT.md`](CHECK-REPORT.md) has the format and lists the commands,
  which make every mechanical check of [the inventory](#the-inventory). They are
  in the source of the binary after 0.8.1, which is not released, and the Python
  scripts that the skills run have no report.
- **Verification records.** A record can say which checks its reading did, which
  version of each input it read, who read and when, and which warning it judges
  (issue #62; the fields are in `docs/VERIFICATION.md`). The tools that write and
  check these fields are not released, so the records that skills write today
  have none of them: such a record names no walk and no layer of the proofread
  skill, its `checked_at` is by default the day it was converted and not the day
  of the reading, and it holds no version of what was read.

A session that builds the package from its source can run the checks with
`--report`, and `propositions obligations` then gives `passed` where they show it.

## When an article is sound

An article is sound when every entry has the outcome `passed` or
`not_applicable` for every unit. Nothing outside the table is part of the
definition.

The word says that the article passes what the table asks, and no more. It does
not say that the article is interesting, or that its argument persuades: an
article of which neither is true can pass every entry. This explains the
definition and is no condition outside the table.

The table does not record how much the argument rests on a proposition, and no
entry asks more of a proposition because of it: if one did, passing every entry
would mean something else in every article. An order of work, such as which
propositions to verify first, needs no key either. It can be computed from data
that exists: how many propositions depend on one in the dependency tree, how
many cite it, and whether it is the thesis or a hypothesis.

`unverified` counts against soundness exactly as `failed` does. An article
that nothing has checked is not sound.

A verdict against a proposition from a method that no entry lists, such as a
Lean refutation or a human review, counts through an entry of its own, which
says that no verdict on the proposition that counts now is `refuted` or
`partial`. Its check is `records:not-refuted`. `docs/VERIFICATION.md` says which
verdict counts: verdicts are kept apart by method and by reading, a record on
earlier inputs does not count, a record replaces another only by naming it, and
an `unresolved` or `not_attempted` record replaces none.

### Preconditions come first

While any precondition is `failed` or `unverified`, the outcomes of the
obligations are not to be trusted: they were computed from an index that is
not known to be right. Their outcomes are left as computed and marked as not
to be trusted. Correct the ledger, the sidecars or the records, run the checks
again, and read the obligations after that.

### What a report names

A report on soundness names, for every outcome that is `failed` or
`unverified`, the entry and the unit, and for a gap the issue in its `owner`.
It names a proposition by its id, and by its line in the ledger when the
proposition has no id that is a non-empty string or shares its id with another
proposition that is not retired. `propositions obligations` prints that, with
the reason of each, and the reports that did not count.

### No article is sound yet

Four things keep every article from being sound today, and each has an owner.

1. **Gaps.** Each entry whose `check` is `gap` is unverified for every unit it
   applies to. Its `owner` is the issue that will supply the check.
2. **Released checks that do not say what they examined.** The commands that
   give the report of [`CHECK-REPORT.md`](CHECK-REPORT.md) are not released, and
   no mechanical entry can pass until the skills run them. Issue #68.
3. **Records that do not say what they cover.** No entry that lists methods
   can pass until they do. The format has the fields, and a field for the
   judgment of a warning under `judge` (issue #62), but the tools that write and
   check them are not released.
4. **No second reading.** No tool writes `cross_model` records, so every entry
   that needs one is unverified. Issue #21.

The command that turns what the checks report into outcomes (issue #71) is not
released either.

Three checks cannot settle their entry for some articles, whatever the article
is like, and the entry then stays unverified. The rule R9 does not run on a
manuscript without a labelled theorem-like environment. The check on the profile
does not run when the ledger has no `_meta.json`; `propositions:prop-onboard`
writes one. The rules R7, R11 and R12 do not run under a schema version below
1.2. A reading cannot settle one either: that of contradictions, for a proposition
that shares no object, no citation and no artifact with another one.

On a manuscript that has no analysis code the audit's code pass runs on an
empty directory, so that it has a result there too. The pass knows a code
symbol by its form: a name alone in backticks, with an underscore or a capital
letter after the first character. A clean result does not say that the
documents refer to no code. The pass reads only `.py` files: for a manuscript
with analysis code in other files those entries are unverified.

The commands of the `propositions` command-line tool are released for macOS
only; where the pinned binary is not there, the checks that need it do not run,
and the entries they verify are unverified.

One limit is about what the table reaches. Numbers are compared with artifacts
only in a ledger with the empirical profile: no entry compares the numbers of
a manuscript whose ledger has the default profile with an artifact. A
manuscript that reports data is expected to have the empirical profile;
whether it has is asked by the precondition that the profile fits the
manuscript, which a reading decides (issue #70). The maintainer accepted this
scope on 2026-11-13.

## Changing the table

To add an entry:

1. State the criterion in one line. Leave the definition of the check where it
   is.
2. Choose the class by where a failure is corrected. If the answer is "both",
   write two entries.
3. For an obligation, choose the group whose one thing the entry protects, and
   start the id with the group. Start the id of a precondition with `index`.
4. Write `applies` only if the entry does not hold for every unit.
5. Name the check. If nothing implements it, write `gap` and the issue that
   will, opening one if there is none.
6. Write `verified_by`. For a mechanical entry write `on_warning: judge`.
   `info` needs the maintainer's review of that entry, and the guard's list of
   reviewed entries changes in the same commit.
7. Write `external_source: true` if the check has to consult a source outside
   the manuscript's repository. The spec and the guard name the entries that
   carry it, so both change in the same commit.

The spec and the guard also name the four entries that say `info`, several of
the entries that are gaps today, the four that carry `external_source`, the
one of them that has no `applies`, and the owners that have to appear. Changing one of them, for instance when a
gap's check is supplied, changes the spec requirement and the guard in the
same commit; the guard's message says which entry it expected.

When a check gains a new kind of warning, give that kind an entry. When a
vocabulary gains a value, name it in an entry's `applies` or list it in
`unconstrained`.

The guard is a part of the tests of the Swift package in the source repository of
this plugin, `tests/PropositionsKitTests/ObligationGuard.swift`:

```bash
swift test --filter ObligationGuard
```

It reads the table with the reader of `propositions obligations`, which refuses a
data file in which one mapping holds the same key twice, and takes the
vocabularies from the lists by which `propositions validate` judges. It checks the
format of the table, that every implemented check and every value of the four
accounted vocabularies is placed, that the entries the maintainer reviewed keep
their values, that this document does not turn into a second copy of the table,
and that `docs/VERIFICATION.md` still carries the three phrases the spec asks of
it: one points here, and two narrow its own statements. Each thing that it refuses
has a case that fails when the guard no longer reports it.
