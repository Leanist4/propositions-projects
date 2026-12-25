# Check reports

What a mechanical check prints names the units with a finding. It does not say which units the check
looked at, so a clean line does not tell "examined, and nothing found" from "passed over". A check that
takes the option `--report <file>` also writes a file that says it: for each rule, the units it examined,
those that gave it nothing to compare, and those it skipped, with the reason.

What the command prints and its exit code do not change with the option. There is one exception: when the
report cannot be written, the result is printed as ever, standard error says why, and the exit code is 2.
A report takes the place of an earlier report only: a file that the command reads, or any other file that
holds something, is left as it is.

The option comes with the binary after 0.8.1, which is not released yet. The pinned binary
(`hooks/cli.lock`) does not have it, and no skill passes it. The Python scripts of this plugin do not have
it either.

## The file

One JSON object, its keys in this order:

| Key | Meaning |
|---|---|
| `report` | The version of this format, `1` |
| `tool`, `version`, `command` | The tool, its version and the command that was run |
| `mode` | What changed what a rule asks for, as `"name": "value"`: an option, or a file that the command found itself. Empty when there is none. A result under a relaxed rule is not one under the full rule: read it before the lists |
| `inputs` | Every file that was judged, with its `path` as the command was given it, `./` left out at times (a file that the command found itself: from the directory of the file that led to it) and the `sha256` of the bytes that were judged |
| `rules` | One object for each rule of the command, also one that did not run; a rule that judges units of several kinds has one for each kind |

A report is about the bytes in `inputs`. When a file has another digest now, the report says nothing about
it. The date of a file does not matter: a checkout or a synchronisation changes it and not the text.

Each rule has these keys:

| Key | Meaning |
|---|---|
| `id` | The rule's id (see [Which commands](#which-commands)); with `unit` it is unique within the report |
| `unit` | What the rule judges one of: `proposition`, `record`, `paragraph`, `section`, `article`, `file` or `name`, a name of the analysis code |
| `not_run` | Only when the rule did not run at all: why. The lists are then empty |
| `scope` | Only when there is something to say: what the rule read, and what it left out, one phrase each |
| `examined` | The units the rule judged |
| `nothing_to_compare` | The units it looked at and asks nothing of |
| `skipped` | The units it did not judge, each with a `reason` |
| `findings` | What it found, each with its `unit`, a `severity` (`error`, `warning` or `info`) and a `message` |

## The three lists

Every unit of the input is in exactly one of the three.

- `examined`: the rule had what it needs and decided. Without a finding, nothing was found on the unit.
  This is no proof that the criterion holds: a check can be weaker than its criterion.
- `nothing_to_compare`: the rule read the unit and its criterion asks nothing of it. A proposition that
  cites nothing has no citation to judge, and a proposition of an introduction is not one of a method
  section. No one has to look at it again for this rule, unless `scope` names something that was not read.
- `skipped`: the rule passed over the unit, because something it needs is missing, cannot be read or is
  ambiguous, or because the proposition is retired. Nothing is known about it. A unit that is not retired
  has to be put in order or read by a person.

A rule sometimes judges a part of a unit: an article with a file that the tool does not follow, a
proposition with two citations of which one names nothing. The unit is then in `examined`, and a finding of
severity `warning` that begins with `not judged`, `not compared` or `not read` names each part that was left.
Such a warning can be one that the command does not print. What was left out alike for every unit that the
rule examined stands once in `scope`: for `overlap`, the propositions that none of them was compared with.

A finding is always on a unit in `examined`. The severity is what the check says of it: `error` when the
criterion is broken, `warning` when a reader has to decide, `info` when it is listed and no more. What it
does to an entry of the obligations table is that table's matter: `propositions obligations` reads the
reports and computes it ([`OBLIGATIONS.md`](OBLIGATIONS.md), "Computing the outcomes").

## The names of units

A proposition is named by its id. It is named by its line in the ledger, `line 12`, when it has no id that
is a non-empty string, when another proposition that is not retired has the same id, or when its id reads
like such a line. A line of the ledger that holds no proposition, and is neither empty nor a comment, is
listed under the same kind of name.

In a ledger of the older layout, which is one object, the place of the proposition stands there: `entry 12`.

A section or a paragraph of the structure file is named by its id, or by its place in the list, `section 2`,
when the id does not single it out. A record is named by its line in the file that holds it, `line 3`, and a record
of the discourse file by the file as well, `discourse line 3`.

`validate ledger` names a `\section` of the manuscript as it prints it, `section:L12`, and the metadata file
`_meta.json`. Of the text of a file, `validate coverage` names a paragraph by its lines, `main.tex:L5-L9`.

A rule that judges the whole article has one unit, `article`. It says in `scope` what of the article it read,
because the list of files does not: a rule can be given a file and look at one kind of command in it.

## Which commands

| Command | Rules | In the obligations table |
|---|---|---|
| `propositions cite-order` | `order:cites` | the same |
| `propositions ledger-order`, the dry run only | `order:ledger` | the same |
| `propositions placement` | `placement:hypothesis`, `placement:interpretation` | the same |
| `propositions placeholders` | `placeholder:left` | the same |
| `propositions revise check` | `ledger:replaced-by` | the same |
| `propositions audit symbols` | `R1` | `audit:R1` |
| `propositions audit citations` | `R2`, `R2-bis` | `audit:R2`, which stands for both |
| `propositions overlap` | `overlap` | not there |
| `propositions comparison-groups` | `comparison-groups` | not there: it lists what a reading has to compare ([`READINGS.md`](READINGS.md)) |
| `propositions audit code` | `R3`, `R3/references`, `R3/definitions`, `R3/files` | `audit:R3` is `R3`; the other three say more of the same rule |
| `propositions validate coverage` | `coverage:text`, `coverage:propositions` | the first; the second says which propositions were placed |
| `propositions validate ledger` | `PROFILE`, `R1`, `R1.5`, `R2`, `R3`, `R4`, `R7`, `R8`, `R9`, `R10`, `R11`, `R12`, `R13`, `source.parts` | `ledger:profile`, `ledger:R1` to `ledger:R13`; `source.parts` is not there |
| `propositions validate verification` | `V1`, `V2`, `V3`, `V4`, `V5`, `V6`, `stale`, `same-model`, `not-refuted` | `records:V1` to `records:V6` and `records:not-refuted`; the other two are not there |
| `propositions validate structure` | `S1`, `S2`, `S3`, `S4`, `S5`, `S6`, `S7`, `S8`, `S9` | `structure:S1` to `structure:S9` |

A validator that gives a report numbers its rules as its messages do (`R9`, `S5`, `V3`); in the obligations
table the source stands in front of the number (`ledger:R9`).

Seven of them have a mode. `cite-order` has `discourse` and `structure` when it used those files: a forward
citation that the sentence announces, or that is made in the abstract, is then `info` and not `warning`.
`ledger-order` has `tex` when it was given the main file, and orders by the input tree and not by the line
numbers alone. `validate structure` has `partial` for a run with `--partial`, in which an open commitment, an
empty thesis and a pending head are no error. `validate ledger` has `strict` for a run in which a warning
fails. `validate coverage` has `lines`, the range that was asked for, and `main` when `--main` was given.
`revise check` has `ledger-dir`, the directory from which it read other ledgers.
`audit code` has `fyi-min-length` and `latex-source-root` when they are not the default, and
`comparison-groups` has `largest`.

`ledger-order --write` takes no `--report`: the ledger that such a report names would be another one
when the command ends.

When one of these commands stops with exit code 2 before it judged anything, because a file is missing or
cannot be read, it still writes the report: each of its rules has `not_run` with the reason, and `inputs` is
empty. So an earlier report does not stand there as if it were of this run. An argument that is wrong
leaves no report.

## An example

```json
{
  "report": 1,
  "tool": "propositions",
  "version": "0.9.0",
  "command": "cite-order",
  "mode": {},
  "inputs": [
    {"path": "manuscript/propositions/main.jsonl", "sha256": "…"},
    {"path": "manuscript/main.tex", "sha256": "…"}
  ],
  "rules": [
    {
      "id": "order:cites",
      "unit": "proposition",
      "examined": [
        "p2"
      ],
      "nothing_to_compare": [
        "p1",
        "p4"
      ],
      "skipped": [
        {"unit": "p3", "reason": "its location is missing, not [<file>.tex:]L<a>[-L<b>]"}
      ],
      "findings": [
        {"unit": "p2", "severity": "warning", "message": "at L12 it cites p4 (L30), which comes later"}
      ]
    }
  ]
}
```
