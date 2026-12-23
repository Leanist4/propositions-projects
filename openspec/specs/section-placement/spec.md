# section-placement Specification

## Purpose

Two obligations of an article hold only in one kind of section: a discussion opens no new hypothesis, and a method section does not interpret results. This capability states how `propositions placement` finds the propositions that break either, which fields it reads, and what it says when a field cannot be read.

### The article of the examples

Unless an example says otherwise, the ledger holds the live propositions `p1` to `p4` in this order, at the locations `L1` to `L4`; the ledger has the empirical profile; `structure.json` has the sections `sec-method` (role `method`, first proposition `p1`) and `sec-disc` (role `discussion`, first proposition `p3`); every proposition has the claim type `claim` and one discourse record, which opens nothing.

## Requirements

### Requirement: Propositions that break a section's obligation are reported

The command-line tool SHALL have a subcommand `propositions placement [--jsonl <ledger>] [--structure <file>] [--discourse <file>]` that writes no file. `--jsonl` defaults to `manuscript/propositions/main.jsonl`, `--structure` and `--discourse` to `structure.json` and `discourse.jsonl` in the ledger's directory; `_meta.json` is read from the ledger's directory. It SHALL print one line that starts with `WARN` for each of these, in the ledger's order, and for nothing else:

- `WARN placement:hypothesis: <id> (<location>) in the discussion section <section id> opens the hypothesis <commitment id>[, <commitment id>…]`, for a live proposition of a section with the role `discussion` whose discourse record opens one or more commitments of the kind `hypothesis`;
- `WARN placement:interpretation: <id> (<location>) in the method section <section id> has the claim type interpretation`, for a live proposition of a section with the role `method` whose `claim_type` is `interpretation`, in a ledger whose profile is `empirical` or cannot be read.

A proposition is live when its ledger line has no `retired` key. It belongs to the last section whose `first_prop` does not come after it in the ledger's order. A proposition without a string `location` is printed with `no location`. An id, a location and a name that come from a file SHALL be printed with their control characters escaped.

The last line SHALL be `placement: <n> warning(s); <d> proposition(s) of discussion sections and <m> of method sections checked, <u> not checked`.

#### Scenario: A finished article is examined

- **WHEN** the command runs on an article whose fields can all be read
- **THEN** it prints the warnings and the last line and exits with 0, whether or not there was a warning

##### Example: a discussion opens a hypothesis

- **GIVEN** the article above, where the record of `p4` opens `{"id": "h-new", "kind": "hypothesis"}`
- **WHEN** the command runs
- **THEN** it prints `WARN placement:hypothesis: p4 (L4) in the discussion section sec-disc opens the hypothesis h-new` and `placement: 1 warning(s); 2 proposition(s) of discussion sections and 2 of method sections checked, 0 not checked`, and exits with 0

##### Example: a method section interprets a result

- **GIVEN** the article above, where `p2` has the claim type `interpretation`
- **WHEN** the command runs
- **THEN** it prints `WARN placement:interpretation: p2 (L2) in the method section sec-method has the claim type interpretation` and the last line, and exits with 0

##### Example: what neither obligation forbids

- **GIVEN** the article above, where the record of `p1` opens a `hypothesis`, the record of `p3` opens a `future_work` and `p4` has the claim type `interpretation`
- **WHEN** the command runs
- **THEN** it prints no line that starts with `WARN` and exits with 0

##### Example: a retired proposition is passed over

- **GIVEN** the article above, where `p2` has the claim type `interpretation` and a well-formed `retired` block
- **WHEN** the command runs
- **THEN** it prints no line that starts with `WARN`, counts 1 proposition of method sections, and exits with 0

---
### Requirement: What could not be read is not passed

A proposition whose value could not be read SHALL be named on a line that starts with `NOT CHECKED`, SHALL count as not checked in the last line, and SHALL make the exit code 1. A value can be read under the conditions that `docs/OBLIGATIONS.md` states for its key. In the lines below `<names>` is `<id> (<location>)` of each of the propositions, in the ledger's order, separated by `, `. The lines are these:

- `NOT CHECKED placement:interpretation: <n> proposition(s) of method sections: the ledger's profile is default, which has no claim type for an interpretation; read them: <names>`, once, when the profile is `default`;
- `NOT CHECKED placement:interpretation: <n> proposition(s) of method sections: the ledger's profile cannot be read (<reason>); read them: <names>`, once, when it cannot be read, for those whose `claim_type` is not `interpretation`: an `interpretation` is reported as a warning whatever the profile, and any other claim type may be that of a ledger that has no value for one;
- `NOT CHECKED placement:interpretation: <id> (<location>): its claim_type is not a value of the empirical profile`, for each proposition of a method section with the empirical profile whose `claim_type` is absent or is another value;
- `NOT CHECKED placement:hypothesis: <n> proposition(s) of discussion sections: <reason>: <names>`, once, when the discourse sidecar is not there or one of its lines that is not blank is not a JSON object;
- `NOT CHECKED placement:hypothesis: <id> (<location>): <reason>`, for each proposition of a discussion section that has no discourse record, has more than one, or whose `opens` is not a list of commitments that the structure validator accepts;
- `NOT CHECKED placement: <id> (<location>): its retired block is not well formed, so its section cannot be read`, for each proposition with a `retired` key whose block is not well formed.

The discourse sidecar SHALL be read only when a section has the role `discussion`, and the profile only when a section has the role `method`.

#### Scenario: A field is missing

- **WHEN** a value that the check needs cannot be read for a proposition
- **THEN** the line that names it says why, and the command exits with 1

##### Example: the default profile has no value for an interpretation

- **GIVEN** the article above without `_meta.json`
- **WHEN** the command runs
- **THEN** it prints `NOT CHECKED placement:interpretation: 2 proposition(s) of method sections: the ledger's profile is default, which has no claim type for an interpretation; read them: p1 (L1), p2 (L2)` and `placement: 0 warning(s); 2 proposition(s) of discussion sections and 0 of method sections checked, 2 not checked`, and exits with 1

##### Example: a profile that cannot be read

- **GIVEN** the article above, where `_meta.json` declares the profile `emprical`; or declares `empirical` under the schema version 1.6; or is not a JSON object
- **WHEN** the command runs on each
- **THEN** it says that the ledger's profile cannot be read for 2 propositions and exits with 1

##### Example: an interpretation under a profile that cannot be read

- **GIVEN** the article above, where `_meta.json` declares `empirical` under the schema version 1.6 and `p2` has the claim type `interpretation`
- **WHEN** the command runs
- **THEN** it prints the warning about `p2`, names `p1` as not checked, counts 1 proposition of method sections as checked, and exits with 1

##### Example: a schema version is read as the ledger validator reads it

- **GIVEN** the article above, where `_meta.json` declares `empirical` under one of the schema versions `"1.7"`, `"1.10"`, `"2"`, `" 1.7 "` and the number 1.7; and under one of `"1.6"`, `"1"`, `"next"`, the number 1.10 and the number 1
- **WHEN** the command runs on each
- **THEN** the profile is empirical for the first five, and cannot be read for the other five

##### Example: claim types outside the vocabulary

- **GIVEN** the article above, where `p1` has no `claim_type` and `p2` has `Interpretation`
- **WHEN** the command runs
- **THEN** it names `p1` and `p2` on a line each as not checked and exits with 1

##### Example: records that do not say what a proposition opens

- **GIVEN** the article above, where `p3` has no record and the `opens` of `p4` is one of: `null`; `"h-new"`; a list with a commitment of the kind `Hypothesis`; a list with a commitment whose id is `H 1`
- **WHEN** the command runs on each
- **THEN** it names `p3` and `p4` on a line each as not checked and exits with 1

##### Example: a missing discourse sidecar leaves the method check standing

- **GIVEN** the article above without `discourse.jsonl`, where `p2` has the claim type `interpretation`
- **WHEN** the command runs
- **THEN** it prints the warning about `p2`, says that 2 propositions of discussion sections were not checked, and exits with 1

##### Example: only the files a section needs are read

- **GIVEN** the article above without `_meta.json` and `discourse.jsonl`, where the two sections have the roles `results` and `conclusion`
- **WHEN** the command runs
- **THEN** it prints `placement: 0 warning(s); 0 proposition(s) of discussion sections and 0 of method sections checked, 0 not checked` and exits with 0

##### Example: a malformed retired block

- **GIVEN** the article above, where `p2` has `"retired": null`
- **WHEN** the command runs
- **THEN** it names `p2` as not checked because of its retired block and exits with 1

---
### Requirement: Nothing is checked when the sections cannot be read

The command SHALL print one line that starts with `error: ` on standard error, print nothing on standard output, and exit with 2, when the ledger or `structure.json` is not there or cannot be read; when the ledger's ids are not usable; when `structure.json` is not a JSON object with the structure version 2.0; and when its section list is not usable. A byte-order mark at the start of a file makes its first line unreadable, as it does for the validators. Usable is what `docs/OBLIGATIONS.md` states for ids and for the section list, whose eleven cases are the errors that the structure validator reports under S5 about the list itself. An argument that is wrong is reported by the argument parser, as for the other subcommands, also with the exit code 2.

#### Scenario: The sections are not known

- **WHEN** it cannot be decided which section a proposition belongs to
- **THEN** the command says why and exits with 2, and reports nothing as checked

##### Example: section lists that are not usable

- **GIVEN** the article above, once for each of the eleven cases of an unusable section list
- **WHEN** the command runs on each
- **THEN** it exits with 2, with one line on standard error, for each of them

##### Example: ledgers whose ids are not usable

- **GIVEN** the article above with one more ledger line, which is one of: `{`; `[]`; `{"id": ""}`; `{"id": 7}`; a second live `p1`
- **WHEN** the command runs on each
- **THEN** it exits with 2, and the line on standard error names the ledger's line

##### Example: files and arguments that are not there

- **GIVEN** a ledger that is not there; a ledger that starts with a byte-order mark; a `structure.json` that is not there; one that is not JSON; one that starts with a byte-order mark; one with the structure version 1.0; an argument the command does not know
- **WHEN** the command runs on each
- **THEN** it exits with 2

---
### Requirement: The vocabularies are those of the validators

The claim types of the empirical profile, the commitment kinds and the section roles that the command accepts SHALL be those of the ledger validator and the structure validator.

#### Scenario: A vocabulary changes in a validator

- **WHEN** a validator accepts a value that the command does not know, or the other way round
- **THEN** a test of the package fails

##### Example: the three vocabularies agree

- **GIVEN** the vocabularies `PROFILE_VOCABULARIES["empirical"]["claim_type"]`, `KINDS` and `ROLES` of the two Python validators
- **WHEN** they are compared with those of the command
- **THEN** each pair has the same values
