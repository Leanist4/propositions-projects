"""Verification-record sidecar: format, validator, proofread conversion (#12).

The ledger decomposes a manuscript; it does not say whether a claim is true.
Verdicts from external methods live in `verification.jsonl` next to the
ledger, one record per (proposition, method) verdict.
"""

from __future__ import annotations

import importlib.util
import json
import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).parent.parent
SCRIPTS = REPO_ROOT / "plugins" / "propositions" / "scripts"
VALIDATE = SCRIPTS / "validate-verification.py"
CONVERT = SCRIPTS / "proofread-to-verification.py"


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


vv = _load("validate_verification", VALIDATE)
pv = _load("proofread_to_verification", CONVERT)

ID_A = "01910b9c-d4f0-7000-8000-0123456789ab"
ID_B = "01910b9c-d4f0-7001-8000-0123456789ab"
ID_C = "0192aaaa-0000-7000-8000-000000000000"
LEDGER_IDS = {ID_A, ID_B, ID_C}
LEDGER = [{"id": ID_A, "text": "First claim holds for all n."},
          {"id": ID_B, "text": "Second, define the operator T."},
          {"id": ID_C, "text": "Third remark on\n  notation."}]


def rec(prop_id=ID_A, method="lean", status="supported", checked_at="2026-09-25",
        evidence_ref="proofs/Main.lean:thm_a", **extra):
    r = {"prop_id": prop_id, "method": method, "status": status,
         "checked_at": checked_at, **extra}
    if evidence_ref is not None:
        r["evidence_ref"] = evidence_ref
    return r


def codes(records, ledger_ids=LEDGER_IDS):
    lines = [(i + 1, r, None) for i, r in enumerate(records)]
    errors, warnings = vv.check_records(lines, ledger_ids)
    return [e[0] for e in errors], [w[0] for w in warnings]


def write(tmp_path, records, ledger=LEDGER):
    ledger_path = tmp_path / "main.jsonl"
    ledger_path.write_text("".join(json.dumps(p) + "\n" for p in ledger))
    sidecar = tmp_path / "verification.jsonl"
    sidecar.write_text("".join((r if isinstance(r, str) else json.dumps(r)) + "\n"
                               for r in records))
    return sidecar, ledger_path


def run_validate(sidecar, ledger):
    return subprocess.run([sys.executable, str(VALIDATE), "--records", str(sidecar),
                           "--ledger", str(ledger)], capture_output=True, text=True)


# ---- Verification record format ----

def test_several_methods_on_one_proposition_are_valid():
    errors, _ = codes([rec(method="proofread", evidence_ref=".proofread/main.md:L12"),
                       rec(method="lean")])
    assert errors == []


def test_empty_sidecar_is_valid(tmp_path):
    sidecar, ledger = write(tmp_path, [])
    assert run_validate(sidecar, ledger).returncode == 0


def test_missing_required_key_is_v1():
    r = rec()
    del r["checked_at"]
    assert codes([r])[0] == ["V1"]


def test_malformed_json_is_v1(tmp_path):
    sidecar, ledger = write(tmp_path, ["{not json"])
    r = run_validate(sidecar, ledger)
    assert r.returncode == 1 and "[V1] L1" in r.stdout


# ---- Method and status vocabulary ----

def test_custom_x_method_accepted():
    assert codes([rec(method="x-monte-carlo")])[0] == []


def test_unknown_method_rejected_with_allowed_values(tmp_path):
    sidecar, ledger = write(tmp_path, [rec(method="leanprover")])
    r = run_validate(sidecar, ledger)
    assert r.returncode == 1
    assert "[V3] L1" in r.stdout and "proofread" in r.stdout and "x-" in r.stdout


def test_unknown_status_rejected():
    assert codes([rec(status="proved")])[0] == ["V3"]


# ---- Validator checks ----

def test_dangling_proposition_id_is_v2(tmp_path):
    sidecar, ledger = write(tmp_path, [rec(prop_id="0199ffff-0000-7000-8000-000000000000")])
    r = run_validate(sidecar, ledger)
    assert r.returncode == 1 and "[V2] L1" in r.stdout


def test_bad_date_is_v4():
    assert codes([rec(checked_at="2026-02-30")])[0] == ["V4"]
    assert codes([rec(checked_at="25/09/2026")])[0] == ["V4"]


def test_verdict_without_evidence_is_v5(tmp_path):
    sidecar, ledger = write(tmp_path, [rec(evidence_ref=None)])
    r = run_validate(sidecar, ledger)
    assert r.returncode == 1 and "[V5] L1" in r.stdout
    assert codes([rec(evidence_ref="  ")])[0] == ["V5"]


def test_not_attempted_needs_no_evidence():
    assert codes([rec(status="not_attempted", evidence_ref=None)])[0] == []


def test_duplicate_record_is_v6_warning_only():
    errors, warnings = codes([rec(), rec()])
    assert errors == [] and warnings == ["V6"]


def test_usage_error_exits_2(tmp_path):
    r = subprocess.run([sys.executable, str(VALIDATE), "--records", str(tmp_path / "nope.jsonl"),
                        "--ledger", str(tmp_path / "nope2.jsonl")], capture_output=True, text=True)
    assert r.returncode == 2


def test_ledger_untouched_by_sidecar(tmp_path):
    # validate-propositions.py never reads verification.jsonl.
    src = (SCRIPTS / "validate-propositions.py").read_text()
    assert "verification.jsonl" not in src


# ---- Cross-method disagreement report ----

def test_lean_supports_proofread_partial_is_reported(tmp_path):
    records = [rec(method="lean", status="supported"),
               rec(method="proofread", status="partial", evidence_ref=".proofread/m.md:L3")]
    found = vv.disagreements(records)
    assert found == [(ID_A, {"lean": "supported", "proofread": "partial"})]
    sidecar, ledger = write(tmp_path, records)
    r = run_validate(sidecar, ledger)
    assert r.returncode == 0
    assert "disagreement" in r.stdout and "lean=supported" in r.stdout and "proofread=partial" in r.stdout


def test_latest_record_wins_within_a_method():
    records = [rec(method="cas", status="refuted", checked_at="2026-09-01"),
               rec(method="cas", status="supported", checked_at="2026-09-20"),
               rec(method="lean", status="supported")]
    assert vv.disagreements(records) == []


def test_same_day_later_line_wins():
    records = [rec(method="cas", status="supported", checked_at="2026-09-20"),
               rec(method="cas", status="refuted", checked_at="2026-09-20", evidence_ref="cas/run2"),
               rec(method="lean", status="supported")]
    assert vv.disagreements(records) == [(ID_A, {"cas": "refuted", "lean": "supported"})]


def test_unresolved_is_not_a_disagreement():
    records = [rec(method="lean", status="supported"),
               rec(method="cas", status="unresolved", evidence_ref="cas/run1")]
    assert vv.disagreements(records) == []


# ---- Proofread checklist conversion ----

CHECKLIST = f"""# Proofread — main.tex

## sec:intro

- [x] **P001** `{ID_A}` [claim] @L10-L12 — "First claim holds…" (asserts: 1, cites: 0)
- [~] **P002** `{ID_B}` [definition] @L14-L15 — "Second, define…" (asserts: 2, cites: 1)
- [-] **P003** `{ID_C}` [remark] @L20-L20 — "Third remark on notation..." (asserts: 0, cites: 0)
- [ ] **P004** `0192aaaa` [remark] @L21-L21 — "Unwalked…" (asserts: 0, cites: 0)

## Findings

| Prop | Level | Note |
|---|---|---|
| P002 | L2 | claim_type should be claim |
"""


def line(mark, pid, snippet, tail=" (asserts: 1, cites: 0)"):
    return f'- [{mark}] **P001** `{pid}` [claim] @L1-L1 — "{snippet}"{tail}\n'


def convert(text, ledger=LEDGER, **kw):
    return pv.convert(text, "c.md", ledger, checked_at="2026-09-25", **kw)


def test_checklist_marks_map_to_statuses():
    records, problems, _ = pv.convert(CHECKLIST, ".proofread/main.md", LEDGER,
                                      checked_at="2026-09-25", checker="che")
    assert problems == []
    got = [(r["prop_id"], r["status"], r["evidence_ref"]) for r in records]
    assert got == [(ID_A, "supported", ".proofread/main.md:L5"),
                   (ID_B, "partial", ".proofread/main.md:L6"),
                   (ID_C, "not_attempted", ".proofread/main.md:L7")]
    assert all(r["method"] == "proofread" and r["checked_at"] == "2026-09-25"
               and r["checker"] == "che" for r in records)


def test_full_id_with_rewritten_text_is_unmatched():
    records, problems, _ = convert(line("x", ID_A, "Rewritten claim..."))
    assert records == [] and problems
    records, problems, skipped = convert(line("x", ID_A, "Rewritten claim..."), allow_unmatched=True)
    assert records == [] and problems == [] and len(skipped) == 1


def test_short_prefix_with_truncated_snippet_is_never_guessed():
    # verify #12 round 2: the reviewed proposition was rewritten away, and
    # another one sharing the prefix happens to start with the same words.
    ledger = [{"id": ID_B, "text": "Foo bard is a different claim entirely."}]
    records, problems, _ = convert(line("x", "01910b9c", "Foo bar…"), ledger=ledger)
    assert records == [] and problems and "full ids" in problems[0]
    records, problems, skipped = convert(line("x", "01910b9c", "Foo bar…"), ledger=ledger,
                                         allow_unmatched=True)
    assert records == [] and problems == [] and skipped


def test_short_prefix_is_never_resolved_even_with_whole_text():
    # verify #12 round 3: the walked proposition was rewritten and a sibling
    # sharing the prefix now holds its old text; whole-text equality picked
    # the sibling. Content says what a proposition says now, not which one
    # the reviewer walked.
    records, problems, _ = convert(line("x", "01910b9c", "Second, define the operator T."))
    assert records == [] and problems and "full ids" in problems[0]


def test_reviewer_note_after_the_snippet_does_not_break_resolution():
    ledger = [{"id": ID_A, "text": "Alpha claim about convergence rate."},
              {"id": ID_B, "text": "Beta remark about a completely different notation."}]
    text = f'- [x] **P002** `{ID_A}` [claim] @L10-L12 — "Alpha claim about convergence" [see finding #3]\n'
    records, problems, _ = convert(text, ledger=ledger)
    assert problems == [] and [r["prop_id"] for r in records] == [ID_A]


def test_quoted_reviewer_note_does_not_swallow_the_snippet():
    text = line("x", ID_A, "First claim holds…", tail=' (asserts: 1, cites: 0) — reviewer: "looks fine"')
    records, problems, _ = convert(text)
    assert problems == [] and [r["prop_id"] for r in records] == [ID_A]


def test_walked_line_without_a_snippet_aborts():
    text = f"- [x] **P001** `{ID_A}` [claim] @L10-L12\n"
    records, problems, _ = convert(text, allow_unmatched=True)
    assert records == [] and problems and "snippet" in problems[0]


def test_curly_quotes_and_en_dash_are_read():
    text = f"- [x] **P001** `{ID_A}` [claim] @L1-L1 \u2013 \u201cFirst claim holds\u2026\u201d (asserts: 1, cites: 0)\n"
    records, problems, _ = convert(text)
    assert problems == [] and [r["prop_id"] for r in records] == [ID_A]


def test_ledger_prop_with_null_text_does_not_crash():
    ledger = LEDGER + [{"id": "0192bbbb-0000-7000-8000-000000000000", "text": None}]
    records, problems, _ = pv.convert(CHECKLIST, "c.md", ledger, checked_at="2026-09-25")
    assert problems == [] and len(records) == 3


def test_ambiguous_or_unidentifiable_line_writes_nothing(tmp_path):
    checklist = tmp_path / "c.md"
    checklist.write_text(line("x", "01910b9c", "First claim…"))
    _, ledger = write(tmp_path, [])
    r = subprocess.run([sys.executable, str(CONVERT), "--checklist", str(checklist),
                        "--ledger", str(ledger)], capture_output=True, text=True)
    assert r.returncode == 1 and r.stdout == "" and "L1" in r.stderr


# spec-example: verification-records / white space in the text and on the line
def test_white_space_in_the_text_and_in_the_snippet_is_one_space():
    text = "Let  the series\nconverge\r\n\tto the limit\u2028of the\x0cfirst kind, for every value of\u00a0the parameter, and stay bounded."
    whole = " ".join(text.split())
    assert len(whole) > 80 and whole != text
    ledger = [{"id": ID_A, "text": text}]
    snippets = {
        "white space joined, then cut": whole[:80] + "…",
        "cut, then white space joined": " ".join(text[:80].split()) + "…",
        "cut, only line breaks replaced": text[:80].replace("\r\n", " ").replace("\n", " ") + "…",
        "cut inside a word": whole[:21] + "…",
        "cut at a space": whole[:16] + "…",
        "whole": whole,
    }
    for name, snippet in snippets.items():
        records, problems, _ = convert(line("x", ID_A, snippet), ledger=ledger)
        assert problems == [] and [r["prop_id"] for r in records] == [ID_A], name
    # Another text is still another text: only white space is evened out.
    records, problems, _ = convert(line("x", ID_A, whole[:80].replace("the series", "theseries") + "…"), ledger=ledger)
    assert records == [] and problems


# spec-example: verification-records / a character that is white space and no line end
def test_a_checklist_line_ends_only_at_a_line_end():
    ledger = [{"id": ID_A, "text": "First\u2028claim holds."}, LEDGER[1]]
    for char in ("\u2028", "\u2029", "\x0b", "\x0c", "\x85"):
        text = line("x", ID_A, f"First{char}claim holds.") + line("x", ID_B, "Second, define…")
        records, problems, _ = convert(text, ledger=ledger)
        assert problems == [], repr(char)
        assert [(r["prop_id"], r["evidence_ref"]) for r in records] == [(ID_A, "c.md:L1"), (ID_B, "c.md:L2")], repr(char)


# spec-example: verification-records / two entries on one line
def test_a_second_entry_on_a_line_is_a_problem():
    for char, name in (("\u2028", "U+2028"), ("\u2029", "U+2029"), ("\x0b", "U+000B"), ("\x1e", "U+001E"), ("\x85", "U+0085")):
        for first in (line("x", ID_A, "First claim holds…").rstrip("\n"), line(" ", ID_A, "First claim holds…").rstrip("\n"), "## Results"):
            records, problems, _ = convert(first + char + line("~", ID_B, "Second, define…") + line("x", ID_C, "Third"), allow_unmatched=True)
            assert records == [], (first, name)
            assert problems == [f"L1: has a checklist entry after {name}, which ends no line; put each entry on a line of its own"]
        # One that is not walked yet gives no record on a line of its own either.
        records, problems, _ = convert(line("x", ID_A, "First claim holds…").rstrip("\n") + char + line(" ", ID_B, "Second, define…"))
        assert problems == [] and [r["prop_id"] for r in records] == [ID_A]


# spec-example: verification-records / the checklist of the second walk
def test_the_checklist_of_the_second_walk_is_refused(tmp_path):
    _, ledger = write(tmp_path, [])

    def run(place, cwd=tmp_path, given=None):
        path = tmp_path / place
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(line("x", ID_A, "First claim holds…"), encoding="utf-8")
        return subprocess.run([sys.executable, str(CONVERT), "--checklist", given or str(path), "--ledger", str(ledger)],
                              capture_output=True, text=True, encoding="utf-8", cwd=cwd)

    for r in (run(".proofread/ledger/main.md"), run(".proofread/ledger/main.md", tmp_path / ".proofread/ledger", "main.md")):
        assert r.returncode == 2 and r.stdout == "" and "the second walk of an empirical section" in r.stderr
    for place in (".proofread/main.md", ".proofread/ledger.md", "ledger/main.md"):
        r = run(place)
        assert r.returncode == 0 and r.stdout.count("\n") == 1, place


# spec-example: verification-records / a line broken inside its quoted text
def test_a_walked_line_broken_inside_its_snippet_aborts():
    ledger = [{"id": ID_A, "text": "First\nclaim holds."}]
    records, problems, _ = convert(line("x", ID_A, "First\nclaim holds."), ledger=ledger, allow_unmatched=True)
    assert records == [] and len(problems) == 1 and problems[0].startswith("L1: has no quoted text snippet")


def test_unknown_id_aborts():
    records, problems, _ = convert(line("x", "deadbeef-0000-7000-8000-000000000000", "First claim..."))
    assert records == [] and problems


def test_checked_at_must_be_the_dashed_form(tmp_path):
    checklist = tmp_path / "main.md"
    checklist.write_text(CHECKLIST)
    _, ledger = write(tmp_path, [])
    r = subprocess.run([sys.executable, str(CONVERT), "--checklist", str(checklist),
                        "--ledger", str(ledger), "--checked-at", "20260925"],
                       capture_output=True, text=True)
    assert r.returncode == 2 and r.stdout == ""


def test_converted_output_passes_the_validator(tmp_path):
    checklist = tmp_path / "main.md"
    checklist.write_text(CHECKLIST)
    _, ledger = write(tmp_path, [])
    conv = subprocess.run([sys.executable, str(CONVERT), "--checklist", str(checklist),
                           "--ledger", str(ledger), "--checked-at", "2026-09-25"],
                          capture_output=True, text=True)
    assert conv.returncode == 0, conv.stderr
    sidecar = tmp_path / "verification.jsonl"
    sidecar.write_text(conv.stdout)
    assert run_validate(sidecar, ledger).returncode == 0


# ---- Documentation stays in step with the code ----

def test_verification_doc_lists_every_vocabulary_value():
    doc = (REPO_ROOT / "plugins" / "propositions" / "docs" / "VERIFICATION.md").read_text()
    for value in (*vv.METHODS, *vv.STATUSES, "x-"):
        assert f"`{value}`" in doc, value


def test_non_string_fields_are_v1_not_a_crash(tmp_path):
    bad = [rec(prop_id=[ID_A]), rec(status="not_attempted", evidence_ref=["x"]), rec(checked_at=20260925)]
    for r in bad:
        assert codes([r])[0] == ["V1"], r
    sidecar, ledger = write(tmp_path, bad)
    assert run_validate(sidecar, ledger).returncode == 1


def test_bom_on_the_sidecar_is_tolerated(tmp_path):
    sidecar, ledger = write(tmp_path, [rec()])
    sidecar.write_bytes(b"\xef\xbb\xbf" + sidecar.read_bytes())
    assert run_validate(sidecar, ledger).returncode == 0


def test_full_id_duplicated_in_the_ledger_aborts():
    dup = [{"id": ID_A, "text": "First claim holds for all n."},
           {"id": ID_A, "text": "First claim holds, restated."}]
    records, problems, _ = convert(line("x", ID_A, "First claim holds…"), ledger=dup,
                                   allow_unmatched=True)
    assert records == [] and problems


# ---- What the validators refuse (verification-records) ----

# spec-example: verification-records / dates and ledger lines the validator refuses
def test_only_a_calendar_date_passes_the_date_check():
    for value in ("2026-W01-1", "2026-02-30", "20260101  ", "2026-1-01", "2026-01-01T"):
        assert "V4" in codes([rec(checked_at=value)])[0], value
    assert "V4" not in codes([rec(checked_at="2026-01-01")])[0]


# spec-example: verification-records / dates and ledger lines the validator refuses
def test_a_ledger_line_that_is_no_object_exits_2(tmp_path):
    sidecar, ledger = write(tmp_path, [rec()])
    base = ledger.read_text()
    for value in ("5", "true", "false", "null", '"identity"', '"id"', '["id"]', '"a string"', "[1, 2]"):
        ledger.write_text(base + value + "\n")
        r = run_validate(sidecar, ledger)
        assert r.returncode == 2 and "Traceback" not in r.stderr, value
        assert "JSONL line 4 is not a JSON object" in r.stderr, value


def run_convert(tmp_path, checklist, *more):
    (tmp_path / "c.md").write_text(checklist)
    _, ledger = write(tmp_path, [])
    return subprocess.run([sys.executable, str(CONVERT), "--checklist", str(tmp_path / "c.md"), "--ledger", str(ledger), *more],
                          capture_output=True, text=True)


# spec-example: verification-records / marks that are no mark
def test_a_mark_that_is_not_one_of_the_four_stops_the_run(tmp_path):
    walked = line("x", ID_B, "Second, define the operator T.")
    for mark, shown in (("ok", "ok"), ("", ""), ("?", "?"), ("xx", "xx"), ("  ", "  "), ("done by hand", "done by hand"),
                        ("[x]", "[x]"), ("x]", "x]"), ("\x1b[31m", "\\x1b[31m")):
        r = run_convert(tmp_path, line(mark, ID_A, "First claim holds for all n.") + walked)
        assert r.returncode == 1 and r.stdout == "", mark
        assert f"L1: unknown checklist mark [{shown}]" in r.stderr and "L2" not in r.stderr, mark
    r = run_convert(tmp_path, line(" ", ID_A, "First claim holds for all n.") + walked)
    assert r.returncode == 0 and len(r.stdout.splitlines()) == 1


# spec-example: verification-records / a line not walked yet that carries a note
def test_a_line_not_walked_yet_is_skipped_whatever_follows_its_mark(tmp_path):
    walked = line("x", ID_B, "Second, define the operator T.")
    noted = line(" ", ID_A, "First claim holds for all n.").replace("[ ]", "[ ] [see the appendix]")
    r = run_convert(tmp_path, noted + walked)
    assert r.returncode == 0 and len(r.stdout.splitlines()) == 1, r.stderr


# spec-example: verification-records / a date the converter refuses
def test_the_converter_takes_only_a_calendar_date(tmp_path):
    walked = line("x", ID_B, "Second, define the operator T.")
    for value in ("2026-W01-1", "2026-02-30", "20260925"):
        r = run_convert(tmp_path, walked, "--checked-at", value)
        assert r.returncode == 2 and r.stdout == "" and value in r.stderr, value


# spec-example: verification-records / a line that is no object, read by another script
def test_other_scripts_stop_at_a_ledger_line_that_is_no_object(tmp_path):
    (tmp_path / "main.tex").write_text("First claim holds for all n.\n")
    (tmp_path / "main.jsonl").write_text("// a comment\n\n" + json.dumps(LEDGER[0]) + "\n5\n")
    (tmp_path / "structure.json").write_text("{}")
    (tmp_path / "discourse.jsonl").write_text("")
    scripts, ledger = VALIDATE.parent, str(tmp_path / "main.jsonl")
    for name, arguments in (("validate-propositions.py", ["--jsonl", ledger, "--tex", str(tmp_path / "main.tex")]),
                            ("validate-structure.py", ["--jsonl", ledger]),
                            ("structure-state.py", ["--jsonl", ledger, "--at", LEDGER[0]["id"]])):
        r = subprocess.run([sys.executable, str(scripts / name), *arguments], capture_output=True, text=True)
        assert r.returncode == 2 and "Traceback" not in r.stderr, name
        assert "line 4 is not a JSON object" in r.stderr, (name, r.stderr)


# spec-example: verification-records / an entry of the old single-file ledger that is no object
def test_an_entry_of_the_old_single_file_ledger_that_is_no_object_exits_2(tmp_path):
    (tmp_path / "main.tex").write_text("First claim holds for all n.\n")
    for value in (5, None, "id", ["id"]):
        (tmp_path / "main.json").write_text(json.dumps({"propositions": [LEDGER[0], value]}))
        r = subprocess.run([sys.executable, str(VALIDATE.parent / "validate-propositions.py"), "--json", str(tmp_path / "main.json"),
                            "--tex", str(tmp_path / "main.tex")], capture_output=True, text=True)
        assert r.returncode == 2 and "Traceback" not in r.stderr, value
        assert "prop at index 1 is not a JSON object" in r.stderr, r.stderr
