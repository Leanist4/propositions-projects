"""Tests for scripts/refresh-prop-locations.py.

Covers the silent-failure regressions in the proposition location-refresh
tool (issue #123):

  - markup-heavy prop.text whose first chars span a source-wrap boundary
  - coordinate-system drift between the search space and the line map
    (the original fix's BLOCKING bug — verified here with a >150-line fixture)
  - empty prop.text slipping past the containment check
  - anchor failures surfacing loudly + gating the exit code
  - multi-line props getting a correct L{start}-L{end} range
"""
from __future__ import annotations

import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).parent.parent
SCRIPT = REPO_ROOT / "scripts" / "refresh-prop-locations.py"

sys.path.insert(0, str(REPO_ROOT / "plugins" / "propositions" / "scripts"))
from _lib import normalize  # noqa: E402


def _write_pair(tmp_path: Path, props: list[dict], tex: str) -> tuple[Path, Path]:
    """Materialize a JSONL + tex pair under tmp_path. `props` may be 1+ dicts."""
    jsonl = tmp_path / "props.jsonl"
    tex_path = tmp_path / "main.tex"
    with jsonl.open("w") as fp:
        for p in props:
            fp.write(json.dumps(p, ensure_ascii=False) + "\n")
    tex_path.write_text(tex)
    return jsonl, tex_path


def _run(jsonl: Path, tex: Path, dry_run: bool = False):
    cmd = [sys.executable, str(SCRIPT), "--jsonl", str(jsonl), "--tex", str(tex)]
    if dry_run:
        cmd.append("--dry-run")
    return subprocess.run(cmd, capture_output=True, text=True)


def _prop(suffix: str, text: str, location: str) -> dict:
    return {
        "id": f"01910b9c-d4f0-7000-8000-0000000000{suffix}",
        "text": text,
        "location": location,
    }


def _read_props(jsonl: Path) -> list[dict]:
    return [json.loads(ln) for ln in jsonl.read_text().splitlines() if ln.strip()]


# --------------------------------------------------------------------------
# 1. Plain-text prop, no markup, no wrap
# --------------------------------------------------------------------------
def test_plain_prop_location_refresh_after_shift(tmp_path: Path):
    """Plain-text prop whose tex location shifts → location field updates."""
    prop_text = "The cat sat on the mat without further explanation."
    prop = _prop("01", prop_text, "main.tex:L3")
    tex = "\n" * 10 + prop_text + "\n"  # prop content lands on L11
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"
    assert _read_props(jsonl)[0]["location"] == "main.tex:L11", (
        f"got {_read_props(jsonl)[0]['location']!r}; stderr: {result.stderr}"
    )


# --------------------------------------------------------------------------
# 2. Markup-heavy prop with source-wrap (the original #123 bug-of-record)
# --------------------------------------------------------------------------
def test_markup_heavy_source_wrap_regression(tmp_path: Path):
    """Markup-heavy prop whose first 60 chars span a tex source-wrap boundary.

    The pre-#123 raw-substring anchor searched `prop_text[:60]` line-by-line;
    that slice can't appear on any single line when the source wraps inside it.
    The normalized algorithm collapses the wrap and locates it correctly.
    """
    prop_text = (
        "When Theorem~\\ref{thm:main} is invoked, we further assume that "
        "all conditions hold."
    )
    tex_lines = [
        "Some opening paragraph.",                              # L1
        "",                                                     # L2
        "Another paragraph.",                                   # L3
        "",                                                     # L4
        "When Theorem~\\ref{thm:main} is invoked, we further",  # L5
        "assume that all conditions hold.",                     # L6
        "",                                                     # L7
        "Trailing text.",                                       # L8
    ]
    tex = "\n".join(tex_lines) + "\n"
    prop = _prop("02", prop_text, "main.tex:L99")  # stale location
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"
    new_loc = _read_props(jsonl)[0]["location"]
    assert new_loc == "main.tex:L5-L6", (
        f"expected L5-L6 (the prop wraps across both lines); "
        f"got {new_loc!r}; stderr: {result.stderr}"
    )
    assert "anchor failed: 0" in result.stderr, result.stderr


# --------------------------------------------------------------------------
# 3. R1 fail — prop text genuinely absent from tex
# --------------------------------------------------------------------------
def test_r1_fail_text_absent_from_tex(tmp_path: Path):
    """Prop whose normalized text doesn't appear in tex → exit 1, match_failed."""
    prop = _prop("03", "This sentence does not appear anywhere in the tex.", "main.tex:L1")
    tex = "Completely unrelated content.\nNothing matches the prop.\n"
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 1, f"stderr: {result.stderr}"
    assert "R1 match failed: 1" in result.stderr, result.stderr
    assert "anchor failed: 0" in result.stderr, result.stderr


# --------------------------------------------------------------------------
# 4. Coordinate-drift regression — the original fix's BLOCKING bug (#123 F1)
# --------------------------------------------------------------------------
def test_coordinate_drift_long_fixture(tmp_path: Path):
    """A >150-line fixture pinning exact line numbers at varying depths.

    The first #123 fix searched in WHOLE-TEXT normalized coordinates but
    accumulated the line map PER-LINE. `normalize_for_match` collapses
    cross-line whitespace, so the two coordinate systems drifted ~1 char/line —
    a prop ~150 lines deep was mis-located by several lines. An 8-line fixture
    is too short to surface that. This fixture is deliberately long and mixes
    blank lines, comment lines, and a source-wrapped prop so any reintroduced
    drift shifts the deep-prop assertions.
    """
    lines: list[str] = []
    for i in range(9):
        lines.append(f"Filler prose paragraph line {i} with realistic word count here.")
    lines.append("")                                              # L10 blank
    lines.append("PROPALPHA is a uniquely identifiable shallow sentence in the file.")  # L11
    lines.append("")                                              # L12
    lines.append("% a latex comment line that normalization strips entirely")  # L13
    for i in range(60):
        lines.append(f"More filler content on padding line {i} keeping the file long.")
    # next index: L14 .. L73 are padding (60 lines)
    lines.append("")                                              # L74 blank
    lines.append("PROPBETA opens the sentence on this physical line and then it")  # L75
    lines.append("continues onto the following physical line before it finally ends.")  # L76
    lines.append("")                                              # L77
    for i in range(70):
        lines.append(f"Yet more padding filler line {i} pushing the depth down.")
    # L78 .. L147 padding (70 lines)
    lines.append("")                                              # L148 blank
    lines.append("PROPGAMMA sits very deep in the file at a known fixed line number.")  # L149
    lines.append("")                                              # L150
    tex = "\n".join(lines) + "\n"

    # Sanity: confirm the marker line numbers (1-indexed) match expectations.
    assert lines[10].startswith("PROPALPHA"), lines[10]
    assert lines[74].startswith("PROPBETA"), lines[74]
    assert lines[148].startswith("PROPGAMMA"), lines[148]

    props = [
        _prop("11", "PROPALPHA is a uniquely identifiable shallow sentence in the file.",
              "main.tex:L1"),
        _prop("12", "PROPBETA opens the sentence on this physical line and then it "
                    "continues onto the following physical line before it finally ends.",
              "main.tex:L1"),
        _prop("13", "PROPGAMMA sits very deep in the file at a known fixed line number.",
              "main.tex:L1"),
    ]
    jsonl, tex_path = _write_pair(tmp_path, props, tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"

    by_id = {p["id"][-2:]: p["location"] for p in _read_props(jsonl)}
    assert by_id["11"] == "main.tex:L11", f"PROPALPHA: {by_id['11']!r}\n{result.stderr}"
    # PROPBETA wraps L75-L76 — exact multi-line span, no coordinate drift
    assert by_id["12"] == "main.tex:L75-L76", f"PROPBETA: {by_id['12']!r}\n{result.stderr}"
    assert by_id["13"] == "main.tex:L149", f"PROPGAMMA: {by_id['13']!r}\n{result.stderr}"


# --------------------------------------------------------------------------
# 5. Empty / whitespace-only prop.text (#123 F3)
# --------------------------------------------------------------------------
def test_empty_prop_text_is_match_failed(tmp_path: Path):
    """Empty prop.text must be match_failed, not silently relocated to L1.

    `"" in anystring` is always True, so an empty prop would slip past a naive
    containment check and be confidently rewritten.
    """
    prop = _prop("05", "", "main.tex:L42")
    tex = "Some real content here.\nMore content.\n"
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 1, f"stderr: {result.stderr}"
    assert "R1 match failed: 1" in result.stderr, result.stderr
    # location must be left untouched, NOT rewritten to L1
    assert _read_props(jsonl)[0]["location"] == "main.tex:L42", (
        f"empty prop's location was modified: {_read_props(jsonl)[0]['location']!r}"
    )


# --------------------------------------------------------------------------
# 6. Label-prefixed prop anchors under the windowed locator
#    (#137 inverts the pre-#137 per-line anchor_failed limitation)
# --------------------------------------------------------------------------
def test_label_prefixed_prop_anchors(tmp_path: Path):
    """A prop whose second tex line starts with a ``Word:`` label is correctly
    anchored by the windowed locator (#137).

    The label-strip regex in `normalize_for_match` is anchored at start-of-string.
    The pre-#137 per-line search space normalized each line on its own, so
    ``Marker:`` at the start of L4 got stripped per-line — the prop (transcribed
    verbatim, still containing ``Marker:``) then missed the per-line search
    space and counted as ``anchor_failed``. The windowed locator normalizes each
    candidate window as one multi-line string: ``Marker:`` sits mid-window, the
    start-anchored strip does not fire, and the prop anchors to its real span.
    """
    prop_text = "This first line has no ending period Marker: and the rest here."
    tex_lines = [
        "Opening paragraph one.",                          # L1
        "",                                                # L2
        "This first line has no ending period",            # L3
        "Marker: and the rest here.",                      # L4
        "",                                                # L5
        "Closing paragraph.",                              # L6
    ]
    tex = "\n".join(tex_lines) + "\n"
    prop = _prop("06", prop_text, "main.tex:L3")
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, (
        f"label-prefixed prop must anchor cleanly (exit 0); got {result.returncode}; "
        f"stderr: {result.stderr}"
    )
    assert "anchor failed: 0" in result.stderr, result.stderr
    assert "R1 match failed: 0" in result.stderr, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L3-L4", (
        f"prop wraps L3-L4; got {_read_props(jsonl)[0]['location']!r}; "
        f"stderr: {result.stderr}"
    )


# --------------------------------------------------------------------------
# 7. claimed_start disambiguation when the prop text appears twice (#123 F4)
# --------------------------------------------------------------------------
def test_claimed_start_disambiguates_duplicate_text(tmp_path: Path):
    """When the prop's text occurs twice, the occurrence nearest claimed_start
    wins. Also exercises a small claimed_start (L0-adjacent) being honored as a
    real anchor rather than treated as absent."""
    dup = "Hence the result follows immediately."
    tex_lines = [dup] + [""] * 0  # placeholder; build precisely below
    tex_lines = [
        dup,            # L1
        "Padding.",     # L2
        "Padding.",     # L3
        dup,            # L4
        "Padding.",     # L5
    ]
    tex = "\n".join(tex_lines) + "\n"

    # claimed at L4 → should resolve to L4 (nearer copy), not L1
    prop = _prop("07", dup, "main.tex:L4")
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L4", (
        f"claimed_start=L4 should pick the L4 copy; "
        f"got {_read_props(jsonl)[0]['location']!r}; stderr: {result.stderr}"
    )

    # claimed at L1 → should resolve to L1 (nearer copy)
    prop2 = _prop("08", dup, "main.tex:L1")
    jsonl2, tex_path2 = _write_pair(tmp_path, [prop2], tex)
    result2 = _run(jsonl2, tex_path2)
    assert result2.returncode == 0, result2.stderr
    assert _read_props(jsonl2)[0]["location"] == "main.tex:L1", (
        f"claimed_start=L1 should pick the L1 copy; "
        f"got {_read_props(jsonl2)[0]['location']!r}; stderr: {result2.stderr}"
    )


# --------------------------------------------------------------------------
# 8. emph macro spanning a source-wrap boundary anchors under the windowed
#    locator (#137 inverts the pre-#137 per-line anchor_failed limitation)
# --------------------------------------------------------------------------
def test_emph_macro_spanning_line_anchors(tmp_path: Path):
    """A `\\emph{...}` whose braces span a tex source-wrap boundary anchors
    correctly under the windowed locator (#137).

    This was the real-world cause of the residual anchor failures on `main.tex`.
    The pre-#137 per-line search space saw `\\emph{sensitivity` (no closing
    brace) on L3 and `function}` on L4, could not strip the macro per-line, and
    counted the prop as `anchor_failed`. The windowed locator normalizes each
    candidate window as one multi-line string — the `\\emph{...}` regex's
    `[^}]*` matches across the newline inside the window — so the macro strips
    cleanly and the prop resolves to its real L3-L4 span.
    """
    prop_text = "the \\emph{sensitivity function} is defined on the domain."
    tex_lines = [
        "Opening paragraph one here.",              # L1
        "",                                         # L2
        "We now introduce the \\emph{sensitivity",  # L3
        "function} is defined on the domain.",      # L4
        "",                                         # L5
        "Closing paragraph.",                       # L6
    ]
    tex = "\n".join(tex_lines) + "\n"
    prop = _prop("09", prop_text, "main.tex:L3")
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, (
        f"emph spanning a wrap must anchor cleanly (exit 0); got {result.returncode}; "
        f"stderr: {result.stderr}"
    )
    assert "anchor failed: 0" in result.stderr, result.stderr
    assert "R1 match failed: 0" in result.stderr, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L3-L4", (
        f"prop wraps L3-L4; got {_read_props(jsonl)[0]['location']!r}; "
        f"stderr: {result.stderr}"
    )


# --------------------------------------------------------------------------
# 9. Display-math block: a prop spanning a \[ ... \] block locates correctly
#    (the bare \[ / \] delimiter lines normalize to empty and are skipped)
# --------------------------------------------------------------------------
def test_display_math_block_prop_locates(tmp_path: Path):
    # spec-example: location-refresh / text without the delimiter lines keeps its span
    """A prop spanning a `\\[ ... \\]` display-math block resolves to the real
    span. The bare `\\[` / `\\]` delimiter lines normalize to empty and are
    skipped by build_line_search_space, so they neither break the match nor
    inflate the line range."""
    prop_text = "The mapping satisfies P_x(y) = F(u(y) - v(x)) for all admissible pairs."
    tex_lines = [
        "Intro line.",                                  # L1
        "",                                             # L2
        "The mapping satisfies",                        # L3
        "\\[",                                          # L4 — normalizes to ""
        "  P_x(y) = F(u(y) - v(x))",                    # L5
        "\\]",                                          # L6 — normalizes to ""
        "for all admissible pairs.",                    # L7
        "",                                             # L8
        "Done.",                                        # L9
    ]
    tex = "\n".join(tex_lines) + "\n"
    prop = _prop("0a", prop_text, "main.tex:L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"
    new_loc = _read_props(jsonl)[0]["location"]
    # span runs from the first content line (L3) to the last (L7)
    assert new_loc == "main.tex:L3-L7", (
        f"expected L3-L7 across the display-math block; "
        f"got {new_loc!r}; stderr: {result.stderr}"
    )
    assert "anchor failed: 0" in result.stderr, result.stderr


# --------------------------------------------------------------------------
# 10. F-DA-1 regression — a prior line ending in ". " must not produce a
#     spurious earlier anchor (the windowed locator does no head-check)
# --------------------------------------------------------------------------
def test_fda1_prior_sentence_boundary_no_spurious_anchor(tmp_path: Path):
    """#133 F-DA-1: a normalized head-check produced a spurious *earlier* start
    line when the preceding line ended with a ``. `` sentence boundary. The
    windowed locator matches the whole prop against each window — no head-check,
    no prefix slice — so a prior ``. `` line cannot pull the anchor earlier.
    """
    tex_lines = [
        "An earlier sentence ends here. ",                                     # L1
        "The target proposition begins on this line and is uniquely worded.",  # L2
        "A trailing sentence follows afterward.",                              # L3
    ]
    tex = "\n".join(tex_lines) + "\n"
    prop = _prop(
        "14",
        "The target proposition begins on this line and is uniquely worded.",
        "main.tex:L99",  # stale
    )
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"
    assert _read_props(jsonl)[0]["location"] == "main.tex:L2", (
        f"must anchor to L2, never a spurious earlier line; "
        f"got {_read_props(jsonl)[0]['location']!r}; stderr: {result.stderr}"
    )


# --------------------------------------------------------------------------
# 11. F-DA-2 regression — a shared \ref{} prefix on two lines must not cause a
#     truncated-prefix collision (the windowed locator matches whole-prop text)
# --------------------------------------------------------------------------
def test_fda2_shared_ref_prefix_no_collision(tmp_path: Path):
    """#133 F-DA-2: a raw-prefix matcher accepted a truncated prefix that
    collided with an unrelated line sharing the same ``\\ref{}`` opening. The
    windowed locator matches the whole normalized prop, so a shared prefix on
    another line cannot capture the anchor — only the line carrying the full
    matching text wins.
    """
    tex_lines = [
        "Theorem~\\ref{thm:key} establishes the base case directly.",            # L1
        "",                                                                      # L2
        "Theorem~\\ref{thm:key} establishes the inductive step in full here.",    # L3
        "",                                                                      # L4
        "Closing remark.",                                                       # L5
    ]
    tex = "\n".join(tex_lines) + "\n"
    prop = _prop(
        "15",
        "Theorem~\\ref{thm:key} establishes the inductive step in full here.",
        "main.tex:L99",  # stale
    )
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"
    assert _read_props(jsonl)[0]["location"] == "main.tex:L3", (
        f"shared \\ref prefix must not collide; expected L3; "
        f"got {_read_props(jsonl)[0]['location']!r}; stderr: {result.stderr}"
    )


# --------------------------------------------------------------------------
# 12. F-DA-3 regression — a prop deep after many blank/comment lines must
#     anchor to the exact content line, never a blank line (no bisect, no
#     non-monotonic offset map)
# --------------------------------------------------------------------------
def test_fda3_deep_prop_anchors_to_content_line(tmp_path: Path):
    """#133 F-DA-3: a non-monotonic ``prefix_lens`` made ``bisect`` map a match
    to a blank line. The windowed locator builds no offset map and never
    bisects — it anchors to the exact content line regardless of how many
    blank / comment lines precede it.
    """
    lines = ["Opening line."]                                  # L1
    for i in range(19):                                        # L2..L20
        lines.append("" if i % 2 == 0 else f"% latex comment line {i}")
    lines.append(
        "PROPDELTA is the uniquely worded target proposition sitting deep here."
    )                                                          # L21
    lines.append("")                                           # L22
    tex = "\n".join(lines) + "\n"
    assert lines[20].startswith("PROPDELTA"), lines[20]  # sanity: 1-indexed L21

    prop = _prop(
        "16",
        "PROPDELTA is the uniquely worded target proposition sitting deep here.",
        "main.tex:L1",  # stale
    )
    jsonl, tex_path = _write_pair(tmp_path, [prop], tex)

    result = _run(jsonl, tex_path)
    assert result.returncode == 0, f"stderr: {result.stderr}"
    assert _read_props(jsonl)[0]["location"] == "main.tex:L21", (
        f"deep prop must anchor to the exact content line L21, never a blank; "
        f"got {_read_props(jsonl)[0]['location']!r}; stderr: {result.stderr}"
    )


# --------------------------------------------------------------------------
# Issue 110 — a proposition's own lone delimiter lines stay in its location
# --------------------------------------------------------------------------
def test_closing_delimiter_line_is_kept(tmp_path: Path):
    # spec-example: location-refresh / the closing delimiter line is kept
    lines = ["\\documentclass{article}", "\\begin{document}", "Some text before.",
             "Let", "\\[", " x=1,", " \\qquad y=2.", "\\]", "After.", "\\end{document}"]
    prop = _prop("20", "\n".join(lines[3:8]), "main.tex:L4-L8")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L4-L8", result.stderr
    assert "updated: 0" in result.stderr, result.stderr


def test_opening_delimiter_line_is_kept(tmp_path: Path):
    # spec-example: location-refresh / the opening delimiter line is kept
    lines = ["Before.", "\\[", " a=b.", "\\]", "After."]
    prop = _prop("21", "\n".join(lines[1:4]), "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L2-L4", result.stderr
    assert "L1 → main.tex:L2-L4" in result.stderr, result.stderr


def test_neighbouring_display_delimiter_is_not_taken(tmp_path: Path):
    # spec-example: location-refresh / a neighbouring display delimiter is not taken
    lines = ["$$", "a", "$$", "b", "After."]
    prop = _prop("22", "$$\nb\n$$", "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L4", result.stderr


def test_paragraph_is_not_widened_into_the_next(tmp_path: Path):
    # spec-example: location-refresh / a paragraph is not widened into the next one
    lines = ["We have b.", "", "\\[", "\\]"]
    prop = _prop("23", "We have b.\n\\]", "L3")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1", result.stderr


@pytest.mark.parametrize(
    "display",
    [
        ["\\begin{equation}", " x=1,", " y=2.", "\\end{equation}"],
        ["\\begin{equation*}", " x=1,", " y=2.", "\\end{equation*}"],
        ["\\begin{align*}", " x&=1,", " y&=2.", "\\end{align*}"],
    ],
)
def test_other_closing_lines_are_kept(tmp_path: Path, display):
    # spec-example: location-refresh / other closing lines are kept
    lines = ["Before."] + display + ["After."]
    prop = _prop("24", "\n".join(display), "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == f"main.tex:L2-L{1 + len(display)}", result.stderr


def test_widening_stops_at_max_span(tmp_path: Path):
    content = [f"Line number {i} of a long display, word{i}." for i in range(1, 41)]
    lines = content + ["\\]", "After."]
    prop = _prop("25", "\n".join(content + ["\\]"]), "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    # 40 content lines fill MAX_SPAN: the closing line cannot be added.
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1-L40", result.stderr


def test_empty_stored_location_is_printed_as_empty(tmp_path: Path):
    prop = _prop("26", "Only line.", "")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "Only line.\n")
    result = _run(jsonl, tex_path)
    assert ":  → main.tex:L1" in result.stderr, result.stderr


def test_proposition_starting_partway_through_a_line(tmp_path: Path):
    # spec-example: location-refresh / a proposition that starts partway through a line
    lines = ["Some text. Let", "\\[", " x=1.", "\\]", "After."]
    prop = _prop("27", "Let\n\\[\n x=1.\n\\]", "main.tex:L1-L4")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1-L4", result.stderr
    assert "updated: 0" in result.stderr, result.stderr


def _closing_case(tmp_path: Path, closing: str):
    lines = ["A. Let", "\\[", "x=1.", closing]
    prop = _prop("28", "Let\n\\[\nx=1.\n\\]", "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1-L4", result.stderr


def test_closing_line_with_a_trailing_comment(tmp_path: Path):
    # spec-example: location-refresh / a closing line with a trailing comment
    _closing_case(tmp_path, "\\] % end")


def test_display_that_ends_in_two_silent_lines(tmp_path: Path):
    # spec-example: location-refresh / a display that ends in two silent lines
    display = ["\\[", "\\begin{cases}", " x=1, & y", "\\end{cases}", "\\]"]
    lines = ["Before."] + display + ["After."]
    prop = _prop("30", "\n".join(display), "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L2-L6", result.stderr


def test_closing_line_that_carries_more_text(tmp_path: Path):
    # spec-example: location-refresh / a closing line that carries more text
    _closing_case(tmp_path, "\\] Then B.")


def test_blank_line_the_text_does_not_contain_is_not_crossed(tmp_path: Path):
    # spec-example: location-refresh / a blank line the text does not contain is not crossed
    lines = ["We have b.", "", "$$", "After."]
    prop = _prop("29", "We have b.\n$$", "L3")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1", result.stderr


def test_delimiter_inside_a_comment_is_not_taken(tmp_path: Path):
    # spec-example: location-refresh / a delimiter inside a comment is not taken
    lines = ["\\[", "% the opening delimiter is \\[", "x=1.", "\\]"]
    prop = _prop("31", "\\[\nx=1.\n\\]", "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1-L4", result.stderr


def test_delimiter_that_closes_other_text_is_not_taken(tmp_path: Path):
    # spec-example: location-refresh / a delimiter that closes other text is not taken
    lines = ["First $$a$$", "b", "$$"]
    prop = _prop("32", "$$\nb\n$$", "L2")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L2", result.stderr


def test_repeated_closing_line_does_not_cut_the_span(tmp_path: Path):
    # spec-example: location-refresh / a repeated closing line does not cut the span short
    lines = ["\\begin{equation}", "x=1.", "\\end{equation}", "\\begin{equation}", "\\end{equation}"]
    prop = _prop("33", "\n".join(lines), "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1-L5", result.stderr


def test_lone_dollars_keep_their_role(tmp_path: Path):
    # spec-example: location-refresh / a lone $$ keeps its role
    lines = ["$$", "a", "$$", "b", "$$", "c", "$$"]
    prop = _prop("34", "$$\nb\n$$", "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L4", result.stderr


def test_comment_that_mentions_the_delimiter_does_not_block(tmp_path: Path):
    # spec-example: location-refresh / a comment that mentions the delimiter does not block
    _closing_case(tmp_path, "\\] % see \\]")


def test_line_break_with_an_optional_argument_is_not_a_delimiter(tmp_path: Path):
    # spec-example: location-refresh / a line break with an optional argument is not a delimiter
    lines = ["a\\\\[2pt] \\[", "x=1.", "\\]"]
    prop = _prop("35", "\\[\nx=1.\n\\]", "L1")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L1-L3", result.stderr


def test_delimiter_line_with_a_trailing_comment_keeps_its_side(tmp_path: Path):
    # spec-example: location-refresh / a delimiter line with a trailing comment keeps its side
    lines = ["Before.", "\\[ % start", "x=1.", "\\]", "After."]
    prop = _prop("36", "\n".join(lines[1:4]), "main.tex:L2-L4")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L2-L4", result.stderr
    assert "updated: 0" in result.stderr, result.stderr


@pytest.mark.parametrize(
    "literal",
    [
        ["Use \\verb!$$! here."],
        ["\\begin{verbatim}", "a $$ b", "\\end{verbatim}"],
        ["See \\url{http://x/$$}."],
    ],
)
def test_dollars_in_verbatim_text_do_not_change_the_count(tmp_path: Path, literal):
    # spec-example: location-refresh / a $$ in verbatim text does not change the count
    # No blank line before the display: a blank line ends math mode, which
    # would hide a literal `$$` read as code (verify round 7 of issue 110).
    display = ["Let", "$$", "x=1.", "$$"]
    lines = literal + display
    first = len(literal) + 1
    location = f"main.tex:L{first}-L{first + 3}"
    prop = _prop("37", "\n".join(display), location)
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == location, result.stderr
    assert "updated: 0" in result.stderr, result.stderr


def test_second_display_on_the_closing_line_does_not_block(tmp_path: Path):
    # spec-example: location-refresh / a second display on the closing line does not block
    _closing_case(tmp_path, "\\] Then \\[ y=2. \\]")


def _unchanged_case(tmp_path: Path, lines: list[str], own: list[str], location: str):
    prop = _prop("38", "\n".join(own), location)
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == location, result.stderr
    assert "updated: 0" in result.stderr, result.stderr


DISPLAY = ["Let", "$$", "x=1.", "$$"]


def test_delimiter_in_a_verb_argument_does_not_start_a_verbatim_block(tmp_path: Path):
    # spec-example: location-refresh / a delimiter in a \verb argument does not start a verbatim block
    lines = ["Use \\verb!\\begin{verbatim}! here.", ""] + DISPLAY
    _unchanged_case(tmp_path, lines, DISPLAY, "main.tex:L3-L6")


def test_percent_sign_in_a_url_is_not_a_comment(tmp_path: Path):
    # spec-example: location-refresh / a percent sign in a URL is not a comment
    lines = ["See \\url{http://x/a%20b} \\[", "x=1.", "\\]"]
    _unchanged_case(tmp_path, lines, ["\\[", "x=1.", "\\]"], "main.tex:L1-L3")


@pytest.mark.parametrize(
    "literal",
    [
        ["Use \\lstinline!$$! here."],
        ["Use \\lstinline[language=C]{$$} here."],
        ["Use \\verb{$$} here."],
        ["See \\path|x$$y|."],
        ["See \\href{http://x/$$}{t}."],
        ["See \\href{http://x/{y}$$}{t}."],
        ["See \\href {http://x/$$}{t}."],
        ["See \\href[page=2]{http://x/$$}{t}."],
        ["See \\url", "{http://x/a$$b}."],
        ["\\href", "{http://x/$$}{l}"],
        ["See \\url|http://x/$$|."],
        ["\\begin{verbatim} $$ \\end{verbatim}"],
        ["\\begin {verbatim} $$ \\end{verbatim}"],
        ["\\begin{verbatim}", "\\end{verbatimExtra} $$", "\\end{verbatim}"],
    ],
)
def test_literal_text_of_other_commands_does_not_change_the_count(tmp_path: Path, literal):
    # spec-example: location-refresh / literal text of other commands and one-line environments does not change the count
    lines = literal + DISPLAY  # no blank line, which would end math mode
    first = len(literal) + 1
    _unchanged_case(tmp_path, lines, DISPLAY, f"main.tex:L{first}-L{first + 3}")


def test_adjacent_inline_formulas_are_not_a_display_delimiter(tmp_path: Path):
    # spec-example: location-refresh / adjacent inline formulas are not a display delimiter
    lines = ["Inline $p$$q$ here.", "$$", "a", "$$", "b", "$$", "c", "$$"]
    prop = _prop("39", "$$\nb\n$$", "main.tex:L5")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L5", result.stderr


def test_backslash_at_the_end_of_a_line_does_not_keep_math_mode_open(tmp_path: Path):
    # spec-example: location-refresh / a backslash at the end of a line does not keep math mode open
    lines = ["Text $p\\", ""] + DISPLAY
    _unchanged_case(tmp_path, lines, DISPLAY, "main.tex:L3-L6")


def test_optional_argument_of_lstinline_is_not_its_delimiter(tmp_path: Path):
    # spec-example: location-refresh / an optional argument of \lstinline is not its delimiter
    lines = ["Code \\lstinline[language=C]{x} and $$", "a", "$$", "b", "$$", "c", "$$"]
    prop = _prop("40", "$$\nb\n$$", "main.tex:L4")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L4", result.stderr


def test_bracket_inside_braces_does_not_end_the_options_of_lstinline(tmp_path: Path):
    # spec-example: location-refresh / a bracket inside braces does not end the options of \lstinline
    lines = ["Code \\lstinline[alsoletter={]}]!x! and $$", "a", "$$", "b", "$$", "c", "$$"]
    prop = _prop("41", "$$\nb\n$$", "main.tex:L4")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == "main.tex:L4", result.stderr


def test_two_inline_formulas_in_a_text_box_do_not_close_a_display(tmp_path: Path):
    # spec-example: location-refresh / two inline formulas in a text box do not close a display
    lines = ["$$ \\text{$a$$b$} $$"] + DISPLAY
    _unchanged_case(tmp_path, lines, DISPLAY, "main.tex:L2-L5")


def test_braced_verb_argument_ends_at_its_brace(tmp_path: Path):
    # spec-example: location-refresh / a braced \verb argument ends at its brace
    lines = ["Use \\verb{x} \\[", "x=1.", "\\]"]
    _unchanged_case(tmp_path, lines, ["\\[", "x=1.", "\\]"], "main.tex:L1-L3")


def _location_of(tmp_path: Path, lines: list[str], own: list[str], stored: str) -> str:
    prop = _prop("51", "\n".join(own), stored)
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    return _read_props(jsonl)[0]["location"]


SAME_BUT_FOR_WHAT_IS_NOT_PRINTED = [
    # a comment, or a label, that the text leaves out
    (["\\[", "x=1,", "% note", "y=2.", "\\]"], ["\\[", "x=1,", "y=2.", "\\]"]),
    (["\\begin{equation}", "\\label{eq}", "x=1.", "\\end{equation}"], ["\\begin{equation}", "x=1.", "\\end{equation}"]),
    (["\\begin{equation}\\label{eq}", "x=1.", "\\end{equation}"], ["\\begin{equation}", "x=1.", "\\end{equation}"]),
    (["\\begin{align*} \\label{a}\\label{b} % two", "x=1.", "\\label{c}\\end{align*}"], ["\\begin{align*}", "x=1.", "\\end{align*}"]),
    # other runs of white space
    (["Let", "\\[", " x =  1,", " y=2.", "\\]"], ["Let", "\\[", " x = 1,", " y=2.", "\\]"]),
    (["\\begin{theorem}", "", "x =  1.", "", "\\end{theorem}"], ["\\begin{theorem}", "", "x = 1.", "", "\\end{theorem}"]),
    # the text on one line, or wrapped in another way
    (["Let", "\\[", " x=1,", " \\qquad y=2.", "\\]"], ["Let \\[ x=1, \\qquad y=2. \\]"]),
    (["Let", "\\[", "x=1,", "y=2.", "\\]"], ["Let \\[ x=1, y=2.", "\\]"]),
    (["\\[", "x=1,", "y=2.", "\\] % end"], ["\\[ x=1, y=2. \\]"]),
    (["$$", "x=1,", "% note", "y=2.", "$$"], ["$$", "x=1,", "y=2.", "$$"]),
    # other text on the line of a delimiter
    (["So \\[", "x=1.", "\\] and then"], ["\\[ x=1. \\]"]),
]


@pytest.mark.parametrize("stored", ["", "short", "long", "drifted"])
@pytest.mark.parametrize("lines, own", SAME_BUT_FOR_WHAT_IS_NOT_PRINTED)
def test_the_location_covers_a_text_that_differs_in_what_is_not_printed(tmp_path: Path, lines, own, stored):
    # spec-example: location-refresh / the text differs from the manuscript only in what is not printed
    last = 2 + len(lines)
    location = {"": f"L3-L{last}", "short": "L4", "long": f"L2-L{last + 1}", "drifted": f"L1-L{last - 2}"}[stored]
    got = _location_of(tmp_path, ["Before.", "% start"] + lines + ["% end", "After."], own, "main.tex:" + location)
    assert got == f"main.tex:L3-L{last}"


@pytest.mark.parametrize(
    "lines, own, stored, expected",
    [
        # past the text's own closing line
        (["\\[", "x=1,", "% note", "y=2.", "\\]", "\\["], ["\\[", "x=1,", "y=2.", "\\]"], "L1-L6", "L1-L5"),
        (["\\[", "x =  1.", "\\]", "\\[", "\\]"], ["\\[", "x = 1.", "\\]"], "L1-L5", "L1-L3"),
        # the closing line of the list around it
        (["\\begin{itemize}", "\\item a", "\\begin{itemize}", "\\item b", "\\end{itemize}", "\\end{itemize}"],
         ["\\begin{itemize}", "\\item b", "\\end{itemize}"], "L3-L6", "L3-L5"),
        (["\\begin{itemize}", "\\item a", "\\begin{itemize}", "\\item b =  1", "\\end{itemize}", "\\end{itemize}"],
         ["\\item b = 1", "\\end{itemize}"], "L4-L6", "L4-L5"),
        (["\\begin{center}", "\\begin{center}", "a =  1", "\\end{center}", "\\end{center}"],
         ["\\begin{center}", "a = 1", "\\end{center}"], "L1-L5", "L2-L4"),
        # the text has no closing line of its own
        (["Let", "\\[", " x =  1.", "\\]"], ["Let", "\\[", " x = 1."], "L1-L4", "L1-L3"),
        # a delimiter that belongs to the text before
        (["$$", "a", "$$", "b =  1", "After."], ["$$", "b = 1", "$$"], "L3-L4", "L4"),
        # a blank line the text does not have, or other text, in between
        (["x =  1.", "", "\\]"], ["x = 1.", "\\]"], "L1-L3", "L1"),
        (["x =  1.", "Other.", "\\]"], ["x = 1.", "\\]"], "L1-L3", "L1"),
        # a delimiter that is only in a comment or in literal text
        (["\\[ x =  1.", "% \\]"], ["\\[ x = 1.", "\\]"], "L1-L2", "L1"),
        (["$$", "a", "$$", "b =  1", "$$"], ["$$", "b = 1", "$$"], "L3-L5", "L4"),
        # past the end of the file
        (["\\[", "x =  1.", "\\]"], ["\\[", "x = 1.", "\\]"], "L1-L9", "L1-L3"),
    ],
)
def test_a_line_that_is_not_of_the_text_is_not_covered(tmp_path: Path, lines, own, stored, expected):
    # spec-example: location-refresh / a line that is not of the text is not covered
    assert _location_of(tmp_path, lines, own, stored) == f"main.tex:{expected}"


@pytest.mark.parametrize(
    "literal",
    [
        ["\\string\\["],
        ["\\string \\["],
        ["\\string%", "\\["],
        ["\\string\\\\\\string\\["],
        ["\\string", "\\["],  # the token may stand on the next line
        ["\\string% one", "  % two", "%", "\\["],  # after any number of comments
    ],
)
def test_a_delimiter_after_string_is_not_one(tmp_path: Path, literal):
    # spec-example: location-refresh / a delimiter after \string is not one
    lines = ["\\["] + literal + ["x=1.", "\\]"]
    prop = _prop("50", "\\[\nx=1.\n\\]", f"main.tex:L{len(lines) - 1}")
    jsonl, tex_path = _write_pair(tmp_path, [prop], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 0, result.stderr
    assert _read_props(jsonl)[0]["location"] == f"main.tex:L{len(lines) - 1}", result.stderr


def test_a_dollar_after_string_does_not_change_the_count(tmp_path: Path):
    # spec-example: location-refresh / a dollar after \string does not change the count
    lines = ["Type \\string$ here."] + DISPLAY
    _unchanged_case(tmp_path, lines, DISPLAY, "main.tex:L2-L5")


@pytest.mark.parametrize(
    "before",
    [["Print \\char`$ and \\string\\"], ["Text $p \\string % c", "\\"], ["Text $p \\string\\"]],
)
def test_a_line_end_after_string_still_counts_toward_a_blank_line(tmp_path: Path, before):
    # spec-example: location-refresh / a line end after \string still counts toward a blank line
    lines = before + [""] + DISPLAY
    first = len(before) + 2
    _unchanged_case(tmp_path, lines, DISPLAY, f"main.tex:L{first}-L{first + 3}")


@pytest.mark.parametrize(
    "before",
    [
        ["Where $\\text{a % {", "b}$ holds."],
        ["$$ \\text{a % }", "$b$$c$} $$"],
        ["$$ \\text{a \\% } $$"],
        ["$$ \\hbox{\\url{http://x/a%20b}} $$"],
        ["$$ \\hbox{\\verb|%}|} $$"],
        ["$$ \\parbox{2cm % }", "}{$a$$b$} $$"],
        ["$$ \\makebox[2cm % ]", "]{$a$$b$} $$"],
    ],
)
def test_a_comment_in_a_text_box_is_a_comment(tmp_path: Path, before):
    # spec-example: location-refresh / a comment in a text box is a comment
    first = len(before) + 1
    _unchanged_case(tmp_path, before + DISPLAY, DISPLAY, f"main.tex:L{first}-L{first + 3}")


@pytest.mark.parametrize(
    "before",
    [
        ["\\begin%", "{verbatim} $$ \\end{verbatim}"],
        ["See \\href% note", "  {http://x/$$}{x}."],
        ["$$ \\parbox% a", "[t]% b", "{2cm}% c", "{$a$$b$} $$"],
        ["$$ \\text%", "{$a$$b$} $$"],
        ["\\begin% one", "% two", "{verbatim} $$ \\end{verbatim}"],
        ["See \\lstinline% c", "!$$! here."],
    ],
)
def test_a_comment_between_a_control_word_and_its_argument_is_skipped(tmp_path: Path, before):
    # spec-example: location-refresh / a comment between a control word and its argument is skipped
    first = len(before) + 1
    _unchanged_case(tmp_path, before + DISPLAY, DISPLAY, f"main.tex:L{first}-L{first + 3}")


@pytest.mark.parametrize("command", ["\\verb", "\\url", "\\path"])
def test_a_percent_sign_after_a_literal_command_is_a_character(tmp_path: Path, command):
    # spec-example: location-refresh / a percent sign after a literal command is a character
    lines = [f"See {command}%x% \\[", "x=1.", "\\]"]
    _unchanged_case(tmp_path, lines, ["\\[", "x=1.", "\\]"], "main.tex:L1-L3")


def test_a_comment_before_a_blank_line_is_not_skipped(tmp_path: Path):
    # spec-example: location-refresh / a comment before a blank line is not skipped
    lines = ["\\begin% c", "", "{verbatim}", "", "Let", "\\[", "x=1.", "\\]"]
    _unchanged_case(tmp_path, lines, ["Let", "\\[", "x=1.", "\\]"], "main.tex:L5-L8")


@pytest.mark.parametrize(
    "open_, inner, close, own",
    [
        ("\\[ \\parbox{9cm}{", ["We have", "\\begin{align*}", "x &= 1", "\\end{align*}"], "} \\]", slice(0, 4)),
        ("$$ \\fbox{\\parbox{9cm}{", ["We have", "\\[", "x=1.", "\\]"], "}} $$", slice(0, 4)),
        ("$$ \\parbox{9cm}{", ["We have", "$$", "x=1.", "$$"], "} $$", slice(0, 4)),
        ("$ \\text{", ["\\begin{tabular}{c}", "a", "\\end{tabular}"], "} $", slice(0, 3)),
    ],
)
def test_a_delimiter_inside_a_text_box_is_live(tmp_path: Path, open_, inner, close, own):
    # spec-example: location-refresh / a delimiter inside a text box is live
    lines = [open_] + inner + [close] + DISPLAY
    _unchanged_case(tmp_path, lines, inner[own], f"main.tex:L2-L{1 + len(inner)}")
    _unchanged_case(tmp_path, lines, DISPLAY, f"main.tex:L{len(inner) + 3}-L{len(inner) + 6}")


@pytest.mark.parametrize(
    "box",
    ["\\fbox{%s}", "\\makebox{%s}", "\\makebox[2cm][l]{%s}", "\\framebox[2cm]{%s}", "\\parbox{2cm}{%s}",
     "\\parbox[t][3cm][c]{2cm}{%s}", "\\parbox\\linewidth{%s}", "\\parbox[t]\\linewidth {%s}",
     "\\fbox{\\parbox{2cm}{a {b} %s}}", "\\textup{%s}", "\\textsc{%s}", "\\textsl{%s}", "\\textmd{%s}",
     "\\shortintertext{%s}"],
)
def test_formulas_in_any_text_box_do_not_close_a_display(tmp_path: Path, box):
    # spec-example: location-refresh / formulas in any text box do not close a display
    lines = ["$$ " + box % "$a$$b$" + " $$"] + DISPLAY
    _unchanged_case(tmp_path, lines, DISPLAY, "main.tex:L2-L5")


# ---- what TeX does after \string and \let (issue 250) ----

@pytest.mark.parametrize(
    "before",
    [
        ["Text $p \\string", "", "$ and"],
        ["Text $p \\string% c", "  ", "$ and"],
        ["Text $p \\string", "", "", "and"],
    ],
)
def test_string_takes_the_end_of_a_paragraph(tmp_path: Path, before):
    # spec-example: location-refresh / an empty line after \string is its token
    first = len(before) + 1
    _unchanged_case(tmp_path, before + DISPLAY, DISPLAY, f"main.tex:L{first}-L{first + 3}")


@pytest.mark.parametrize("before", [["Type \\string\\begin{verbatim} here."], ["Type \\string$$a$ here."]])
def test_string_takes_one_token(tmp_path: Path, before):
    # spec-example: location-refresh / \string takes one token
    _unchanged_case(tmp_path, before + DISPLAY, DISPLAY, "main.tex:L2-L5")


@pytest.mark.parametrize(
    "definition",
    ["\\let\\quotecs=\\string", "\\let\\quotecs\\string", "\\global\\let \\quotecs = \\string", "\\let\\open=\\[",
     "\\let\\dollar=$", "\\let\\dollar$", "\\let\\commands=\\verb"],
)
def test_the_tokens_of_let_are_not_carried_out(tmp_path: Path, definition):
    # spec-example: location-refresh / the tokens of \let are not carried out
    _unchanged_case(tmp_path, [definition, "\\[", "x=1.", "\\]"], ["\\[", "x=1.", "\\]"], "main.tex:L2-L4")
    _unchanged_case(tmp_path, [definition] + DISPLAY, DISPLAY, "main.tex:L2-L5")


# ---- literal text and text boxes (issue 252) ----

@pytest.mark.parametrize("argument", ["{a%b}", "{x$$y}", "|a%b|"])
def test_nolinkurl_is_read_as_url_is(tmp_path: Path, argument):
    # spec-example: location-refresh / \nolinkurl is read as \url is
    _unchanged_case(tmp_path, ["$$", f"\\hbox{{\\nolinkurl{argument}}}", "$$"] + DISPLAY, DISPLAY, "main.tex:L4-L7")
    _unchanged_case(tmp_path, [f"See \\nolinkurl{argument}."] + DISPLAY, DISPLAY, "main.tex:L2-L5")


@pytest.mark.parametrize(
    "before",
    [
        # an empty line in a box ends the math mode of the box only
        ["A $\\parbox{9cm}{a", "", "b}$ B."],
        ["$$ \\parbox{9cm}{a $p", "", "b $q$} $$"],
        # the mode around a box returns also when math is open inside
        ["$$ \\hbox{a $p} $$"],
        ["A $\\hbox{a \\(p}$ B."],
        # the braces of a box around another
        ["$$ \\fbox{{a $\\hbox{b}$} $e$$f$} $$"],
        # a comment after a width without braces
        ["$$ \\parbox\\linewidth% c", "{$a$$b$} $$"],
    ],
)
def test_the_mode_in_a_text_box_and_around_it(tmp_path: Path, before):
    # spec-example: location-refresh / the mode in a text box and the mode around it
    first = len(before) + 1
    _unchanged_case(tmp_path, before + DISPLAY, DISPLAY, f"main.tex:L{first}-L{first + 3}")


def test_boxes_that_never_close_do_not_slow_the_scan(tmp_path: Path):
    lines = ["$$ \\parbox{ a $$", ""] * 3000 + DISPLAY
    jsonl, tex_path = _write_pair(tmp_path, [_prop("60", "\n".join(DISPLAY), "main.tex:L6001-L6004")], "\n".join(lines) + "\n")
    command = [sys.executable, str(SCRIPT), "--jsonl", str(jsonl), "--tex", str(tex_path)]
    assert subprocess.run(command, capture_output=True, timeout=8).returncode == 0


# ---- which place, and which differences count (issue 248) ----

EQUATION = ["\\begin{equation}", "x=1.", "\\end{equation}"]
LABELLED = ["\\begin{equation}", "\\label{b}", "x=1.", "\\end{equation}"]


@pytest.mark.parametrize(
    "lines, own, stored, expected",
    [
        (["We take x=1."] + EQUATION, EQUATION, "L2-L4", "L2-L4"),
        (["We take x=1."] + EQUATION, EQUATION, "L1", "L2-L4"),
        (EQUATION + ["So x=1."], EQUATION, "L4", "L1-L3"),
        (EQUATION + LABELLED, EQUATION, "L4-L7", "L4-L7"),
        (EQUATION + LABELLED, EQUATION, "L1-L3", "L1-L3"),
        (LABELLED + EQUATION, EQUATION, "L5-L7", "L5-L7"),
        # the second place begins within the first
        (["x=1."] + EQUATION + ["y"] + EQUATION, ["x=1."] + EQUATION, "L1-L4", "L1-L4"),
        (["\\[", "x=1.", "\\]", "x=1."] + EQUATION, ["x=1."] + EQUATION, "L4-L7", "L4-L7"),
        (["\\begin{itemize}", "\\item We have", "\\item We have", "\\end{itemize}", "We have", "x"],
         ["\\begin{itemize}", "\\item We have", "\\item We have", "\\end{itemize}"], "L1-L4", "L1-L4"),
        # its delimiters bring a place nearer
        (["\\begin{theorem} \\[ x=1. \\] \\end{theorem}", "a", "b", "\\begin{theorem}", "\\[", "x=1.", "\\]", "\\end{theorem}"],
         ["\\begin{theorem}", "\\[", "x=1.", "\\]", "\\end{theorem}"], "L3", "L4-L8"),
        # an environment is no display
        (["\\begin{theorem}", "x=1.", "\\end{theorem}"] + EQUATION, EQUATION, "L1-L3", "L4-L6"),
        # no place holds the delimiters: the nearest text
        (["We take x=1.", "Then", "x=1."], EQUATION, "L3", "L3"),
        # a text with no delimiter of its own: the nearest text, as before
        (["We take x=1."] + EQUATION, ["x=1."], "L1", "L1"),
        (["We take x=1."] + EQUATION, ["x=1."], "L3", "L3"),
        (["x=1 \\, y.", "x=1 y."], ["x=1 y."], "L1", "L1"),
        (["x=1 y.", "x=1 \\, y."], ["x=1 y."], "L2", "L2"),
    ],
)
def test_of_several_places_the_nearest_whole_one_is_taken(tmp_path: Path, lines, own, stored, expected):
    # spec-example: location-refresh / of several places the nearest that holds the whole text is taken
    assert _location_of(tmp_path, lines, own, stored) == f"main.tex:{expected}"


THEOREM = ["\\begin{theorem}", "x=1.", "\\end{theorem}"]
SAME_TO_THE_NORMALIZATION = [
    (["\\begin{equation*}", "x=1.", "\\end{equation*}"], EQUATION),
    (["$$", "x=1.", "$$"], ["\\[", "x=1.", "\\]"]),
    (["\\[", "x=1.", "\\]"], ["$$", "x=1.", "$$"]),
    (["\\begin{align*}", "x &= 1 \\\\", "y &= 2", "\\end{align*}"], ["\\[", "x = 1", "y = 2", "\\]"]),
    (["\\begin{theorem}[Of Foo]", "x=1.", "\\end{theorem}"], THEOREM),
    (["\\begin{lemma}", "x=1.", "\\end{lemma}"], THEOREM),
    (["\\begin{theorem}", "", "x=1.", "", "\\end{theorem}"], THEOREM),
    (["\\begin{theorem}", "\\[", "x=1.", "\\]", "\\end{theorem}"], THEOREM),
    (THEOREM, ["\\begin{theorem}", "\\[", "x=1.", "\\]", "\\end{theorem}"]),
    (["\\[", "x=1, \\qquad y=2.", "\\]"], ["\\[", "x=1, y=2.", "\\]"]),
    (["\\[", "x=1 \\, y.", "\\]"], ["\\[", "x=1 y.", "\\]"]),
    (["\\[", "\\alpha =1.", "\\]"], ["\\[", "α =1.", "\\]"]),
    (["\\begin{itemize}", "\\item a", "", "\\item b", "\\end{itemize}"], ["\\begin{itemize}", "\\item a", "\\item b", "\\end{itemize}"]),
    (["\\begin{itemize}", "\\item a b", "\\end{itemize}"], ["\\begin{itemize}", "a b", "\\end{itemize}"]),
    (["\\begin{center}", "\\noindent", "\\textbf{a b}", "\\end{center}"], ["\\begin{center}", "a b", "\\end{center}"]),
    (["\\item", "a  b"], ["\\item a b"]),
    # the same words before the delimiter, on its line
    (["So x=1. \\[ x=1.", "\\]"], ["\\[", "x=1.", "\\]"]),
    # the text of a box
    (["$$", "\\text{w} y", "$$"], ["\\begin{equation}", "\\text{w} y", "\\end{equation}"]),
    # an empty line that both have
    (["x =  1.", "", "\\["], ["x = 1.", "", "\\["]),
    # labels in rare forms
    (["\\begin{equation}\\label{e{a}}", "x=1.", "\\end{equation}"], EQUATION),
    (["\\begin{equation}\\label {eq}", "x=1.", "\\label", "{e2}\\end{equation}"], EQUATION),
]


@pytest.mark.parametrize("stored", ["whole", "short"])
@pytest.mark.parametrize("lines, own", SAME_TO_THE_NORMALIZATION)
def test_the_location_covers_a_text_that_is_the_same_to_the_normalization(tmp_path: Path, lines, own, stored):
    # spec-example: location-refresh / a difference that the normalization ignores
    last = 1 + len(lines)
    location = {"whole": f"L2-L{last}", "short": "L3"}[stored]
    assert _location_of(tmp_path, ["Before."] + lines + ["After."], own, location) == f"main.tex:L2-L{last}"


@pytest.mark.parametrize(
    "lines, own, stored, expected",
    [
        # the display became an inline formula, or lies in another kind of environment
        (["Let $x=1.$ be"], ["\\[", "x=1.", "\\]"], "L1", "L1"),
        (THEOREM, EQUATION, "L1-L3", "L2"),
        (EQUATION, THEOREM, "L1-L3", "L2"),
        # one side only
        (["\\[", "x=1.", "Then"], ["\\[", "x=1.", "\\]"], "L1-L3", "L2"),
        # printed text in between
        (["\\begin{theorem}", "Now", "x=1.", "\\end{theorem}"], THEOREM, "L1-L4", "L3"),
        # an empty line, which no display holds
        (["x =  1.", "", "\\]"], ["x = 1.", "\\]"], "L1-L3", "L1"),
        # a delimiter that opens another display, or closes the one before
        (["x =  1.", "$$", "y", "$$"], ["x = 1.", "$$"], "L1", "L1"),
        (["$$", "a", "$$", "b =  1", "$$", "c", "$$"], ["$$", "b = 1"], "L4", "L4"),
        (["x =  1.", "\\[", "y", "\\]"], ["x = 1.", "\\]"], "L1", "L1"),
    ],
)
def test_a_text_whose_delimiters_are_not_there_keeps_the_lines_of_the_printed_text(tmp_path: Path, lines, own, stored, expected):
    # spec-example: location-refresh / a delimiter that is not there is not looked for elsewhere
    assert _location_of(tmp_path, lines, own, stored) == f"main.tex:{expected}"


@pytest.mark.parametrize(
    "lines, own",
    [
        (["Let", "\\begin{equation}\\label{e}", "x=1.", "\\end{equation}"], ["Let"] + EQUATION),
        (["\\[", "x = 1.", "\\]"], ["\\[", "x=1.", "\\]"]),
    ],
)
def test_a_difference_in_the_printed_text_is_refused(tmp_path: Path, lines, own):
    # spec-example: location-refresh / a difference within the printed text is refused
    location = f"main.tex:L1-L{len(lines)}"
    jsonl, tex_path = _write_pair(tmp_path, [_prop("61", "\n".join(own), location)], "\n".join(lines) + "\n")
    result = _run(jsonl, tex_path)
    assert result.returncode == 1
    assert "NOT in main.tex — leaving location unchanged" in result.stderr
    assert _read_props(jsonl)[0]["location"] == location


def test_the_environments_are_those_the_normalization_drops():
    """A name added to `_lib/normalize.py` has to be added to the location refresh too."""
    path = REPO_ROOT / "plugins" / "propositions" / "scripts" / "refresh-prop-locations.py"
    spec = importlib.util.spec_from_file_location("refresh_prop_locations", path)
    refresh = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(refresh)
    patterns = [step.pattern.pattern for step in normalize.STEPS if isinstance(step, normalize.RegexStep)]
    names = [re.match(r"\\\\(?:begin|end)\\\{\(?([a-z|]+)", pattern) for pattern in patterns]
    assert set(refresh._DISPLAY_ENVS + refresh._TEXT_ENVS) == {n for m in names if m for n in m[1].split("|")}


FAR = [f"Line {n} of other text." for n in range(60)]


@pytest.mark.parametrize(
    "lines, own, stored, expected",
    [
        (["We take x=1. here"], EQUATION, "L1", "L1"),
        (["\\begin{equation}\\tag{A}", "x=1.", "\\end{equation}"], EQUATION, "L1-L3", "L2"),
        (["\\begin{remark}", "x=1.", "\\end{remark}"], THEOREM, "L1-L3", "L2"),
        (["\\begin {equation}", "x=1.", "\\end {equation}"], EQUATION, "L1-L3", "L1-L3"),
    ],
)
def test_a_place_whose_delimiters_changed_is_not_left_for_a_far_copy(tmp_path: Path, lines, own, stored, expected):
    # spec-example: location-refresh / of several places the nearest that holds the whole text is taken
    assert _location_of(tmp_path, lines + FAR + [""] + own, own, stored) == f"main.tex:{expected}"


@pytest.mark.parametrize("between", range(34, 44))
@pytest.mark.parametrize("own", [["Alpha beta gamma."], ["Alpha beta", "gamma."], ["\\[", "x=1", "\\]"]])
def test_equal_texts_at_any_distance_are_told_apart(tmp_path: Path, own, between):
    lines = own + FAR[:between] + own
    first, second = f"L1-L{len(own)}", f"L{len(lines) - len(own) + 1}-L{len(lines)}"
    if len(own) == 1:
        first, second = "L1", f"L{len(lines)}"
    assert _location_of(tmp_path, lines, own, first) == f"main.tex:{first}"
    assert _location_of(tmp_path, lines, own, second) == f"main.tex:{second}"


@pytest.mark.parametrize(
    "lines, own, stored",
    [
        # an empty line in a box ends the math mode of the box, not that around it
        (["$$ \\parbox{9cm}{a $p", "", "Let", "$$", "x=1.", "$$", "} $$"], ["Let", "$$", "x=1.", "$$"], "L3-L6"),
        # the braces of a box are counted apart from those of the box around it
        (["$$ \\fbox{{a $\\hbox{b}$} e} $$", "Let", "$$", "x=1.", "$$"], ["Let", "$$", "x=1.", "$$"], "L2-L5"),
        # a label with braces inside ends at its own brace
        (["\\begin{equation}\\label{e{a}b}", "x=1.", "\\end{equation}"], EQUATION, "L1-L3"),
    ],
)
def test_nested_boxes_and_braces(tmp_path: Path, lines, own, stored):
    assert _location_of(tmp_path, lines, own, stored) == f"main.tex:{stored}"


def test_the_first_of_two_equally_near_places_is_taken(tmp_path: Path):
    assert _location_of(tmp_path, ["a b.", "c", "a b."], ["a b."], "L2") == "main.tex:L1"


@pytest.mark.parametrize(
    "lines, own, stored, expected",
    [
        (["A formula to", "display", "x=1.", "\\]"], ["\\[", "x=1.", "\\]"], "L3", "L3"),
        (["The next", "environment", "x=1.", "\\end{theorem}"], THEOREM, "L3", "L3"),
    ],
)
def test_the_name_of_a_kind_of_delimiter_is_no_delimiter(tmp_path: Path, lines, own, stored, expected):
    """A word in the manuscript that reads like the name the script has for a delimiter."""
    assert _location_of(tmp_path, lines, own, stored) == f"main.tex:{expected}"
