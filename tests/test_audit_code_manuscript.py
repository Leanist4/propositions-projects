"""Tests for scripts/audit-code-manuscript.py (Rule R3 detector).

Rule R3: code↔manuscript symbol drift.
- Scan analysis/*.py AST: function names + module-level variable names
- Scan manuscript/docs/*.md backtick code: `X` references
- Diff:
  - code 有 manuscript 沒提 → FYI (could be stale code or private helper)
  - manuscript 提 code 沒有 → definite (dangling reference, broken)

Excluded paths: manuscript/docs/rounds/, legacy/, correspondence/, references/
"""
import importlib.util
import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).parent.parent
SCRIPT = REPO_ROOT / "scripts" / "audit-code-manuscript.py"
PLUGIN_SCRIPT = REPO_ROOT / "plugins" / "propositions" / "scripts" / "audit-code-manuscript.py"


def run_audit(
    py_files: dict[str, str],
    md_files: dict[str, str],
    tmp_path: Path,
    tex_files: dict[str, str] | None = None,
    bib_files: dict[str, str] | None = None,
) -> tuple[int, str, str]:
    """Set up analysis/ and manuscript/docs/, run audit, return (rc, stdout, stderr).

    Optional tex_files/bib_files create files at manuscript root (for R3 allowlist tests).
    """
    analysis = tmp_path / "analysis"
    analysis.mkdir()
    for fname, content in py_files.items():
        (analysis / fname).write_text(content)
    manuscript = tmp_path / "manuscript"
    docs = manuscript / "docs"
    docs.mkdir(parents=True)
    for fname, content in md_files.items():
        (docs / fname).write_text(content)
    for fname, content in (tex_files or {}).items():
        (manuscript / fname).write_text(content)
    for fname, content in (bib_files or {}).items():
        (manuscript / fname).write_text(content)
    result = subprocess.run(
        [
            sys.executable,
            str(SCRIPT),
            "--manuscript-root", str(manuscript),
            "--code-root", str(analysis),
            "--report-format", "json",
        ],
        capture_output=True,
        text=True,
    )
    return result.returncode, result.stdout, result.stderr


def _run_on(root: Path) -> subprocess.CompletedProcess:
    """The audit of `root/manuscript` against `root/analysis`, which the test has written."""
    return subprocess.run(
        [sys.executable, str(SCRIPT), "--manuscript-root", str(root / "manuscript"),
         "--code-root", str(root / "analysis"), "--report-format", "json"],
        capture_output=True,
        text=True,
    )


def test_no_drift_baseline(tmp_path):
    """Matching code/manuscript symbols → zero finding."""
    py_files = {
        "checker.py": "def compute_score():\n    pass\n\ndef verify_invariant():\n    pass\n",
    }
    md_files = {
        "method.md": "The score is computed via `compute_score`. Validation uses `verify_invariant`.",
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path)
    assert rc == 0, f"Expected 0 (no drift), got {rc}. stdout={stdout!r}"


def test_dangling_manuscript_ref(tmp_path):
    """Manuscript references code that doesn't exist → definite finding."""
    py_files = {
        "checker.py": "def compute_score():\n    pass\n",
    }
    md_files = {
        "method.md": "Computed via `compute_score` and `nonexistent_helper`.",
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path)
    assert rc == 1, f"Expected 1 (dangling ref), got {rc}"
    import json
    report = json.loads(stdout)
    dangling = [f for f in report["findings"] if f["severity"] == "definite"]
    assert any("nonexistent_helper" in f["match"] for f in dangling), \
        f"Expected nonexistent_helper as dangling: {report['findings']}"


def test_latex_label_demoted_to_fyi(tmp_path):
    """LaTeX \\label{X} referenced as `X` in .md must NOT be definite (calibration fix for #42 F-R3-Cal)."""
    py_files = {"checker.py": "def actual_code():\n    pass\n"}
    tex_files = {
        "main.tex": r"\begin{theorem}\label{main_thm_ess}\nFoo\n\end{theorem}",
    }
    md_files = {
        "method.md": "See `main_thm_ess` for the theorem. Also `actual_code` exists.",
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path, tex_files=tex_files)
    # rc may be 1 if any FYI exists, but no definite finding for main_thm_ess
    import json
    report = json.loads(stdout)
    definites = [f for f in report["findings"] if f["severity"] == "definite"]
    assert not any("main_thm_ess" in f["match"] for f in definites), \
        f"main_thm_ess should be demoted to FYI (LaTeX label), got definite: {definites}"


def test_bib_key_demoted_to_fyi(tmp_path):
    """BibTeX @article{X,...} referenced as `X` in .md must NOT be definite."""
    py_files = {"checker.py": "def foo():\n    pass\n"}
    bib_files = {
        "refs.bib": "@article{Hsu2024Note, title={Note}}",
    }
    md_files = {
        "method.md": "Cited in `Hsu2024Note`.",
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path, bib_files=bib_files)
    import json
    report = json.loads(stdout)
    definites = [f for f in report["findings"] if f["severity"] == "definite"]
    assert not any("Hsu2024Note" in f["match"] for f in definites), \
        f"Hsu2024Note should be demoted to FYI (bib entry), got definite: {definites}"


def test_cite_key_demoted_to_fyi(tmp_path):
    """\\cite{X} key referenced as `X` in .md must NOT be definite."""
    py_files = {"checker.py": "def foo():\n    pass\n"}
    tex_files = {
        "main.tex": r"This is the result \citep{lem_Falmagne_Lundberg}.",
    }
    md_files = {
        "method.md": "Per `lem_Falmagne_Lundberg`.",
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path, tex_files=tex_files)
    import json
    report = json.loads(stdout)
    definites = [f for f in report["findings"] if f["severity"] == "definite"]
    assert not any("lem_Falmagne_Lundberg" in f["match"] for f in definites), \
        f"lem_Falmagne_Lundberg should be demoted to FYI (cite key), got definite: {definites}"


def test_tilde_fence_skipped(tmp_path):
    """#50 F-Logic-H4: ~~~ markdown fences must skip backtick refs inside.

    Old impl only recognized ```. Tilde-fenced code blocks (CommonMark spec)
    were treated as regular text, so `bar_baz` inside leaked as a manuscript
    reference and produced false dangling-symbol findings.
    """
    py_files = {"checker.py": "def actual_code():\n    pass\n"}
    md_files = {
        "method.md": (
            "Normal `actual_code` reference.\n"
            "\n"
            "~~~\n"
            "Inside tilde fence: `phantom_helper` and `nonexistent_thing`.\n"
            "~~~\n"
            "\n"
            "Back to normal text.\n"
        ),
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path)
    import json
    report = json.loads(stdout)
    definites = [f for f in report["findings"] if f["severity"] == "definite"]
    # phantom_helper and nonexistent_thing are inside ~~~ fence; must not flag
    leaked = [f for f in definites if f["match"] in ("phantom_helper", "nonexistent_thing")]
    assert not leaked, f"H4 regression: tilde-fenced backticks leaked: {leaked}"


def test_import_alias_captured(tmp_path):
    """#50 C3: AST extractor must capture import aliases.

    `from X import Y as Z` and `import X as Y` should add Z/Y to code symbols
    so manuscript references to aliased imports don't false-flag as dangling.
    """
    py_files = {
        "checker.py": (
            "from numpy import array as np_array\n"
            "import pandas as pd\n"
            "\n"
            "def native_func():\n"
            "    pass\n"
        ),
    }
    md_files = {
        "method.md": "We use `np_array` and `pd` and `native_func`.",
    }
    rc, stdout, _ = run_audit(py_files, md_files, tmp_path)
    import json
    report = json.loads(stdout)
    definites = [f for f in report["findings"] if f["severity"] == "definite"]
    leaked = [f for f in definites if f["match"] in ("np_array", "pd")]
    assert not leaked, f"C3 regression: import aliases not captured: {leaked}"


# ---- a file that cannot be read stops the audit (#225) ----

@pytest.mark.parametrize(
    "broken, content",
    [
        ("analysis/latin.py", b"name = '\xff'\n"),
        ("analysis/sub/late.py", b"a = 1\nb = 2\nc = 3\nname = '\xe9'\n"),
        ("analysis/coding.py", b"# -*- coding: no-such-codec -*-\nx = 1\n"),
        ("analysis/no_text.py", b"# coding: rot13\nx = 1\n"),
        ("analysis/undefined.py", b"# coding: undefined\nx = 1\n"),
        ("manuscript/docs/latin.md", b"The caf\xe9 is `fit_model`.\n"),
    ],
)
def test_a_file_that_cannot_be_read_stops_the_audit(tmp_path, broken, content):
    # spec-example: manuscript-audit / a file that is not UTF-8 stops the code pass
    path = tmp_path / broken
    path.parent.mkdir(parents=True)
    path.write_bytes(content)
    (tmp_path / "analysis").mkdir(exist_ok=True)
    (tmp_path / "manuscript").mkdir(exist_ok=True)
    result = _run_on(tmp_path)
    assert result.returncode == 2, result.stderr
    assert result.stdout == ""
    assert len(result.stderr.splitlines()) == 1, result.stderr
    assert result.stderr.startswith(f"error: cannot read {path}: ")


def test_a_declared_encoding_and_a_byte_order_mark_are_read(tmp_path):
    # spec-example: manuscript-audit / a script in the encoding it declares is read
    (tmp_path / "analysis").mkdir()
    (tmp_path / "manuscript" / "docs").mkdir(parents=True)
    (tmp_path / "analysis" / "latin.py").write_bytes(
        b"# -*- coding: latin-1 -*-\ndef fit_latin():\n    return '\xe9'\n"
    )
    (tmp_path / "analysis" / "mark.py").write_bytes(b"\xef\xbb\xbfdef fit_mark():\n    pass\n")
    (tmp_path / "manuscript" / "docs" / "note.md").write_text("`fit_latin` and `fit_mark`\n")
    result = _run_on(tmp_path)
    assert (result.returncode, result.stderr) == (0, ""), result.stdout


def test_a_syntax_error_and_a_link_to_nothing_do_not_stop_the_audit(tmp_path):
    """Such a script is named in a warning and the others are read, as before #225."""
    (tmp_path / "analysis").mkdir()
    (tmp_path / "manuscript").mkdir()
    (tmp_path / "analysis" / "py2.py").write_text("print 'x'\n")
    (tmp_path / "analysis" / "gone.py").symlink_to(tmp_path / "nowhere.py")
    result = _run_on(tmp_path)
    assert result.returncode == 0, result.stderr
    assert "py2.py: syntax error" in result.stderr
    assert "gone.py" in result.stderr


def test_text_that_is_no_source_code_does_not_stop_the_audit(tmp_path):
    """A lone surrogate, which utf-7 can write, is read but cannot be parsed."""
    (tmp_path / "analysis").mkdir()
    (tmp_path / "manuscript").mkdir()
    (tmp_path / "analysis" / "half.py").write_bytes(b"# coding: utf-7\nx = '+2AA-'\n")
    result = _run_on(tmp_path)
    assert result.returncode == 0, result.stderr
    assert "half.py: not valid Python" in result.stderr


@pytest.mark.skipif(os.geteuid() == 0, reason="root may read everything")
@pytest.mark.parametrize("link", ["analysis/link.py", "manuscript/docs/link.md"])
@pytest.mark.parametrize("mode", [0o000, 0o600])
def test_a_link_into_a_closed_directory_stops_the_audit(tmp_path, link, mode):
    closed = tmp_path / "closed"
    closed.mkdir()
    (closed / "target").write_text("x = 1\n")
    for d in ("analysis", "manuscript/docs"):
        (tmp_path / d).mkdir(parents=True)
    (tmp_path / link).symlink_to(closed / "target")
    closed.chmod(mode)
    try:
        result = _run_on(tmp_path)
    finally:
        closed.chmod(0o700)
    assert (result.returncode, result.stdout) == (2, ""), result.stderr
    assert result.stderr.startswith(f"error: cannot read {tmp_path / link}: ")


@pytest.mark.parametrize("name, reader", [("a.py", "extract_code_symbols"), ("a.md", "extract_md_backtick_refs")])
@pytest.mark.parametrize("call", ["stat", "open"])
def test_a_file_the_system_refuses_is_named(tmp_path, monkeypatch, name, reader, call):
    """The same without permissions, which do not bind root: the look at the file or its opening fails."""
    spec = importlib.util.spec_from_file_location("audit_code", PLUGIN_SCRIPT)
    module = importlib.util.module_from_spec(spec)
    monkeypatch.setitem(sys.modules, "audit_code", module)
    spec.loader.exec_module(module)
    path = tmp_path / name
    path.write_text("x = 1\n")

    def refuse(*args, **kwargs):
        raise PermissionError(13, "Permission denied")

    if call == "stat":
        monkeypatch.setattr(Path, "stat", refuse)
    else:
        monkeypatch.setattr(module.tokenize, "open", refuse)
        monkeypatch.setattr(Path, "read_text", refuse)
    with pytest.raises(module.UnreadableFile, match=f"cannot read .*{name}"):
        getattr(module, reader)(path)


def _cli_that_finds_nothing(tmp_path: Path) -> Path:
    """Stands in for the propositions tool, which runs R1 and R2, so that R3 alone decides."""
    cli = tmp_path / "propositions"
    cli.write_text("#!/bin/sh\necho '# Audit: Clean'\n")
    cli.chmod(0o755)
    return cli


def test_run_audit_reports_a_file_that_cannot_be_read_as_a_tool_error(tmp_path):
    # spec-example: manuscript-audit / a file that is not UTF-8 stops the code pass
    (tmp_path / "analysis").mkdir()
    (tmp_path / "analysis" / "latin.py").write_bytes(b"name = '\xff'\n")
    (tmp_path / "manuscript").mkdir()
    result = subprocess.run(
        ["bash", str(REPO_ROOT / "scripts" / "run-audit.sh"), str(tmp_path / "manuscript"),
         "--code-root", str(tmp_path / "analysis")],
        capture_output=True,
        text=True,
        env={**os.environ, "PROPOSITIONS_CLI": str(_cli_that_finds_nothing(tmp_path)), "PYTHON": sys.executable},
    )
    assert result.returncode == 2, result.stdout + result.stderr
    assert "latin.py" in result.stderr
    assert "R3=2" in result.stderr
    assert not list((tmp_path / "manuscript" / "docs" / "audit").glob("*.md"))


# ---- the entries of a bibliography are those the citations audit knows (#226) ----

BIBLIOGRAPHY = """\
@software{sci_py, title={SciPy}}
@dataset{data_set,}
@Thesis{the_sis, title={x}}
@report{re_port,}
@software-release{soft_rel,}
@MISC(mi_sc, title={a (b) c})
@online{on_line}
@ article { ar_ticle , title = "a {brace}" }
@string{str_ing, = "J. Am."}
@Comment{Example: @article{com_ment, title={X}}}
@preamble{pre_amble, "x"}
@book{bo_ok, note={see @misc{in_field, x}}}
"""


def test_every_entry_type_counts_but_the_three_directives(tmp_path):
    # spec-example: manuscript-audit / the code pass knows every entry type
    known = ["sci_py", "data_set", "the_sis", "re_port", "soft_rel", "mi_sc", "on_line", "ar_ticle", "bo_ok"]
    unknown = ["str_ing", "com_ment", "pre_amble", "in_field"]
    note = " ".join(f"`{name}`" for name in known + unknown)
    rc, stdout, _ = run_audit({}, {"note.md": note}, tmp_path, bib_files={"refs.bib": BIBLIOGRAPHY})
    severities = {f["match"]: f["severity"] for f in json.loads(stdout)["findings"]}
    assert rc == 1
    assert severities == {**dict.fromkeys(known, "FYI"), **dict.fromkeys(unknown, "definite")}


def test_a_record_that_never_closes_does_not_hide_the_ones_after_it(tmp_path):
    bib = "@article{open_one, title={x}\n\n@software{sci_py, title={SciPy}}\n"
    _, stdout, _ = run_audit({}, {"note.md": "`sci_py`"}, tmp_path, bib_files={"refs.bib": bib})
    assert [f["severity"] for f in json.loads(stdout)["findings"]] == ["FYI"]


def test_an_entry_that_is_never_closed_and_a_key_without_a_comma_do_not_count(tmp_path):
    bib = '@misc{no_comma title={x}}\n@book{quo_ted, title = "a ) b"}\n@book(par_en, title = "a ) b", year=1)\n@article{open_one, title={x}\n'
    note = "`no_comma` `quo_ted` `par_en` `open_one`"
    _, stdout, _ = run_audit({}, {"note.md": note}, tmp_path, bib_files={"refs.bib": bib})
    severities = {f["match"]: f["severity"] for f in json.loads(stdout)["findings"]}
    assert severities == {"no_comma": "definite", "quo_ted": "FYI", "par_en": "FYI", "open_one": "definite"}
