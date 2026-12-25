# cite-check

Checks the citations of a LaTeX manuscript against the cited works themselves, before it is submitted or posted as a preprint. It needs no ledger, so it works on any LaTeX manuscript, and it changes nothing in the manuscript: it lists what the author has to decide.

`cite-check:cite-check` answers one request, "check the citations". It looks for five kinds of problem:

1. **An entry that differs from the work.** Authors, title, journal, volume, pages and year are compared with what the work itself prints, not with a registry.
2. **A withdrawal, a retraction or a correction.** It is looked up at the source, and the day is recorded. When a preprint was withdrawn and a journal version stands, each lemma or theorem number in the manuscript is checked against the version it was taken from.
3. **A citation the work does not bear out.** Every `\cite` is read against the full text and judged `supported`, `partly supported`, `not supported`, `wrong place` or `cannot tell`. What needs an inference is `partly supported`.
4. **A work readers cannot get**, such as an internal draft. For each citation it gives a wording that stands without the citation.
5. **Entries and citations that do not match**: listed and not cited, cited and not listed.

A work whose full text was not read whole is `unconfirmed`. It is never judged from an abstract or from memory.

## What is in the plugin

- **Skill** (`skills/cite-check/`): the procedure, one task for each step.
- **Agents** (`agents/`): two, each with Read and Grep as its only tools and dispatched only from the skill. `source-reader` judges the citations of one work against its full text. `verdict-challenger` tries to overturn each of those verdicts, in both directions.
- **Format** (`docs/RECORDS.md`): the records of a check, `cite-check.jsonl`, and what the command checks in them.

## The command

The mechanical part is the executable `cite-check` of the Swift package at the root of this repository. `cite-check list` lists every entry and every citation. `cite-check pages` prints a full text with the number of each page, for the readers. `cite-check check` says whether the records cover the manuscript, whether every passage they quote is on the page they name, and what waits for the author. It ends with a line that begins `cite-check: CLEAR` or `cite-check: STOP`. A file, a citation or an entry of the manuscript that the command cannot read is named, and the result is then always `STOP`.

The command is in no release yet. Until it is, install it from a checkout of this repository, on macOS with Swift 6.2 or later: `swift build -c release --product cite-check`, then put `.build/release/cite-check` in a directory on your `PATH`. Without it the skill makes the same checks by reading, and says in its report that no command made them.

## What it uses

- **Akashic** (the plugin `akashic-mcp`) for the works and their full texts. The skill `akashic-mcp:akashic-fetch-fulltext` gets a text the library does not have. Without Akashic, the author gives the files, and `pdftotext` (poppler) turns them into text.
- **Crossref** and the pages of the preprint servers, for withdrawals, retractions and corrections.

## What it does not do

- `propositions:prop-audit` compares the keys and labels of citations with the bibliography (rule R2) and does not read the cited works. This plugin reads the works. The comparison of the keys is the same code in both.
- It finds no literature the manuscript should cite, and does not judge whether the manuscript's own results are right.
- A clear result says that each citation is borne out by the passage it names, as two readers judged it. It does not say that the cited work is right.
