---
name: prop-structure
description: >-
  Say how the sentences of this paragraph relate, from the structure sidecars beside a
  propositions ledger (explain): what each sentence does, which sentence it hangs on and by which
  relation, read out by the plugin's tool and then in plain language, for a paragraph, a section
  or one sentence with every link it has beyond its paragraph. It describes and does not judge,
  and it writes nothing. Use whenever a user asks how the sentences of a paragraph or section
  connect, what each sentence does or which sentence it hangs on ("這段句子之間是什麼關係",
  "每一句在做什麼、掛在哪一句", "句子和句子怎麼接的", "how do the sentences of this paragraph relate",
  "explain how these sentences relate", "這句跟哪些句子有關", "what does this sentence connect to") —
  even if they never name this skill. Invoke it before opening the manuscript or the sidecars: it
  finds them itself and has the tool that reads them out, so do not parse structure.json or
  discourse.jsonl by hand. Not for splitting text into propositions (/propositions:prop-extract),
  annotating a manuscript whose sidecars are missing (/propositions:prop-annotate), or what the
  next sentence should do (/propositions:prop-next).
allowed-tools:
  - Read
  - Bash
  - AskUserQuestion
---

# Structure — how the sentences of a paragraph relate

The sidecars exist; say how the sentences of a paragraph or section relate. "這段句子之間是什麼關係" /
"explain how these sentences relate" means this skill.

## Resolve scripts and paths

First read `${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md` (the scripts, `LEDGER`
and `MAIN`, and what to do when there is no ledger). When it cannot be read, stop and name the
file that is missing; do not rebuild its text.

Resolve the plugin root, then run the lines of "The scripts" in `scripts-and-paths.md` in the
same call, with this skill's own line after them:

```bash
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}"
# here the lines of "The scripts" in scripts-and-paths.md, then:
for f in "$EXPLAIN" "$LINKS"; do [ -f "$f" ] || { echo "missing $f"; exit 2; }; done
```

Establish `LEDGER` and `MAIN` as `scripts-and-paths.md` says.

Each Bash call is a new shell: begin every call below with the lines that "The lines that begin
every call" of `scripts-and-paths.md` names.

If `LEDGER/_meta.json` is missing, the manuscript has no ledger: point to
`/propositions:prop-onboard`, then `/propositions:prop-extract`.

## Explain

### E1 — Preconditions: sidecars for this text

```bash
[ -f "$LEDGER/structure.json" ] && [ -f "$LEDGER/discourse.jsonl" ] || echo "no sidecars in the ledger directory"
```

If either file is missing, say that the sidecars are missing and offer `/propositions:prop-annotate`. Write
nothing and stop here. Otherwise fingerprint every file this skill must leave alone:

```bash
RUN=$(mktemp -d "${TMPDIR:-/tmp}/prop-structure-XXXXXX") && echo "RUN=$RUN"
shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl" > "$RUN/before.sha256"
```

### E2 — Find the paragraph or section

Take the paragraph id or section id if the user gave one; a heading gives a section id through
`sections` in `structure.json`. If the user quotes a sentence, look for a short phrase of it
without markup:

```bash
PHRASE='<short phrase of the sentence>'
python3 "$EXPLAIN" --jsonl "$LEDGER/main.jsonl" --all --format json | python3 -c '
import json, sys
for par in json.load(sys.stdin)["paragraphs"]:
    if any(sys.argv[1] in p.get("text", "") for p in par["propositions"]):
        print(par["id"], par["section"], par["section_heading"])
' "$PHRASE"
```

If this finds nothing, or several paragraphs and the request does not say which, ask once.

### E3 — Run the tool and show its output

```bash
ID='<paragraph id or section id>'
python3 "$EXPLAIN" --jsonl "$LEDGER/main.jsonl" --paragraph "$ID"   # or --section "$ID", or --all
```

Show the output as it is. Each line gives the position, what the sentence does, and what it
hangs on with the relation in plain words and by name. Indentation is depth in the paragraph's
tree. `段根` marks the paragraph's root, `未標` a sentence with no `move`, and `另：` an `also`
entry. Exit 2 prints why: an unknown id, version 1.0 sidecars, sidecars that fail S1, S2, S3 or
S5, or PyYAML missing. Report the message and do not repair anything here; `/propositions:prop-annotate`
converts or fixes the sidecars.

For one sentence ("這句跟哪些句子有關", "what does this sentence connect to"), also run:

```bash
POSITION='<position of the sentence>'
python3 "$LINKS" sentence --jsonl "$LEDGER/main.jsonl" --at "$POSITION"
```

It lists every link of that sentence beyond its paragraph too: its head and the sentences that
hang on it, the sentences before and after it, `also` entries, citations both ways, and the
commitments it keeps or opened. Each line says the kind, the other sentence, the relation and
whether the other end is in the same paragraph, the same section or another section. To see
how often a move is followed by another across the reference manuscripts, and which moves have
never been seen after it, use `python3 "$LINKS" catalog --from <move> --kind next --unseen`;
say that these are observed counts from two manuscripts, not rules.

### E4 — Say it in plain language

Below the output, say:

1. **What the paragraph does**, from its `type` and the moves of its sentences.
2. **Which sentence the others hang on**: the root, the sentences that hang directly on it, and
   any longer line under them, by position.

For a section, do this for each paragraph and add how the paragraphs hang on each other. Say only
what the output and the sentences support. If the sentences show `未標` or the paragraph has no
type, say that those labels are missing and that what you say about the paragraph is your own
reading of the sentences, and offer `/propositions:prop-annotate`. This skill describes the paragraph; it does
not judge it.

### E5 — Leave every file untouched

```bash
shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl" | diff "$RUN/before.sha256" - \
  || echo "a file changed in explain mode, or the first fingerprint is gone — stop and report"
```

This skill writes nothing: not the manuscript, not the ledger, not the sidecars.

## Report

- **Explain**: the tool's output, the plain-language reading, and the fingerprint check.
