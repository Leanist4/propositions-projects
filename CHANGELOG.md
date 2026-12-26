# Changelog

All notable changes to this repository are recorded here. The format follows
[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/). Versions are those of the
`propositions` plugin (`plugins/propositions/.claude-plugin/plugin.json`), except that a release
that does not change `propositions` is headed by the name and version of each plugin it changes,
as `[flow <X.Y.Z>]` (`docs/RELEASE-FLOW.md`, step 3); earlier versions are recorded in the git
history and the issues they name.

## [Unreleased]

### Added

- `propositions structure split` and `merge` are the port of `structure-batch.py` (#179): the same options and the same files.
  With `--moves-only` they refuse while the tree is not in place, that is while a head is `pending` or the sidecars have an
  error of a rule other than S9, and name each such place; the script carries a `pending` head along. A merge also refuses
  batches that do not cover the ledger once, such as one an earlier split left in the directory, and an answer about the tree
  that has no `head`, and replaces neither sidecar when one cannot be written. In the source at 0.9.0,
  which is not released, so `propositions:prop-annotate` still calls the script and runs its two checks before it.
- `propositions flow cite-split`, `cite-works`, `cite-quotes`, `cite-apply` and `cite-report` make the mechanical steps of a
  check of the citations of a flow (#145): one file for each section for the readers, the table of the full texts, the
  library and the bibliography, each quotation looked for on its page with `pdftotext`, citations added inside parentheses
  only, from what a quotation was found for, and with their tag, and a report. A sign, a second year or a place nobody
  checked is refused, and the two files are put in place together. What a work says is judged by the readers. The commands are in the source at 0.9.0,
  which is not released, so no skill runs them.
- `flow:flow-write` writes the sentences of an article from its flow, and rewrites a manuscript that exists to follow its flow
  by the same procedure (#189). It asks once for a closed list of style rules, makes the table of environments once, writes
  one section as a trial, shows each section before it is written, and leaves the check of its text to the agreement check of
  `propositions:prop-proofread`. `WRITING.md` beside the flow keeps the record. `docs/FLOW.md` says what follows the flow and
  what follows the manuscript, how a paragraph with its topic sentence and a destination are recorded, and that a statement
  stands once. After the flow changed, the skill takes the positions named in the entries of `DECISIONS.md` since each
  section was written, those of the same version included. The agreement check no longer takes a placeholder `{PENDING: …}`
  or a topic sentence for a difference, and `flow:flow-sync` keeps the paragraph notes in line with the positions it changes.
- Where the plugin's tool is installed and is version 0.9.0 or later, the outline skills no longer run
  shell and `jq` commands of their own (#282). `propositions outline` has a command for each: `begin`,
  `manuscript`, `ledgers`, `root` and `confirm` for the paths, `sources`, `references`, `ids`, `place`,
  `status --differences`, `keep` and `approve`. The shared file has a table of which call stands for
  which block. On other machines the blocks are used as before. In the source at 0.9.0, which is not
  released.
- The outline skills write the records of an outline with the plugin's tool where it is installed and is
  version 0.9.0 or later (#281). `propositions outline edit` takes a file of plain text that says which
  sections, paragraphs, points and groups of choices to add, change, move or remove, with the text as it
  is: the tool writes the escapes of JSON, so a `\"` or a `\\` can no longer lose its backslash without
  a word. It refuses a sentence broken over two lines, a key the format does not have and a key set twice.
  It checks the outline with the changes before it writes, keeps copies of the files as they were,
  and leaves every other line as it is; `--new` makes the files of derive and draft. In the source at
  0.9.0, which is not released; elsewhere the skills write the lines as before.
- The reorganized manuscript can be read before its outline is approved (#134). `propositions write
  prepare --rewrite --preview` makes the copies from an outline that passes `outline check`; `write
  check` lists the live propositions whose text is not in them, and `write commit` refuses them.
  `prop-reorganize` has a part for it ("Preview"): what the author changes is brought back to the
  outline one change at a time, and accepting a preview is not an approval. In the source at 0.9.0,
  which is not released, so the skill says until then that it cannot make one.
- The outline skills use the plugin's command-line tool for three of their checks where it is installed
  and is version 0.9.0 or later: the format after a write, the locators, and what stands as approved
  (#102). On other machines they use their `jq` commands as before. What only the tool
  reports is told to the author and stops no approval; `write prepare` still refuses such an outline. `propositions outline check` and
  `outline locators` take `--copies` for the copies an approval keeps, and `outline locators --list`
  writes the files the premise check may read. In the source at 0.9.0, which is not released, so
  nothing changes for a user yet.
- An outline can hold paragraphs of which only some will stay: one that could stand in either of two
  places, or two versions of one (#99). A fourth file, `outline-choices.jsonl`, has one line for each
  group, with its options and, once the author chose, the option taken; the paragraph records say
  nothing about it. Which records are in the article is worked out from it by `outline check`,
  `status`, `show` and `length` (`3 to 4 record(s)` while a choice is open) and by `write prepare`,
  which writes no paragraph that waits for a choice or was not chosen. An approval covers every
  option, so a choice made later needs no new one, and sections that share an open group are approved
  together. `outline status` prints one more line, `groups that wait for a choice`. The old key
  `alternative_to` is in no format; an author converts it once. In the source at 0.9.0, which is not
  released: until then `prop-write` and `prop-reorganize` look at the file themselves. When the author takes
  another option after a paragraph of the first was written, `outline trace` reports that paragraph
  until it is taken out of the manuscript; no command takes it out.
- `flow`: the order of a flow has six properties, written in `docs/FLOW.md` and reported by the sequential reading with the
  kinds it has: cases are framed, a topic is treated once, the reader is not left with a question, the general case comes
  first, and a complete example that comes later can be announced. Three operations change the order without changing the
  argument; another move needs the author's word (#149).
- `flow`: two tables can stand beside a flow, `CONTRIBUTIONS.md` and `DISPLAYS.md`, and an appendix records at its beginning
  what it takes over from the main sections. `flow:flow-status` lists what does not agree with the flow, and
  `flow:flow-draft` and `flow:flow-revise` write the tables when the author asks (#148).
- The README of the `flow` plugin explains by an analogy with Schenker's analysis why the flow comes before the sentences.
  The format is unchanged by it (#144).
- The vocabulary of moves and paragraph types has the move `raise-objection` and the paragraph type
  `illustration`, for an article that answers objections or works through a constructed case (#126).
  `rule-out` now covers an objection as well as a competing explanation, and `discussion` says that it
  covers a paragraph that raises an objection and answers it; there is no separate move for a reply
  and no paragraph type for objections. Sidecars that are annotated already stay valid. The Python tools
  read the file, so they accept the values at once.
- A fourth plugin, `cite-check` (`plugins/cite-check/`), checks the citations of a LaTeX manuscript against
  the cited works themselves (#220). Its one skill, `cite-check:cite-check`, reads each work in full and
  lists the entries that differ from what the work prints, works that were withdrawn, retracted or
  corrected, citations the work does not bear out or that name the wrong place, works readers cannot
  get, and entries and citations that do not match. A second reader tries to overturn each verdict. A
  work whose full text was not read is `unconfirmed`, never supported. It needs no ledger and changes
  nothing in the manuscript. The plugin is not released: its version is 0.0.0 until then.
- The `cite-check` executable of the Swift package makes the mechanical part (#220): `cite-check list`
  lists every entry and every citation, `cite-check pages` prints a full text with its page numbers for
  the readers, and `cite-check check` says whether the records of a check cover
  the manuscript, whether each passage is on the page of the full text that the record names, and what
  waits for the author. A passage that is cut inside a word or a number is not found: `0.4` is not in `0.45`, nor
  `0.45` in `-0.45`. It ends with `cite-check: CLEAR` or `cite-check: STOP`, by which a skill that
  makes a manuscript public can tell whether to go on. It is never `CLEAR` while something of the
  manuscript was not read: a file (`\input a` without braces, the packages `import` and `subfiles`, a
  second bibliography), a citation or an entry whose key it cannot find, or a macro whose uses it does
  not list. Each is named with its place. The executable is not released; without it the skill checks
  by reading, and says so.
- `propositions audit citations` (rule R2) reads the entries a manuscript writes itself with `\bibitem`,
  in every file of the input tree (#220). Until now each citation of such a manuscript was reported as
  one without an entry. It also reads the citations of apacite (`\cite<see>[p.~4]{K}`), `\newcite`, the
  quotations of csquotes that cite (`\textcquote` and its kin) and those in the options of a listing, and
  no longer takes for a citation the name in a definition, what a style writes into the label of a
  `\bibitem`, or the hooks of biblatex (`\AtEveryCitekey`). A `comment` environment that ends on the line
  on which it begins no longer hides the rest of the file. `refs.bib` is no longer read beside such a
  list when the manuscript declares no bibliography file. In the source at 0.9.0, which is not released.
- `propositions validate ledger` is the ledger validator in Swift: the rules R1 to R13, the profile, the
  `source.parts` check and `view-ordinal`, with the options, the output and the exit codes of
  `validate-propositions.py` (#68). Where the two differ is a closed list in the specification
  `ledger-validation`; a test runs both on every fixture and on several hundred ledgers. It is not in a
  released binary, and the skills still run the Python script.
- `propositions validate ledger --report <file>` writes, for each rule, which propositions it examined,
  which gave it nothing to compare and which it skipped, with the reason, and the SHA-256 of every file it
  read (#68). What is printed does not change.
- `propositions validate ledger` lists each proposition that R9 did not examine, with the reason (#63).
  `validate-propositions.py` gives two counts, and none for a `containing_block` that no environment has.
- Ledger schema version 1.10: every proposition has a `claim_type`, and an `evidence_class` unless its
  `claim_type` is `connective`, `reference`, `scope_qualifier` or `commentary` (#70). `propositions validate
  ledger` reports a missing `claim_type` as an error and a missing `evidence_class` as a warning. A ledger
  of an older version is not asked for either. Until the skills run that command, a new ledger still
  starts at 1.9.
- `swift test` runs on a Mac of GitHub Actions for every pull request and every push to `main`
  (`.github/workflows/swift-tests.yml`). The pytest suite is not part of it.
- `propositions flow check <directory>` reports the lines of `FLOW.md` and `SOURCES.md` that are outside
  the format, with their line numbers (#186). `flow renumber` already refused such lines. It is not in a
  released binary, and the `flow` skills still check by reading (#184).
- `propositions locations` is the port of `refresh-prop-locations.py` (#158): the same options, output, exit
  codes and written ledger; the specification `location-refresh` lists where the two differ. It writes the
  ledger unless `--dry-run` is given, as the script does. A ledger of 5,000 rows takes seconds. In the
  source at 0.9.0, which is not released, so the skills still call the script.
- `propositions cite-order --discourse <discourse.jsonl>` counts apart the forward citations made by a
  sentence whose record opens a `plan` or an `announcement`, and lists them: a roadmap or a promissory
  note is no warning (#93). `claim_type` is not read, and without the option no citation is announced.
  In the source at 0.9.0, which is not released, so no skill passes the option yet.
- `propositions cite-order` counts apart the forward citations made in the abstract, and lists them on
  lines that start with `ABSTRACT`: an abstract states results before the article gives them (#235). It
  finds the abstract by the section role `abstract` in `structure.json`, taken from the ledger's
  directory or from `--structure <file>`. Without that file the output is as before. When its section
  list cannot be used, the citations of the abstract stay warnings and standard error says why; only a
  sentence of the abstract that opens a `plan` or an `announcement`, which check S5 forbids, is then
  listed as `ANNOUNCED` with `--discourse` (#236). The obligation `dependence.cites-backward` names the
  abstract as its third exception. In the source at 0.9.0, which is not released.
- The `tschema-check` executable of the Swift package makes the checks of `validate-tschema.py` (#96).
  A test compares what the two print, byte for byte. The executable is not released, and the plugin
  still runs the Python script.
- `propositions revise repoint --jsonl <ledger> --repoint <id>[=<new id>,…]` changes what replaces a
  proposition that is retired already, when a replacement is no longer live (#136). Only `replaced_by`
  changes. A rewrite may change it too, when it retires what replaced an earlier proposition; every
  new replacement has to be live. `write check` on a rewrite reports a `replaced_by` that is not a list, and another ledger
  larger than 64 MiB is not read. In the source at 0.9.0, which is not released, so no skill runs it.
- `propositions single-sentence-paragraphs --tex <main file> [--jsonl <ledger>] [--article <file>]`
  lists the body paragraphs of a manuscript that hold one sentence, with file, line and text (#219).
  It only reports: the exit code is 0 whether or not there are any. The statement of a theorem-like
  environment, an item of a list, a caption, and a sentence with a display and more text after it are
  not listed. A paragraph whose text the ledger holds is counted from its propositions; any other is
  counted from the TeX and marked as an estimate. A style file or a class beside the main file is read
  for the environments and commands it declares. The command is in the source at version 0.9.0, which
  is not released: `hooks/cli.lock` still pins 0.8.1, so no skill runs it. The step of
  `prop-validate` that will run it comes with the plugin release that pins 0.9.0.
- `article.json` takes the key `single_sentence_paragraphs`. `false` says that paragraphs of one
  sentence are wanted in this article; the command then checks nothing. In the source at 0.9.0,
  which is not released, every command that reads `article.json` (`phrasing`, `write`, `outline length`
  and this one) refuses a value for it that is not `true` or `false`; 0.8.1 ignores the key.
- `propositions placeholders --tex <main file>` lists every `{PENDING: …}` that a manuscript still
  holds, with file, line and what is to be supplied, over the whole input tree (#81). Only what is
  surely a comment does not count, and each placeholder in one is listed as not counted. It exits with 1
  when there is a placeholder, and when a command names a file it does not read. The
  obligations table names it, `placeholder:left`, for `completeness.no-placeholder`, which was a gap. The
  command is in the source at version 0.9.0, which is not released: `hooks/cli.lock` still pins 0.8.1, so
  no skill runs it.
- Seven checks take `--report <file>` and then also write, as JSON, which units each rule examined, which
  gave it nothing to compare and which it skipped, with the reason, the mode it ran in, and the SHA-256 of
  every file it judged (#68): `cite-order`, `ledger-order` (its dry run), `overlap`, `placement`,
  `placeholders`, `audit symbols` and `audit citations`. A part that was not judged, such as a file that is
  not followed or a citation of an unknown id, is named in the report also where the command prints nothing
  about it. What the commands print and their exit codes are as before; a report that cannot be written
  gives 2 after the result. The format is in `docs/CHECK-REPORT.md`, to which `docs/OBLIGATIONS.md` points.
  In the source at 0.9.0, which is not released, so no skill passes the option.
- `propositions outline show` makes the page an author reads before approving an outline, from the copies the
  approval is recorded from, and writes it to a `.md` file; `propositions outline reorder` moves sections and
  their paragraph records as whole lines. No skill calls them yet; they come with binary 0.9.0 (#128, #129).
- A flow can record its field: `SOURCES.md` takes one optional line `> field: <text>` after the version line, written
  only on the author's word (#259). When it names psychology, or says that analogy is not accepted as support,
  `flow:flow-draft` and `flow:flow-revise` mark each step supported only by analogy in its source line, with the
  direct evidence that is missing, `flow:flow-status` and `flow:flow-approve` list the open marks, and
  `propositions:prop-proofread` has its two flow agents report such steps: the reader as a `GAP`, the sentence
  checker by a sixth item. No step is removed or reworded for it. A flow without the line is treated as before.
  The flow commands in the source at 0.9.0, which is not released, accept the line.
- `flow:flow-sync`, the fifth skill of the `flow` plugin, brings a flow into line with its manuscript after the
  text was edited (#190). From an agreement report it sorts each difference into a closed list of kinds, shows
  the change of the flow for each, numbered, and writes only the changes the author agrees to, recorded in
  `DECISIONS.md` as a change of the current version. The author can give a difference another kind. It refuses a
  manuscript without markers, lists the parts of the manuscript the flow does not cover, says after any change
  that the flow does not stand as approved, and does not write the manuscript.
- `propositions:prop-proofread` has a sixth procedure, the agreement check of a manuscript with its flow, judged by
  the new agent `propositions:flow-agreement-checker`, whose only tool is Read (#190). Its report under `readers/`
  gives every position one of seven results, and lists markers out of order, marker problems and text outside the
  flow.
- `plugins/flow/docs/FLOW.md` defines how the text of a LaTeX manuscript is linked to the positions of its flow: the
  marker `% flow: <position id>`, alone on its line before the text, and `% flow: end` (#190). It also names the two
  deliberate differences between text and flow, a locator kept for checking and a typesetting choice.
- `propositions flow markers <directory> --tex <main file>` checks the markers that link a LaTeX manuscript to the
  positions of its flow (#191): markers of neither form, ids that `FLOW.md` lacks or that two markers name, the
  fewest positions whose markers stand out of order, with `--ideas` the positions that no marker names, and the
  text that lies in no marker's text. A file that a command names and that is not read is reported too. It does not
  judge what the text says. It is in the source at 0.9.0, which is
  not released, so the agreement check still has its agent read the markers.
- `propositions validate structure` makes the checks S1 to S9 of `validate-structure.py` on the structure
  sidecars, with the same options, output and exit codes; the specification `article-structure` lists the
  differences (#68). With `--report <file>` it also writes, for each rule, the units it examined, those that
  gave it nothing to compare and those it passed over with the reason, whether the run was one with
  `--partial`, and the SHA-256 of every file it read. In the source at 0.9.0, which is not released, so the
  skills still run the Python script.
- `propositions validate coverage` and `propositions audit code` are ports of
  `check-extraction-coverage.py` and `audit-code-manuscript.py` (#68). They print what the scripts print; the
  differences are listed in the specifications `proposition-extraction` and `manuscript-audit`. With
  `--report <file>` each also writes, as JSON, which units its rules examined (paragraphs and propositions for the
  coverage check; names, files and the article for the code pass), which held nothing to compare, which were
  passed over and why, and the SHA-256 of each file read. In the source at 0.9.0, which is not released, so the
  skills and `run-audit.sh` still call the scripts.
- A verification record can say what it counts for (#62): `covers` names the checks the reading did, so that
  the derivation walk and the empirical walk are told apart; `inputs` holds the SHA-256 of each thing that was read
  (the proposition, those it cites, files); `reader` the model and the run; `read_at` the day of the reading;
  `judges` the warning it judges; `supersedes` the records it replaces, by their digest; and `concerns` further
  propositions. All are optional, and a record without them stays valid. `docs/VERIFICATION.md` describes them, what
  `supported` means after an empirical walk, and which verdict counts: methods and readings are kept apart, a
  record on earlier inputs does not count, and of two readings of one text the unfavourable one stands unless
  the later one names it. A verdict against a proposition on earlier inputs is settled only by one that names it
  or lists everything it had read; until then the validator says that it was set aside (`set-aside`).
- `propositions validate verification` and `propositions records proofread` are the Swift versions of
  `validate-verification.py` and `proofread-to-verification.py` (#62). On records of the earlier format they
  print the same, except that the validator names each proposition a verdict stands against (`not-refuted`)
  where the Python version warned only of two methods that disagree. The validator also reports records whose
  inputs have changed (`stale`) and a second reading by the model of the first (`same-model`), and `--report`
  writes which units each rule examined and which it skipped. The converter fills in the new fields from its
  options or from a note in the checklist; as an empirical walk it takes only lines with the note `[E6: …]`,
  which a checklist of the layers E1 to E7 does not have. The obligations table names the check `records:not-refuted` for
  `truth.not-refuted`, which was a gap. Both commands are in the source at 0.9.0, which is not released, so no
  skill runs them and the Python versions stay.
- `propositions obligations` says for each entry of the obligations table whether an article keeps it, and
  whether the article is sound (#71). It reads the table, the reports that the checks write with `--report`, and
  the verification records, and gives each entry one of `passed`, `failed`, `unverified` and `not_applicable`
  for each proposition or for the article; what is failed or unverified is printed with the reason. A report
  counts only when this version of the tool wrote it, when every file it judged is as it was, when it judged the
  files of this article and not a copy of them, and when the run asked for no less than the rules do, so not after
  `--partial`. A warning has to be judged by a record; a
  favourable reading counts for the checks it covers, on the version it read, with a second one by another
  model. A verdict against a proposition that is about an earlier version fails nothing and keeps the entry
  `unverified` until a record answers it. It runs no check itself. The rules are in the specification `obligation-outcomes`, and
  `docs/OBLIGATIONS.md` says which runs are needed. In the source at 0.9.0, which is not released; no skill calls
  it yet.
- `propositions revise check` takes `--report <file>` like the other checks (#71): the obligation on replacements
  could not be shown to hold without it. The report of `propositions validate coverage` says in `mode` which file
  `--main` named.
- `docs/VERIFICATION.md` and the format document of `tschema-check` say which status a `source_support` has as a
  verification record: `attested` and `doc` are `supported`, `inferred` is `partial`, and `unsupported` is
  `unresolved`, because a silent source shows nothing false (#22). There is no exporter: a claim does not say
  which proposition of a ledger it is about.
- `propositions overlap` reports two live records whose text takes the same words of the manuscript, which R1
  of the validator lets pass. No skill calls it yet; it comes with binary 0.9.0 (#138).
- A paragraph record of an outline can say what its paragraph is for: `enters_with`, the question a reader
  has when it begins, and `hands_on`, what it leaves the reader with (#140). Both are optional, and an
  outline without them is read and written as before, except that `outline-point-reader` now also reports
  a paragraph whose points stand in another order than its record gives them, which the writing rule never allowed. A paragraph written from a record that carries one
  may open with a topic sentence, hold linking sentences and, with `"order": "free"`, make its points in
  another order; neither sentence may make a claim that no point states, and `outline-point-reader` reports
  one that does, and an order the record does not leave free. The vocabulary of moves has `transition` for
  such sentences. `propositions outline check` checks the three keys, in the source at 0.9.0, which is
  not released; the write check of the skills checks them now.
- The premise check of an outline reports two more kinds of finding: a point that gives an example, a
  definition or a result which nothing before it asks for (#141), and two neighbouring paragraphs of which
  the first does not lead to the second (#140). The obligation of the group `motivation` stays a gap: it is
  about the propositions of a ledger, and a record cannot say yet which obligation it covers (#62).
- When it drafts an outline, `prop-outline-draft` asks once what the article promises its reader and where each
  promise is kept, and writes the answers as `opens` and `discharges` (#52, #140).
- `propositions:prop-proofread` has a seventh procedure, the readings for the obligations table, described in
  `docs/READINGS.md`: whether a proposition contradicts another one (`proofread:contradiction`, #61), whether the
  structure sidecars say what it does in the text (`proofread:structure`, #66), whether it reports a result of the
  manuscript's own data in a ledger that does not say so (`proofread:profile` and `proofread:data-class`, #70), and
  whether a method section interprets results in a ledger with the default profile (`proofread:interpretation`,
  #222). A fresh reader answers, a second model repeats the reading without seeing the first, and each leaves a
  verification record for each proposition. The five entries of the obligations table were gaps and now name these
  checks. `consistency.no-contradiction` and `index.profile-fits-manuscript` are decided for each proposition
  instead of the article, because a record is about one proposition. `propositions obligations` counts a favourable
  record only when it names everything it read: the files of the manuscript, the sidecars, and for contradictions
  every proposition that shares something with it. The reading of contradictions waits for the release of the next
  command; the others run now.
- `propositions comparison-groups` lists the propositions worth comparing for a contradiction, in groups with the
  reason of each: those that list the same mathematical object, a proposition with those that cite it, and those
  whose artifacts name the same file (#61). The number of groups does not follow the number of pairs. A group of
  more than 20 propositions (`--largest`) is left out and named, and so is every proposition that is in no listed
  group. A connective or a reference without `asserts` is listed apart, for the reader to say whether it states
  anything. It judges nothing. In the source at 0.9.0, which is not released, so no skill calls it.

### Fixed

- `flow`: a run of the six skills on a complete made-up article with two appendices found fourteen places without a rule
  or with two that disagree (#178). An abstract is outside the flow; an assumption, a step of a method, an environment and a
  statement about a figure have a role; a finding can be answered by a position added for it; a range of ideas follows the
  order of `FLOW.md`. `flow:flow-revise` proposes the notes for paragraphs, takes the comments of one message one by one,
  carries the sources of a content that moves, and gives a reason only where the flow holds one. `flow:flow-approve` says
  that a bare "yes" is not recorded and names the ideas without a paragraph note. `flow:flow-sync` lists what else says what
  a changed position said, asks about each environment by name and records its change in `WRITING.md`. `flow:flow-write`
  keeps a locator in text that is kept, and the sentence check does not ask the body of an environment for one proposition.
- The Swift commands end a `verbatim`, `lstlisting` or `comment` environment at `\\end{verbatim}`, a backslash
  before the command, as LaTeX and the Python tools do (#68). They took it for a line break and passed over
  the rest of the file, its `\input` and `\section` commands included. In the source at 0.9.0, which is
  not released.
- An outline derived from a manuscript (`prop-outline-draft`) no longer holds a made-up sentence where the
  manuscript gives nothing to state one from (#89). For a section that is a heading with nothing under it, and for a figure, a table or another block
  whose content was not read and that has no caption, it asks the author, together with what it asks for a
  section that was not read, and stops when the author gives none. A caption that was read is enough.
- The list of ledgers that an outline skill shows writes a character that turns the direction of text or
  breaks a line, in the file name a ledger gives, as its code (#89). With the shell and `jq` commands it was
  printed as it stood, so one name could read as another. The plugin's tool did this already.
- `propositions phrasing --help` and `propositions outline length --help` print the help of those two
  commands; they printed that of the whole tool and of `outline` (#230). The help is now looked up in the
  list of commands the parser reads, and a test asks every command of that list for its help. In the
  source at 0.9.0, which is not released.
- The command blocks of ten skills, and of the file `prop-status` and `prop-all` share, no longer rely
  on shell variables of an earlier Bash call, which is a new shell each time: `scripts-and-paths.md`
  says which lines begin every call, and a stage directory is printed when it is made. The checks at
  the end of `prop-next`, `prop-structure` and `prop-annotate` that no file changed compare with a
  fingerprint kept in a file; before, two empty variables could compare as equal. `prop-audit` no longer reads its manuscript directory from `$1`, which is always empty (#79).
- `propositions placement --jsonl <ledger>` warns about a hypothesis opened in a discussion section
  and an interpretation in a method section (#60). It reads the section roles, the commitments a
  proposition opens and its `claim_type`. A warning does not fail the command. What cannot be read is
  listed as not checked, by id, and the command then exits with 1: a ledger with the default profile
  has no claim type for an interpretation, so its method sections have to be read. The command is in the
  source at version 0.9.0, which is not released: `hooks/cli.lock` still pins 0.8.1, so no skill runs
  it.
- `refresh-prop-locations.py` finds the delimiter lines of a proposition whose text differs from the
  manuscript only in a comment or a label it leaves out, in white space or in its line breaks. Such a
  location was written without them, also when the stored one had been right (#156).
- The obligations table names a check, `placement:hypothesis` and `placement:interpretation`, for the
  two obligations of discussion and method sections, which were gaps (#60). For a ledger with the
  default profile the obligation of method sections is an entry of its own, a gap that needs a
  reading (#222).
- `refresh-prop-locations.py` no longer takes the word "display" or "environment" in the manuscript for a
  delimiter: a proposition that begins with `\[` was placed one line early when that word stood right before
  its formula and the `\[` was gone (#158).
- `refresh-prop-locations.py` no longer takes the token after `\string` for a delimiter: a line that
  ends with `\string\[` typesets the two characters and opens no display (#157).
- `refresh-prop-locations.py` reads the text of a box in a formula by the same rules as other text: its
  comments are comments, and a display inside a `\parbox` is one. It skips a comment between a command
  and its argument, and knows nine more text boxes (`\fbox`, `\makebox`, `\framebox`, `\parbox`,
  `\textup`, `\textsc`, `\textsl`, `\textmd`, `\shortintertext`) (#159). Propositions after or inside
  such text no longer lose their closing line.
- `validate-tschema.py` no longer stops with a traceback when a source path holds a NUL character. It
  reports the source as one that cannot be read (T4) (#96).
- `validate-tschema.py` reports a source path that is a loop of symbolic links as a source that cannot
  be read (T4). Before Python 3.13 it stopped with a traceback (#240).
- A replacement in another ledger that cannot be used is reported with its cause: the ledger is not
  there or cannot be opened, or a line of it cannot be parsed, with the line number (#135). In the
  source at 0.9.0, which is not released.
- The checks of a rewrite judge a staged file by the bytes they read, which `write commit` writes,
  also when the file was replaced by a symbolic link in between (#135). In the source at 0.9.0,
  which is not released.
- An included file is known by the name the `\input` writes, as in the ledger validator (#154). With
  `\input{Chapter}` and a file `chapter.tex` the validator took `Chapter.tex` in a location and the
  commands took `chapter.tex`, so no location suited both. The commands now take either on a volume
  that ignores letter case, and `revise relocate` writes the one the validator takes. In the source
  at 0.9.0, which is not released.
- Two more checks of a rewrite no longer ask the disk about a staged file after it was read (#242). A
  staged file that the text includes in another letter case is found when the file is gone since, and
  a staged ledger replaced by a symbolic link does not make the ledger it leads to count as this one.
  In the source at 0.9.0, which is not released.
- `propositions outline length` counts a paragraph once when two traced propositions of it write its
  file in two ways, as `Part.tex` and `part.tex` or through a symbolic link (#246). A location in
  `MAIN.tex` is no longer placed in an included `main.tex` that the `\input` writes as `Main`. In the
  source at 0.9.0, which is not released.
- `validate-verification.py` and `proofread-to-verification.py` take only a calendar date (#182): an ISO
  week date such as `2026-W01-1` passed, and could then count as the newest record. A ledger line that
  is JSON but no object is an input error (exit 2) in every script that reads the ledger with the
  validator's loader; some ended in a traceback. A checklist line whose mark is not one of the four
  stops the conversion whatever its length; `[ok]` was passed over in silence.
- Two sentences of `tschema-check` say what the validator and the skill do (#182): `drift_type` of a
  problem record takes any of the ten drift types, and the search for phrases of failed verification
  leaves out `%` comments in a `.tex` file only.
- The ledger validator and `refresh-prop-locations.py` read the `\input` tree by the rules of the Swift
  commands (#94). They passed over the inputs after a commented-out `%\begin{comment}` and after a
  `%`, a `\begin{comment}` or the like that `\verb`, `\Verb`, `\mintinline`, `\string` or `\url` only quotes, those beside an environment
  that begins and ends on one line, and those beside an import macro; so the propositions of those files
  counted as outside the manuscript. For a manuscript with such a line, a file that was not read before
  can now give findings, a missing file stops the run with exit code 2, and the check of the sections no
  proposition covers names more sections.
- `prop-proofread`: a proposition whose text holds a line break stays on one line of the checklist, where
  each run of white space becomes one space before the 80 characters are counted.
  `proofread-to-verification.py` no longer ends a checklist line at a character that is white space and no
  line end, such as U+2028; a second entry on such a line is now an error, and other older checklists
  convert as before. The layer E6 compares each proposition
  with its own test, also when its claim is made only once. When `readers/` of a flow is a symbolic link,
  no agent is dispatched and no report is saved, and the author is told (#213).
- The `propositions` plugin holds `docs/SCHEMA.md`, the schema that `prop-onboard` copies into a new ledger; an
  installed plugin had no such file, so the step could not be done (#163, #210). It is the file of the repository
  root, byte for byte, and a test compares the two. A ledger that exists still goes by its own copy.
- `propositions flow`: of lines of `SOURCES.md` in another order than `FLOW.md`, the fewest that have to move
  are reported, each of them, and no longer the first one only; a section line that is missing is named
  wherever it belongs. A function point other than the two of the format is a format problem, and an
  empty directory argument is a wrong argument (#255). `flow check` and the three commands of the
  renumbering share these. They are in the source at 0.9.0, which is not released.
- `propositions flow`: two ids outside the form that look alike and have other bytes are no longer reported as
  one id carried twice; `--help` of `renumber` and `renumber-check` says more exactly what stops a write, what
  is kept when one fails and which approval entry stops the check (#187).
- `check-extraction-coverage.py` no longer reports `\addcontentsline` with its three arguments as
  uncovered text, and lists a step heading of a proof as excluded instead: a line that begins a
  paragraph inside `proof` and holds only `\emph{…}` or `\textit{…}` ending in a period or a colon (#214).
- The outline skills (#89): a line of the approvals file whose string has no end no longer takes seconds to be
  refused; what an append that failed left in that file is not called a change by hand; the abstract of an
  apa7 manuscript, which stands before `\begin{document}`, is read; and the files of a manuscript that is
  compiled from the root of the repository are found, when none of its includes names a file that
  is there from the directory of the main file; `propositions write` still refuses such a manuscript.
- `audit-code-manuscript.py`, the code pass of `prop-audit`, stops with exit code 2 and names the file when
  a script or a document under `docs` cannot be read (#225). It ended in a traceback with exit code 1, which
  `run-audit.sh` took for findings, so the report showed the pass as clean. A script that declares another
  encoding is read in it; one that declares an encoding Python does not know, or that the system does not
  let the pass read, gave a warning or was read as UTF-8, and now stops it.
- The same pass takes the keys of every type of bibliography entry for keys, as `propositions audit
  citations` does (#226). The key of a `@software`, `@dataset`, `@thesis` or `@report` that a document names was
  reported as a name missing from the code. A key in the body of a `@comment`, or of an entry that is never
  closed, no longer counts, so a document that names it can now give a definite finding.
- `refresh-prop-locations.py` no longer moves or shortens a right location when the same text stands nearby,
  or when the text differs from the manuscript in anything else that the comparison with the ledger
  ignores (#248): `equation*` or `$$` for `equation`, `lemma` for `theorem`, an optional argument, `\qquad`,
  `\,`, `&`, `\\`, `\item`, `\noindent`, `α` for `\alpha`, an empty line between items, or a label written
  `\label {eq}` or with braces inside. Of several places it takes the nearest that holds the delimiters of the
  proposition too, unless that one starts 40 lines or more from the nearest place that holds the words. Two
  equal texts exactly 40 lines apart are told apart. A label between two printed parts of the text is still refused, with a message.
- The same script does not carry out the two tokens of `\let`, so that `\let\quotecs=\string` before a display
  does not hide its first line, and it gives an empty line after `\string` to `\string`, as TeX does (#250).
- The same script reads the argument of `\nolinkurl` as that of `\url` (#252). A width or an optional argument
  that never closes is looked for up to the next empty line, not to the end of the file.
- `propositions revise relocate` finds a sentence that has a line of comment between two of its lines (#196).
  Until now it reported the proposition as missing, whether its text held the comment line or left it out,
  while R1 and the coverage check found both. The schema now says which form is right, in the field `text`:
  a line that is all comment inside the sentence is left out, as LaTeX reads it. A row of an earlier
  ledger that holds the line keeps its text where the same line stands in the manuscript, and otherwise
  gets the text without it. `propositions overlap` reads such a sentence in the same way. A comment at
  the end of a line of text is read as before. In the source at 0.9.0, which is not released.

### Changed

- The guard of the obligations table is Swift, `ObligationGuard.swift` and its tests, and the pytest cases
  `test_obligations_…` are gone (#95). It reads the vocabularies from the lists of the Swift validators and
  the table with the reader of `propositions obligations`, so it no longer needs PyYAML. Every refusal has a
  case that fails when the guard no longer reports it; eleven had none when #47 counted them. The Swift rule
  loses its third exception.
- `flow`: open rule questions are decided and written (#179). Words of the author that settle a conflict and also ask
  for a change follow one rule; one of two items for a position can be kept; a finding of severity `HIGH` is answered
  at a point as at a position. "The tree is in place" now has a test in `prop-annotate`, by two scripts it already
  runs. In `docs/RELEASE-FLOW.md` the rules for the changelog section come before the tag, as step 3.
- `flow`: while version 1 holds content that is not yet settled and has had no reading, `flow:flow-draft` and
  `flow:flow-status` name `flow:flow-revise` as the next step, and `flow:flow-revise` records the author's word on it
  also when no position changes (#202).
- `flow`: a flow written in an earlier format is not converted. `flow:flow-draft` takes it as a base text for a new flow
  at version 1, and `docs/FLOW.md` says what is carried over (#178).
- The Swift commands have one list of the LaTeX commands and environments whose text is not carried out
  (#158); the reader of the input tree and the reader of the audits each had their own. The audits,
  `cite-check` and `single-sentence-paragraphs` now take what `\Verb` and `\mintinline` quote, and the token
  after `\string`, for text, so that `cite-check` lists a citation after `\Verb|50%|`, which it named as not
  read before; and no command follows an `\input` that `\let` names (`\let\read=\input`):
  those that say which files were not read name each use of the new name.
- The descriptions of `prop-annotate`, `prop-next`, `prop-status`, `prop-all` and `prop-reorganize` send a
  request to outline or reorder the paper to `prop-outline-draft`, and those of `prop-outline-draft` and
  `prop-outline-revise` send the order of the ledger's lines to `prop-annotate` (#82).
- `prop-audit` decides which directory the code pass reads before it runs. A manuscript with no
  analysis code is audited against an empty directory that the skill makes, and the report says so;
  before, the skill told it to point `--code-root` at any existing directory. Analysis code that is
  not in `.py` files is reported as not checked, and a name that it defines is no longer filed as a
  finding (#64).
- With no ledger to go by, the outline skills propose the directory that `prop-onboard` would propose
  for the ledger, also for a manuscript in a directory that holds one of its versions, and
  `prop-onboard` offers a directory that already holds the outline of the manuscript (#83). The place
  is never outside the outermost repository, and one that holds the ledger or the outline of another
  manuscript is not proposed. `prop-onboard` keeps a README that is already there and replaces an old
  copy of the schema or the extraction prompt; the listing says which before anything is written.
- A sentence that `prop-fix` or `prop-clarify` adds goes into a paragraph that is already there, and
  a paragraph of its own needs a reason shown with the change. `prop-write` does not write a paragraph
  of one sentence by default (#219).
- `prop-fix` takes a fifth kind of input, the body paragraphs of one sentence that the author lists,
  and says for each whether it joins the paragraph beside it, joins the paragraph that leads to the
  definition or result it explains, or stays, with the reason (#219).
- The release procedure checks what it used to leave to the reader: `swift test` fails while a changelog
  section has no contract statement, a version of a plugin has no section, or an earlier version has no
  tag, and step 4 asks the remote for the tag. It also says what to do when one of them was forgotten,
  and when a `<plugin>--v<X.Y.Z>` tag is needed (#192). The manifest of `flow` names its author.
- `prop-proofread`: the walk of an empirical manuscript reads all ten layers. It has two passes: E6, E8 and E10
  are read across propositions, and no line is marked before that. `[x]` in Mode B now stands for E1 to E10 and
  the location. The layer L5 has a test for each evidence class. The obligations table counts E8, E9 and E10 as
  checks (#57). The layers L1, L2, L3 and L5 of an empirical section are read in a second walk with a checklist of
  its own, `.proofread/ledger/<file>.md`; `prop-fix` takes its findings too, and it is not converted to
  verification records: `proofread-to-verification.py` refuses it. The empirical walk reads the propositions of
  the classes `measured`, `tested`, `descriptive` and `not_computable` and marks any other `[-]`. `prop-fix` has
  a route for E9 and E10. For the obligations table, a record on E6, E8 or E10 has to name the files of the
  manuscript.
- The description of `prop-proofread` fits in the 1,536 characters that the skill listing shows, so the
  sentences that send a request to `prop-fix`, `prop-clarify` and the `flow` skills are read there. The
  phrases a user says are the same (#232).
- The README of the `flow` plugin: without a draft the flow is laid out first, from the author's plan, whether or not
  the content is settled; and it says what "the sources" are, and what a source line shows when there is no ledger
  (#201). The purpose of the specification `flow-skills` names both orders of writing (#200). The checks of these
  texts find a phrase over a line break and do not take a heading for an opening (#203).
- The README of each plugin gives the line that installs it in one step (#217). Installing `flow` also
  installs `propositions`.
- `docs/OBLIGATIONS.md` says what "sound" does not promise: that the article is interesting, or that its
  argument persuades. It also says why the table does not record how much the argument rests on a
  proposition. No entry of the table changed (#74).
- No skill of any plugin lists `Write`, `Edit` or `Agent` in its `allowed-tools` any longer (#85). A session
  whose permission settings ask before a file is written now asks for each file that a skill writes with
  those tools, on top of the skill's own confirmation. A run with nobody to answer, such as
  `claude -p`, refuses such a write instead of asking: allow `Write` and `Edit` in the permission
  settings before the run. Most of the skills still list `Bash`, and a Bash command can write files, so this
  narrows what runs without a question and blocks no write.
- `docs/OUTLINE.md` says how an outline and a flow of one article stand to each other, and
  `docs/OBLIGATIONS.md` how the kinds of finding of `flow-reader` stand to the groups of the obligations (#142).
- `prop-approve` says beside a section whose paragraphs do not carry it, or that has no paragraph, that an
  approval approves it like that; finds a section the author names by its heading; and shows and records
  nothing when the check stops at any step (#89). The heading of an abstract without one stays "Abstract" in
  every language.

## [0.24.5] - 2026-12-22

The repository moved from Leanist4 to ManuscriptTools (#215), and the repository and the marketplace
are now called `manuscript-tools` (#216). No plugin or skill changes its name, none is added or
removed, and the command-line binary is the one 0.24.0 pins; GitHub moved the releases with the
repository. The `flow` plugin (`plugins/flow/`) stays at 0.1.4 with the same four skills,
`flow:flow-draft`, `flow:flow-revise`, `flow:flow-approve` and `flow:flow-status`, and
`propositions:prop-proofread` still judges a flow. `tschema-check` stays at 0.1.0.

An install made under the marketplace name `propositions-projects` keeps working and keeps updating
under that name. The README's "Migration notes" give the commands that move it to the new name.

Pinned entry-point contract unchanged: no file under the root `scripts/` differs from 0.24.4, and the
files under `plugins/propositions/scripts/` and `plugins/propositions/hooks/` differ from it only in
the repository address in their messages and download URL; no report format or exit code changed.
A workflow that checks this repository out by an earlier address keeps working through GitHub's
redirect.

### Changed

- The marketplace is `manuscript-tools`: a new install is written `propositions@manuscript-tools`,
  `flow@manuscript-tools` or `tschema-check@manuscript-tools`.
- `hooks/fetch-cli.sh` downloads the CLI from `ManuscriptTools/manuscript-tools`. The addresses under
  the earlier owners and the earlier name still redirect, but only until a repository of the same
  name exists there.
- The README, the release checklist, the retirement notices of `audit-citations.py`,
  `audit-symbols.py`, `derive-paragraphs.py` and `reorder-ledger.py`, and `run-audit.sh` give the new
  address. The specification `umbrella-marketplace-layout` names the new marketplace.

### Fixed

- Eleven skills find the plugin they belong to by `${CLAUDE_PLUGIN_ROOT}` alone. They used to write
  the variable with a default value, a form that Claude Code does not replace, so the default always
  ran: the newest copy in the cache of the marketplace `propositions-projects`, whichever copy was
  running. Under another marketplace name, or when the plugin was loaded from a directory, that path
  held nothing or another version (#216).

## [flow 0.1.4] - 2026-12-18

The `flow` plugin goes to 0.1.4; `propositions` stays at 0.24.4 and `tschema-check` at 0.1.0.

Pinned entry-point contract unchanged: no file under the root `scripts/` differs from flow 0.1.3, and
the files under `plugins/propositions/scripts/` and `plugins/propositions/hooks/` differ from it only
in the repository owner named in their messages and download URL (0.24.4); no report format or exit
code changed.

### Changed

- Three documents no longer give facts that had gone out of date; no check and no skill changes.
  `plugins/propositions/rules/manuscript-jsonl-sync.md` no longer tells the reader to re-run R6 or
  to update `sentence_index` and `clause_index`, all three removed with schema v1.3 (#58).
  `CLAUDE.md` no longer gives a count of passing tests (#65). The file layout in `docs/SCHEMA.md`
  lists `verification.jsonl` (#76).
- The README of the `flow` plugin has a section "When to lay out the flow first": a flow can be laid out
  before the sentences are written or from a draft that already exists (#198, from the decision of
  #197). The README's opening paragraph no longer says that the whole flow is approved before its
  sentences are written, and points to the section. For each order the section names the skills,
  including the reading with `propositions:prop-proofread` and the approval with `flow:flow-approve`
  before the draft is revised from the flow. It gives a way of telling whether the content is
  settled, and says that content a flow laid out from a draft leaves unsettled is settled within
  version 1, before the flow is read. It marks the two questions that decide the order, and that way
  of telling, as a candidate not yet tested; the comparison planned in #152 tests the two questions
  but not that way of telling. It says that in every order the sentences are checked against the
  ledger and the sources. Known limits adds that no skill yet writes the sentences of an article from
  a flow (#189) or brings a flow back in line after its sentences change (#190). `docs/SKILLS.md`
  points to the section and lists every change `flow:flow-revise` makes within a version, the
  descriptions in `plugins/flow/.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`
  give both orders, and the opening sentence of `flow:flow-approve` speaks of a flow laid out from a
  draft. No step, check or output of any skill changes. Three requirements of `flow-skills` check part
  of this: "The flow documentation describes both orders of writing" (the section, the skills it names
  for the draft-first order, the words `not yet tested`, the two descriptions and the opening of
  `flow:flow-approve`), "The flow README settles a draft's unsettled content before the first
  reading" and "The openings of the flow README and of flow-approve give no single order".

## [0.24.4] - 2026-12-10

The repository moved from PsychQuantHsu to Leanist4 (#193). No skill is added or removed, and the
command-line binary is the one 0.24.0 pins; GitHub moved the releases with the repository.
The `flow` plugin (`plugins/flow/`) stays at 0.1.3: its skills `flow:flow-draft`, `flow:flow-revise`,
`flow:flow-approve` and `flow:flow-status`, and the flow procedures of `prop-proofread`, are unchanged.

Pinned entry-point contract unchanged: no file under the root `scripts/` differs from 0.24.3, and the
files under `plugins/propositions/scripts/` and `plugins/propositions/hooks/` differ from it only in
the repository owner named in their messages and download URL; no report format or exit code changed.
This statement was added on 2026-12-19, after the release (#208).

### Changed

- `hooks/fetch-cli.sh` downloads the CLI from `Leanist4/propositions-projects`. The old URL still
  redirects, but only until a repository of the same name exists under PsychQuantHsu.
- The README's install commands, the retirement notices of `audit-citations.py`, `audit-symbols.py`,
  `derive-paragraphs.py` and `reorder-ledger.py`, and `run-audit.sh` name the new owner. Installs
  registered as `PsychQuantHsu/propositions-projects` keep working through the redirect; adding
  the marketplace again as `Leanist4/propositions-projects` points it at the new owner.

## [0.24.3] - 2026-12-03

The `flow` plugin (`plugins/flow/`) is 0.1.3 with this release; the two plugins change together,
as the entries below say. No skill is added or removed, and the command-line binary is the one
0.24.0 pins.

Pinned entry-point contract unchanged: no file under the root `scripts/`,
`plugins/propositions/scripts/`, `plugins/propositions/hooks/` or `Sources/` differs from 0.24.2.

### Changed

Issue 170, the points the readers of 0.24.2 raised, and issue 176. On 2026-12-03 the maintainer's
instruction was 「好，現在做完」: finish what is left. How each point was changed follows the earlier
answer 「沒問題，照著你的方式改就好」. Every rule below was written by the coordinator under those two
answers. None of them is a choice the maintainer made among options, and each can be changed. The
questions these changes leave open are listed in issue 179.

`flow:flow-revise` and the format document (`plugins/flow/docs/FLOW.md`):

- When the author's words settle a conflict or withdraw a request and also ask for a change, and
  no entry of the run records those words, the part that settles or withdraws is recorded at once
  in an entry of the current version. Only that part is recorded so.
- When a new version is refused after such an entry was written, no version is started and no
  other file of the flow is changed. The reply names the entry, and its first line says that the
  settlement or the withdrawal was recorded in `DECISIONS.md`.
- When the position does not meet the request that stands, the author's words ask for a change
  and take the branch that fits it.
- An entry that `flow:flow-draft` writes, or that `flow:flow-revise` writes in one step to record
  comments, is completed when it is written; the sentence that completes an entry at the end of
  the run now excepts it.
- A line `Supersedes:` replaces, and withdraws, every item of the earlier entry for that position
  or point.
- The clause of `Read as:` is written for a changed point as for a changed position: it names
  the report and quotes the question of each finding of severity `HIGH` at `<idea id> point` that
  the change answers. A finding at a point is answered by a change under the same condition as a
  finding at a position, and a point changed after the reading for another reason does not answer
  it.

`flow:flow-approve`:

- When step 8 sends a run back to be shown again, because a value or the list of findings
  differs from what was shown, and step 3 then finds the version incomplete, the reply says
  that approval was asked for in this run and is not recorded, and which conditions do not
  hold. It gives no SHA-256 value and no list of findings, and the flow is not shown again and
  the author is not asked again. Step 8 says that step 3 decides this before anything is shown.
  The reply of step 8 itself, when a condition no longer holds as the records are read again
  before recording, is unchanged.
- The reply for a version found incomplete before approval was asked for is unchanged; the
  sentence that gives it now says that it does not apply to a run that was sent back.

The specification of the `flow` skills (`openspec/specs/flow-skills/spec.md`), in the
requirements of `propositions:prop-proofread`, the skill that judges a flow, of `flow:flow-status`
and of `flow:flow-approve`; the files of the first two skills are unchanged:

- `propositions:prop-proofread` routes a reading over the ranges of the readings still owed, as
  the format document defines them, so a report that a later line `Releases:` names is not read
  again.
- Example rows that stood under a scenario whose condition they did not meet moved to scenarios
  of their own: the rows for an appendix that holds no idea and for a flow with main sections
  (`propositions:prop-proofread` and `flow:flow-status`), and the rows for a condition that no
  longer holds after the showing (`flow:flow-approve`). No row was dropped. Rows of this kind
  that remain are listed in issue 179.

`propositions:prop-annotate`, `propositions:prop-status` and `propositions:prop-all`:

- The 100 that sends a ledger to annotation in batches counts the propositions that are not
  retired. The state table, the description of `propositions:prop-annotate` and the repository
  `CLAUDE.md` say so; the Example now reads "100 records in reading order, one of them retired"
  for the ledger that is annotated in one pass.
- In the state `no-moves`, a manuscript whose tree is in place and that lacks only its moves and
  types takes the moves-only path, and one whose tree still has a `pending` head gets one full
  annotation. Each case has its own scenario,
  and the description and the body of `propositions:prop-annotate` say that a tree with a
  `pending` head is not in place.
- When no uncovered run was left out, the author is asked nothing and no run is passed on. This
  case has its own scenario.

Releasing (`docs/RELEASE-FLOW.md`), issue 170:

- Step 3 checks, before the tag, that `CHANGELOG.md` has the section of the release and that the
  section carries the contract statement. Step 5 gives the heading of the section for each case:
  `propositions` alone or with other plugins, one other plugin, and two or more other plugins. A
  section carries one contract statement, which covers every plugin the release changes.
- `plugins/propositions/README.md` has a line `Version: <X.Y.Z>`; a test fails while it differs
  from the manifest.

Schema range, issue 176:

- The README table of schema versions has rows for 1.8 and 1.9 and states the supported range as
  up to 1.9, as the manifest and the specification `umbrella-marketplace-layout` do. A test
  fails when the README, the manifest, the specification and the marketplace description name
  different versions.
- The README row for 1.4 and `docs/SCHEMA.md` say which keys of a `retired` block the validator
  checks: the four required keys, and not the optional ones. `docs/SCHEMA.md` says that
  `reason` is a string that is not blank, as the validator requires.

Specifications:

- Thirty-seven `@trace` blocks were added, one for each requirement written since 2026-12-02 that
  had none (176 in all), and one requirement heading that stood on the same line as the end of
  the block before it is on its own line again. Requirements written before that date that have no
  block are listed in issue 67.

## [0.24.2] - 2026-12-03

The `flow` plugin (`plugins/flow/`) is 0.1.2 with this release; the two plugins change together,
as the entries below say. No skill is added or removed, and the command-line binary is the one
0.24.0 pins.

Pinned entry-point contract unchanged: no file under the root `scripts/`,
`plugins/propositions/scripts/`, `plugins/propositions/hooks/` or `Sources/` differs from 0.24.1.

### Changed

Issue 170, the items left open after 0.24.1. Shown the list of them on 2026-12-03, the maintainer
answered 「沒問題，照著你的方式改就好」: change them in the way proposed. Every rule below was written
by the coordinator under that answer. None of them is a choice the maintainer made among options,
and each can be changed. They touch `flow:flow-draft`, `flow:flow-revise`, `flow:flow-status`,
`flow:flow-approve` and `propositions:prop-proofread`, with the agent
`propositions:flow-sentence-checker`, `propositions:prop-annotate`, and the state table that
`propositions:prop-status` and `propositions:prop-all` share.

Item 5 of the sentence check (`propositions:flow-sentence-checker`, the summary in
`propositions:prop-proofread`, the format document and `flow:flow-revise`):

- An entry of `DECISIONS.md` can carry a line `Supersedes:` that names an earlier entry by its
  heading and the position or point for which it replaces what that entry asked. `flow:flow-revise`
  writes the line only from the author's words, when they settle a conflict the checker reported or
  withdraw an earlier request, in the entry that records those words. Words that ask for no change
  are recorded at once, in an entry of the current version with `Applied: none`. For item 5 the
  checker leaves out, for that sentence, every entry a later entry supersedes; when none is left,
  item 5 does not apply to the sentence. A withdrawal of an item still to do is the author's word
  to leave it.
- The cases of item 5 are taken in one order. An entry outside any conflict whose request the
  sentence does not meet gives `finding 5`, and the note also names the entries that cannot all be
  met. Otherwise entries that cannot all be met, or an entry with no words of the author for its
  change, give `cannot-tell 5`. Otherwise item 5 fails when the sentence does something none of the
  entries asks. An entry without the author's words is never counted among the entries that cannot
  all be met.
- A finding lists every item that does not hold, item 5 among them when it is item 5 that does
  not hold; `cannot-tell 5` is given only when no item fails.
- An entry that `flow:flow-revise` writes is begun and completed by one run of it, and once
  completed it is never changed or removed.
- The Examples that give a whole line of a sentence report say in their scenario that no other
  item fails, where the line assumes it.

Points that the readers of 0.24.1 found in text released before it. Each was open; none was a
choice already made:

- A reading is owed when a line `Read again in:` gives its name, no later line `Releases:` names
  it, and its report is not in `readers/`. A line `Releases:` is written by the entry whose change
  ends the range of a reading that is owed: an idea at an end of the range leaves the flow, the two
  ends change order, or they come to stand in different parts of the flow. A released name is not
  given again. The third condition of a complete version, `flow:flow-status` and the routing of
  `propositions:prop-proofread` count the readings owed.
- The format document says how the four conditions are read for version 1 as `flow:flow-draft`
  writes it, and where the words of each condition end, which are the words the skills give.
- A part of the flow that holds no idea gets no reader: a request to read it dispatches none and
  saves nothing, and a reading of the whole flow has a reader for the main sections when they hold
  an idea and one for each appendix that holds an idea.
- `flow:flow-status` and `flow:flow-approve` stop, and say which is lacking, when the directory has
  no `FLOW.md`, or has it without a `SOURCES.md` whose first line gives the version.
- Reply forms of their own: `flow:flow-draft` while it waits for the date, `flow:flow-revise` when
  it records comments without starting a version, `flow:flow-approve` on a version that is not
  complete.
- Before it records, `flow:flow-approve` reads the records again, computes the two hashes and the
  unanswered `HIGH` findings again, and decides the four conditions again. A condition that no
  longer holds comes first: no entry is written, the author is not asked again, and the reply says
  that approval was asked for and which condition fails. With the four conditions still holding, a
  hash or a list that differs from what was shown is shown again and asked again.
- A reply that examined nothing, an empty reply and an unfinished report are not saved: a
  sequential-reading report is finished when it ends with its line `Read:`, a sentence report when
  every point and position of the range has its line. The author is given the reason the agent
  gave, or shown what came back and told to run it again.
- Two entries with the same time and version: the heading of the second ends with ` (2)` after the
  version. An item of an entry is found by the entry's heading and the position or point it names;
  an entry can hold more than one item for one position or point. A `HIGH` finding at a position
  is answered by a change when the item that records the change names the report and quotes the
  question of that finding.
- What may be corrected within a version is one list, the same in the specification, the format
  document, `plugins/flow/docs/SKILLS.md` and `flow:flow-revise`: the correction of an error of
  fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a
  clause that no source supports, and a change that answers a finding of a reading of this version.
- `propositions:prop-annotate` says which path applies, and the state table leaves that choice to
  it: the path that adds only moves and types, at any length, when the tree is in place and those
  are all that is missing; otherwise one full annotation, in batches for a ledger of 100
  propositions or more or one not in reading order. The 100 counts the propositions that are not
  retired, and the state table counts them by their key.
- Scenarios that had no Example of their own action have one.

Not built: tests that run a skill against a fixed directory and a transcript. The skills are text
a model follows, so such a test needs a model run, which neither suite does.

Who accepts text that no proposition covers. `propositions:prop-extract` and
`propositions:prop-write` already said that only the author does; the state table and
`propositions:prop-annotate` now say the same. The state table lists the uncovered runs it did not
count, asks the author once, and passes on only what the author accepted; when it left no run
uncounted it asks nothing. `propositions:prop-annotate` goes on only when every uncovered run is
one the author accepted in this conversation. No file records the acceptance.

Documents:

- `plugins/propositions/README.md` names the four agents of the plugin.
- `docs/RELEASE-FLOW.md`: the release notes of a plugin version are its section of the root
  `CHANGELOG.md`, which carries the contract statement; step 4 makes the annotated tag `<plugin>-v<X.Y.Z>` that the
  releases since 0.12.0 carry. The section of 0.24.1 was written before that sentence and carries
  no statement; its contract was unchanged as well.

Left open, and listed in issue 170. These came from the check of the corrections above, and each
would add a rule: where the lines `Supersedes:` go when the same words also ask for a change and
no entry of the run records them; how a `HIGH` finding at a point, not a position, is answered by
a change; whether an entry that `flow:flow-draft` writes counts as completed; and, when the earlier
entry holds more than one item still to do for a position, whether one line `Supersedes:`
withdraws them all.

## [0.24.1] - 2026-12-03

The `flow` plugin (`plugins/flow/`) is 0.1.1 with this release; the two plugins change together,
as the entries below say. No skill is added or removed, and the command-line binary is the one
0.24.0 pins.

### Changed

Issue 170. Three kinds of change are kept apart below: the choices the maintainer made, what
answers the findings of the readers, and readings that the records did not settle.

The maintainer's nine choices of 2026-12-03:

- `propositions:prop-annotate` annotates in batches a ledger of 100 propositions or more, or one
  not in reading order; it no longer says "about 100". The state table of `prop-status` and
  `prop-all` says the same.
- `flow:flow-status` gives each of the four conditions of a version in full, in the words of the
  last section of `plugins/flow/docs/FLOW.md`; a flow with no idea before its first appendix line
  needs no reading of main sections, there and in `propositions:prop-proofread`.
- The integer of a new report under `readers/` is one more than the largest integer of the reports
  of that kind, scope and version, not one more than their count, in the format document,
  `flow:flow-revise` and `propositions:prop-proofread`. Names that lines `Read again in:` already
  give count as well, as the third group below says.
- `propositions:prop-proofread` says in its general rule that nothing is saved in the cases its
  procedures list.
- When a finding of severity `HIGH` counts as answered is written in the format document, as
  `flow:flow-approve` already read it; `flow:flow-approve` and `flow:flow-status` refer to it.
- Adding a missing unit and removing a clause no source supports are corrections within a version,
  read again like any other change made after the version's sequential reading.
- `propositions:prop-proofread` dispatches each reader in the foreground and waits for it.
- Approval stated in the message that asks for `flow:flow-approve` is not recorded, as before; it
  is a row of the skill's table, and the reply says why the author is asked again.

The maintainer's two further choices of 2026-12-03, each among options the coordinator wrote (the
label of the option chosen, then the coordinator's description of it):

- Item 5 of the sentence check, when a sentence is named by the lines `Applied:` of more than one
  entry: 「每一則都要符合」, every entry whose `Applied:` names the sentence must be met; when they
  conflict, the checker reports `cannot-tell` and it goes to the author. Not chosen: 「照最後一則」,
  the last entry alone governs, and 「先不定」. `propositions:flow-sentence-checker` and the
  specification judge the sentence against those entries together: it meets item 5 when it does
  what each of them asks and nothing that none of them asks, and when they cannot all be met the
  author decides, the line giving `cannot-tell 5` if no item fails. The summary of item 5 in
  `propositions:prop-proofread` says the same in short, and that entries that cannot all be met
  give `cannot-tell 5` unless another item fails.
- The order in which `flow:flow-status` names the next skill: 「維持：先點名 flow-revise」, the order
  as it stands, a change or an item the version owes, the sequential reading, the reading of the
  corrections, a format problem, then the author's approval. Nothing changes in the skill.

What answers the findings of the readers (a second reading of the `flow` plugin and of judging a
flow, and two readers of the change made for it):

- `flow:flow-status` asks for the directory after reading the format document and before reading
  any file of the flow, stops at a directory without `FLOW.md` with a report of its own, and names
  one skill when more than one thing is missing; a complete version that is not approved names
  `flow:flow-approve` alone. Its specification no longer names `propositions:prop-proofread` for a
  version that still owes an item.
- `flow:flow-draft` keeps the agreement when the author's next reply gives only the date, names a
  skill from all the files that appeared before writing, and reports a stop in a form of its own.
- The format document: the prefix of a position id is fixed when the position is created, and the
  id table says where a position was created; one tag of a version names every change with its
  entry; a correction is of an error of fact, of mathematics or of citation, as the specification
  says.
- `flow:flow-revise` states once which entry a tag names, and stops without a flow file or a
  version, saying which of the two it lacks.
- `propositions:prop-proofread` says what it reads of a flow to route its work, gives its
  disclosure in every reply about a flow, the question it asks included, takes the request to
  read the corrected ideas again without asking for a part, and dispatches nothing when the
  directory has no `FLOW.md`. A reading that answers a line `Read again in:` is saved under the
  name that line gives; that is not a new name.
- The sentence checker's example of `cannot-tell 5` is a point that a line `Applied:` names, with
  no entry giving the author's words for the change.
- `flow:flow-approve` says that the last row of its table shows the first of the five exclusions.
- The template decisions file holds the entry that applied version 2, and its test reads every
  entry.

Readings that the records did not settle. They are readings, not decisions:

- a name that a line `Read again in:` already gives is taken whether or not its report is in
  `readers/`, so no two lines give the same name, and a name `propositions:prop-proofread`
  computed for a report of its own is computed again when it is taken at saving (the coordinator's
  reading);
- a change of a point is an item of its own under `Applied:` that says what was changed and names
  the entry of an owed item; `<idea id> point` alone does not show a change;
- item 5 of the sentence check applies only to a sentence that a line `Applied:` names;
- two rules of item 5 are the coordinator's, not the maintainer's choice: when the entries whose
  `Applied:` names a sentence cannot all be met and another item fails, the line is the finding of
  that item and its note names the entries; when one of several entries has no words of the
  author, item 5 does not hold if the sentence fails what another of them asks and otherwise cannot
  be told. How an author's decision on a conflict, or a withdrawn entry, reaches the next check is
  not written.

### Fixed

- `flow:flow-draft` no longer names `flow:flow-revise` for a directory that holds files of a flow
  but no `FLOW.md`. It writes nothing, says which files it found and names no skill, as
  `flow:flow-status` already does for the same directory; `flow:flow-revise` has no rule for a
  directory without `FLOW.md` (issue 142).

## [0.24.0] - 2026-12-02

The marketplace publishes a third plugin, `flow` 0.1.0 (`plugins/flow/`), for the flow of an
article: its plan written as the sequence of steps a reader takes (issue 142). Its four skills lay
out a flow (`flow:flow-draft`), make its next version from the author's comments
(`flow:flow-revise`), record the author's approval (`flow:flow-approve`) and say which version a
flow is at and what it still lacks (`flow:flow-status`). It depends on `propositions` and changes
none of its files. It ships no executable code: its skills check the files of a flow by reading them
and say in their output that no command checked them. Two of the four conditions of a complete
version concern readings: the main sections and each appendix of the flow have been read from the
top by readers who had read no earlier version, and every change made to `FLOW.md` after that
reading has been read again by another reader, one reading for each part of the flow that holds a
changed idea; the entry of `DECISIONS.md` that records such a change names, in one line
`Read again in:` for each part, the report that reading is saved as. An entry of `DECISIONS.md` is
headed by its date, the time of day with its UTC offset only when the conversation gives it, and
the version; no skill guesses a time or runs a command for one. Judging a flow is done by
`propositions:prop-proofread`, which this version of `propositions` extends.

### Added

- `propositions:prop-proofread` judges a flow with two more procedures, so that it hosts five: the
  sequential reading, in which a reader who has not seen the flow reads it from the top and reports
  findings of eight kinds, and the sentence check of every point and position of a range of ideas
  against five items. It saves their reports under `readers/` of the flow and changes no other
  file of the flow. A reading that answers a line `Read again in:` is saved under the name that line
  gives; when that name is already taken, the skill says that the reading has been made and saves
  a further one, under the next free integer, only when the author asks for one. A reply that is not
  a finished report, such as an empty one or a reading that does not end with its line `Read:`, is
  not saved: the author is shown what came back and told that it is to be run again.
- Two agents that only read, dispatched by those procedures: `propositions:flow-reader`, which
  reads the main sections, one appendix or a range of ideas, and
  `propositions:flow-sentence-checker`.
- `plugins/propositions/docs/SKILLS.md` has a row for a flow, and `plugins/flow/docs/SKILLS.md`
  gives the skill that answers each request about a flow.

Pinned entry-point contract unchanged: no root `scripts/` path, report format or exit code changed.

## [0.23.0] - 2026-12-02

The nine skills of the `propositions` plugin are divided into eighteen, one for each request a user
makes (issue 165). `plugins/propositions/docs/SKILLS.md` lists them by what they work on.

### Added

- `propositions:prop-validate` also runs the validator of verification records,
  `validate-verification.py`, when the ledger directory holds `verification.jsonl`.

### Changed

- `propositions:prop-proofread` no longer fixes anything after the walk over the ledger: it records
  its findings, and fixing the ones the author names is `propositions:prop-fix`.
- The readability sweep of a section, now a procedure of `propositions:prop-proofread`, lists where a
  reader stalls and rewrites nothing; rewriting the stalls the author names is
  `propositions:prop-fix`.
- Reporting how far a manuscript has got and running its next steps are two skills:
  `propositions:prop-status` reports the state and invokes no skill, and `propositions:prop-all` runs
  the next steps.

### Removed

- The skill names `prop-ledger`, `prop-construct`, `prop-construct-batch`, `prop-outline`,
  `prop-analyze`, `prop-clarity-audit` and `prop-manuscript-audit`, and the labels Operation A,
  Operation B, Operation C and Operation D of the ledger skill. Typing a removed name gives no
  skill; there is no redirect. The table below gives, for each removed name and each of its modes
  or operations, the skill that now does it, together with the two parts that left skills that
  keep their names.

| Old skill | Mode or operation | New skill |
|---|---|---|
| `prop-ledger` | Operation A: validate the ledger (R1-R13), with the citation-direction check (`cite-order`) | `propositions:prop-validate` |
| `prop-ledger` | Operation B: refresh the locations that drifted | `propositions:prop-sync` |
| `prop-ledger` | Operation C: extract (it already pointed to the extraction skill) | `propositions:prop-extract` |
| `prop-ledger` | Operation D: onboard a manuscript that has no ledger | `propositions:prop-onboard` |
| `prop-construct` | annotate mode | `propositions:prop-annotate` |
| `prop-construct` | explain mode | `propositions:prop-structure` |
| `prop-construct` | next mode | `propositions:prop-next` |
| `prop-construct` | write mode, including writing from an approved outline record | `propositions:prop-write` |
| `prop-construct` | reorganize mode | `propositions:prop-reorganize` |
| `prop-construct-batch` | the batched path (reading order, split, subagents, merge) | `propositions:prop-annotate` |
| `prop-construct-batch` | moves only | `propositions:prop-annotate` |
| `prop-outline` | derive | `propositions:prop-outline-draft` |
| `prop-outline` | draft | `propositions:prop-outline-draft` |
| `prop-outline` | revise | `propositions:prop-outline-revise` |
| `prop-outline` | check (the premise check) | `propositions:prop-proofread`, and `propositions:prop-approve` before it shows an outline for approval |
| `prop-outline` | approve | `propositions:prop-approve` |
| `prop-outline` | status | `propositions:prop-status` |
| `prop-analyze` | determine the state, and the read-out | `propositions:prop-status` |
| `prop-analyze` | act on the state | `propositions:prop-all` |
| `prop-clarity-audit` | reactive: the passage the author points at | `propositions:prop-clarify` |
| `prop-clarity-audit` | proactive: sweep a section for stumbles | `propositions:prop-proofread` (the readability sweep lists them), then `propositions:prop-fix` for the ones the author names |
| `prop-clarity-audit` | organize: tidy a long passage | `propositions:prop-clarify` |
| `prop-manuscript-audit` | the audit: run it, read the report, triage each item | `propositions:prop-audit` |
| `prop-extract` | revision mode: bring the ledger up to a revised manuscript | `propositions:prop-sync` |
| `prop-proofread` | Step 5: ship the fixes | `propositions:prop-fix` |
