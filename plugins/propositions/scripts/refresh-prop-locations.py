#!/usr/bin/env python3
"""Refresh propositions location field from current main.tex (#106 Option 1).

For each prop in a propositions JSONL file, find the actual line range where
prop.text appears in main.tex and update the `location` field accordingly.

Uses validator's `normalize_for_match` throughout: an R1 existence check
against the whole-text normalized form, then a windowed locator that
normalizes each candidate MAX_SPAN-line window as one whole string and tests
substring containment. Normalizing whole windows (rather than per line) makes
context-dependent rules — macro / comment / math-delimiter stripping whose
span crosses a source-wrap boundary — resolve correctly, which the earlier
per-line search space could not do (#137).

Usage:
    python3 scripts/refresh-prop-locations.py --jsonl PATH [--tex PATH] [--dry-run]

Exits:
    0 — all props refreshed (or already accurate)
    1 — at least one prop's text not found (R1) or not anchorable (windowed)
    2 — usage / IO error

Refs PsychQuantHsu/psychophysical_representations#106
Refs PsychQuantHsu/psychophysical_representations#137
"""
from __future__ import annotations

import argparse
import bisect
import importlib.util
import json
import os
import re
import sys
from typing import Iterator, NamedTuple
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_TEX = SCRIPT_DIR.parent / "manuscript" / "main.tex"

sys.path.insert(0, str(SCRIPT_DIR))
from _lib.latex_env_parser import (  # noqa: E402
    InputTreeError,
    parse_location_v16,
    resolve_input_tree,
)
from _lib.normalize import normalize_with_map  # noqa: E402

# Windowed-locator span: each candidate window is MAX_SPAN source lines. The
# longest range-form prop in main.jsonl spans 12 source lines; 40 gives >3x
# headroom. A prop whose true source span exceeds MAX_SPAN cannot be anchored
# and is reported as a loud `anchor_failed` (#137).
MAX_SPAN = 40


def load_validator():
    """Import validate-propositions.py via importlib (filename has hyphen)."""
    spec = importlib.util.spec_from_file_location(
        "validator", SCRIPT_DIR / "validate-propositions.py"
    )
    if spec is None or spec.loader is None:
        raise RuntimeError("Could not load validate-propositions.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def precompute_window_norms(tex_lines: list[str], normalize_fn) -> list[str]:
    """Normalized form of the MAX_SPAN-line window starting at each line.

    `window_norms[s]` (0-indexed) is `normalize_fn` applied to the joined block
    `tex_lines[s : s + MAX_SPAN]`. Computed once per run; `find_prop_spans` then
    locates props by cheap substring checks against this cache.

    Each window is normalized as one whole multi-line string, so
    context-dependent rules in `normalize_for_match` (macro / comment /
    math-delimiter stripping whose span crosses a source-wrap boundary) resolve
    correctly — which the earlier per-line search space could not do (#137).
    """
    return [
        normalize_fn("\n".join(tex_lines[s:s + MAX_SPAN]))
        for s in range(len(tex_lines))
    ]


def _grow_end(
    normalized_prop: str, tex_lines: list[str], normalize_fn, start: int
) -> int | None:
    """Smallest end line `e` (>= start) such that the normalized join of
    `tex_lines[start..e]` contains `normalized_prop`.

    None when no `e` within MAX_SPAN lines works (defensive — a caller only
    grows from a `start` whose MAX_SPAN window already contained the prop).
    """
    last = min(start + MAX_SPAN, len(tex_lines))
    for end in range(start, last + 1):
        if normalized_prop in normalize_fn("\n".join(tex_lines[start - 1:end])):
            return end
    return None


def find_prop_spans(
    normalized_prop: str,
    window_norms: list[str],
    tex_lines: list[str],
    normalize_fn,
) -> list[tuple[int, int]]:
    """Every (start_line, end_line) at which a prop stands in main.tex, via windowed search.

    `normalized_prop` is the prop's text already passed through `normalize_fn`.
    `window_norms[s]` is the normalized MAX_SPAN-line window starting at the
    1-indexed line `s + 1` (see `precompute_window_norms`).

    `starts` collects every 1-indexed line whose MAX_SPAN-window contains the
    prop. Distinct occurrences are then separated:

    - Common case — no window contains the prop more than once: the MAX of a
      maximal contiguous run of `starts` is the true start line of an occurrence
      (a window starting at `s` contains the prop iff `s` is at or before the
      start, so the largest such `s` is the start). That occurrence, which ends at
      `e`, is seen from `e - MAX_SPAN + 1` on; a run that begins earlier also holds
      the one before it, whose windows end where these begin.
    - Duplicate case — some window contains the prop twice (a verbatim repeat
      within MAX_SPAN lines, which may overlap the first): each `start` is
      resolved to the minimal end line of its span via `_grow_end`. One distinct
      end line is one occurrence, and the largest start resolving to it is that
      occurrence's true start.

    `locate` chooses among them. Empty when the prop matches no window —
    genuinely un-anchorable within MAX_SPAN lines (source span longer, or
    absent). The caller counts this as a loud `anchor_failed` — never a silent
    mis-write.
    """
    if not normalized_prop.strip():
        return []  # empty / whitespace-only prop — not locatable

    starts = [
        t
        for t in range(1, len(window_norms) + 1)
        if normalized_prop in window_norms[t - 1]
    ]
    if any(w.find(normalized_prop) != w.rfind(normalized_prop) for w in (window_norms[t - 1] for t in starts)):
        # A window sees the prop twice — resolve each start to its span's end
        # line; one distinct end == one occurrence, largest start wins per end.
        by_end: dict[int, int] = {}
        for t in starts:
            e = _grow_end(normalized_prop, tex_lines, normalize_fn, t)
            if e is not None and t > by_end.get(e, 0):
                by_end[e] = t
        occurrences = sorted((t, e) for e, t in by_end.items())
    elif starts:
        # The max of each contiguous run is a true start line.
        runs: list[list[int]] = []
        for s in starts:
            if runs and s == runs[-1][1] + 1:
                runs[-1][1] = s
            else:
                runs.append([s, s])
        occurrences = []
        for first, t in reversed(runs):
            while t >= first:
                e = _grow_end(normalized_prop, tex_lines, normalize_fn, t)
                occurrences.append((t, e))
                if e is None:
                    break
                t = min(t - 1, e - MAX_SPAN)
        occurrences.reverse()
    else:
        return []

    return [(t, e) for t, e in occurrences if e is not None]


_VERBATIM_ENVS = frozenset(
    {"verbatim", "Verbatim", "BVerbatim", "lstlisting", "minted", "comment", "filecontents"}
)
_ENV_ARG = re.compile(r"\{([A-Za-z]+\*?)\}")


class _TexScan(NamedTuple):
    """What one left-to-right pass over a manuscript file found (issue 110)."""

    text: str  # the lines, joined
    line_starts: list[int]  # offset of each line in the joined text
    live: bytearray  # 1 where a character is code: not a comment, not literal text
    control_starts: frozenset[int]  # offsets where a control sequence starts
    display_roles: dict[int, str]  # offset of each `$$` -> "open" or "close"
    comments: dict[int, int]  # offset of each comment -> where it ends


_EMPTY_LINE = re.compile(r"\n[ \t]*(?=\n|\Z)")


def _skip_group(text: str, i: int) -> int:
    """End of the braced group that opens at `i` (`text[i] == "{"`): its matching
    `}`, escaped `\\{` and `\\}` not counting; the end of the text if it never closes."""
    depth, j, n = 0, i, len(text)
    while j < n:
        c = text[j]
        if c == "\\":
            j += 2
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return j + 1
        j += 1
    return n


def _skip_argument(text: str, i: int, close: str) -> int:
    """End of the argument that opens at `i` and closes with `close`, `}` or `]`,
    outside braces, comments left out; `i` when it does not close before an empty line."""
    depth, j, n = 0, i + 1, len(text)
    while j < n:
        c = text[j]
        if c == "%":
            end = text.find("\n", j)
            j = n if end < 0 else end
            continue
        if c == close and depth == 0:
            return j + 1
        if c == "\n" and _EMPTY_LINE.match(text, j):
            return i
        depth += (c == "{") - (c == "}")
        j += 2 if c == "\\" else 1
    return i


def _skip_delimited(text: str, i: int) -> int:
    """End of a literal argument starting at `i`: a braced group, or up to the
    next copy of the delimiter on the same line."""
    if i >= len(text) or text[i] == "\n":
        return i
    if text[i] == "{":
        return _skip_group(text, i)
    j = text.find(text[i], i + 1)
    eol = text.find("\n", i + 1)
    if j < 0 or (0 <= eol < j):
        return len(text) if eol < 0 else eol
    return j + 1


def _skip_spaces(text: str, i: int, comments: bool = True) -> int:
    """TeX skips spaces after a control word before reading its argument, and
    one line end with the spaces after it, unless the next line is blank. A
    comment goes with its line end, and any number of them may follow; without
    `comments`, a `%` is a character, as it is after `\\verb` or `\\url`."""
    n = len(text)
    while True:
        while i < n and text[i] in " \t":
            i += 1
        comment = comments and i < n and text[i] == "%"
        end = text.find("\n", i) if comment else i
        if not (0 <= end < n and text[end] == "\n"):
            return i
        j = end + 1
        while j < n and text[j] in " \t":
            j += 1
        if j >= n or text[j] == "\n":
            return i
        i = j
        if not comment and not (comments and text[i] == "%"):
            return i


def _skip_token(text: str, i: int) -> int:
    """End of the token that starts at `i`: a control sequence, one character, or
    the `\\par` that TeX makes of an empty line. `i` is a place `_skip_spaces`
    returned, so the line after a comment or a line end there is empty."""
    n = len(text)
    if text[i:i + 1] == "%":
        end = text.find("\n", i)
        i = n if end < 0 else end
    if i >= n:
        return i
    if text[i] == "\n":
        end = text.find("\n", i + 1)
        return n if end < 0 else end
    if text[i] != "\\":
        return i + 1
    j = i + 1
    while j < n and text[j].isascii() and text[j].isalpha():
        j += 1
    if j == i + 1 and text[j:j + 1] != "\n":  # a line end is left to the scan
        j = min(i + 2, n)
    return j


def _skip_bracket(text: str, i: int) -> int:
    """End of the optional `[…]` that opens at `i`: the first `]` on its line
    outside braces; the line end if there is none."""
    depth, j, n = 0, i + 1, len(text)
    while j < n and text[j] != "\n":
        c = text[j]
        if c == "\\":
            j += 2
            continue
        if c == "{":
            depth += 1
        elif c == "}" and depth > 0:
            depth -= 1
        elif c == "]" and depth == 0:
            return j + 1
        j += 1
    return j


_TEXT_BOXES = frozenset(
    {"text", "mbox", "hbox", "textrm", "textit", "textbf", "textsf", "texttt", "textnormal", "intertext",
     "fbox", "makebox", "framebox", "parbox", "textup", "textsc", "textsl", "textmd", "shortintertext"}
)


# Commands whose argument is literal text: a braced one, or up to the next copy
# of another delimiter.
_LITERAL = frozenset({"url", "path", "nolinkurl"})
_LENGTH = re.compile(r"\\[A-Za-z]+")


def _box_argument(text: str, name: str, i: int) -> int:
    """Where the text of the box `name` starts, `i` being the place after the
    command: past the optional arguments of a box that takes them, and past the
    width of `\\parbox`, a braced one or a length such as `\\linewidth`."""
    if name in ("makebox", "framebox", "parbox"):
        while text[i:i + 1] == "[" and (end := _skip_argument(text, i, "]")) > i:
            i = _skip_spaces(text, end)
    if name == "parbox" and text[i:i + 1] == "{":
        i = _skip_spaces(text, _skip_argument(text, i, "}"))
    elif name == "parbox" and (length := _LENGTH.match(text, i)):
        i = _skip_spaces(text, length.end())
    return i


def _scan_tex(tex_lines: list[str]) -> _TexScan:
    """Read a manuscript file as TeX does, as far as delimiters need it.

    Comments, control symbols (`\\\\`, `\\$`), the literal arguments of `\\verb`,
    `\\lstinline`, `\\url`, `\\path`, `\\nolinkurl` and the first of `\\href`,
    verbatim-like environments up to their exact `\\end{…}`, the token after
    `\\string`, which is typeset (issue 157), the two of `\\let`, which are not
    carried out (issue 250), and math mode (`$`, `$$`, `\\[…\\]`,
    `\\(…\\)`; a blank line ends it). The text of a box in a formula is read by the
    same rules from text mode on, and the mode around it returns with its closing
    brace (issue 159). One pass replaces the regex masking of
    verify round 5, whose order of rules kept missing nested cases (round 6).
    """
    text = "\n".join(tex_lines)
    starts, pos = [], 0
    for line in tex_lines:
        starts.append(pos)
        pos += len(line) + 1
    n = len(text)
    live = bytearray(n)
    controls: set[int] = set()
    comments: dict[int, int] = {}
    roles: dict[int, str] = {}
    mode = "text"  # text | inline | display | bracket | paren
    boxes: list[tuple[int, str]] = []  # open text boxes: brace depth inside, mode around
    depth = 0
    i = 0
    while i < n:
        c = text[i]
        if c == "%":
            j = text.find("\n", i)
            comments[i] = i = n if j < 0 else j
            continue
        if c == "\n":
            j = i + 1
            while j < n and text[j] in " \t":
                j += 1
            if j >= n or text[j] == "\n":
                mode = "text"  # a blank line ends any math mode
            i += 1
            continue
        if c == "\\":
            k = i + 1
            while k < n and text[k].isascii() and text[k].isalpha():
                k += 1
            word = k > i + 1
            if not word and text[k:k + 1] != "\n":
                k = min(i + 2, n)  # a `\\` at a line end leaves the line end to the scan
            name = text[i + 1:k]
            controls.add(i)
            live[i:k] = b"\x01" * (k - i)
            literal = name == "verb" or name in _LITERAL
            a = _skip_spaces(text, k, comments=not literal) if word else k
            if name == "string":
                k = _skip_token(text, a)
            elif name == "let":
                a = _skip_spaces(text, _skip_token(text, a))
                k = _skip_token(text, _skip_spaces(text, a + 1) if text[a:a + 1] == "=" else a)
            elif name == "verb":
                a += 1 if text[a:a + 1] == "*" else 0
                k = _skip_delimited(text, a)
            elif name == "lstinline":
                if text[a:a + 1] == "[":
                    a = _skip_spaces(text, _skip_bracket(text, a))
                k = _skip_delimited(text, a)
            elif name in _LITERAL:
                k = _skip_delimited(text, a)
            elif name == "href":
                if text[a:a + 1] == "[":
                    a = _skip_spaces(text, _skip_bracket(text, a))
                k = _skip_group(text, a) if text[a:a + 1] == "{" else k
            elif name in _TEXT_BOXES and mode != "text":
                a = _box_argument(text, name, a)
                if text[a:a + 1] == "{":
                    boxes.append((depth, mode))
                    mode, depth, k = "text", 0, a + 1
            elif name == "begin":
                m = _ENV_ARG.match(text, a)
                if m and m.group(1).rstrip("*") in _VERBATIM_ENVS:
                    end_token = "\\end{" + m.group(1) + "}"
                    j = text.find(end_token, m.end())
                    if j < 0:
                        k = n
                    else:
                        controls.add(j)
                        live[j:j + len(end_token)] = b"\x01" * len(end_token)
                        k = j + len(end_token)
            elif name == "[" and mode == "text":
                mode = "bracket"
            elif name == "]" and mode == "bracket":
                mode = "text"
            elif name == "(" and mode == "text":
                mode = "paren"
            elif name == ")" and mode == "paren":
                mode = "text"
            i = k
            continue
        live[i] = 1
        if boxes and c == "{":
            depth += 1
        elif boxes and c == "}":
            if depth:
                depth -= 1
            else:
                depth, mode = boxes.pop()
        if c == "$":
            double = text[i + 1:i + 2] == "$"
            if mode == "text" and double:
                roles[i], mode = "open", "display"
            elif mode == "text":
                mode = "inline"
            elif mode == "inline":
                mode = "text"
            elif mode == "display" and double:
                roles[i], mode = "close", "text"
            if double and i in roles:
                live[i + 1] = 1
                i += 2
                continue
        i += 1
    return _TexScan(text, starts, live, frozenset(controls), roles, comments)


# One scan per manuscript file (one list object per file in `refresh_jsonl`'s
# locator cache), kept with the list so that a reused id() cannot match.
_SCANS: dict[int, tuple[list[str], _TexScan]] = {}


def _scan_for(tex_lines: list[str]) -> _TexScan:
    hit = _SCANS.get(id(tex_lines))
    if hit is not None and hit[0] is tex_lines:
        return hit[1]
    scan = _scan_tex(tex_lines)
    _SCANS[id(tex_lines)] = (tex_lines, scan)
    return scan


# Two kinds of delimiter. No printed text begins with a space, so none is taken for one: the
# word "display" right before a formula is not its opening delimiter.
_DISPLAY, _ENVIRONMENT = " display", " environment"


class _Delimiter(NamedTuple):
    """What stands beside the text of a proposition: a command that the
    normalization drops, or something printed."""

    kind: str  # `_DISPLAY`, `_ENVIRONMENT`, or else what is written there
    opens: bool
    start: int  # offsets in the joined text
    end: int
    is_apart: bool = False  # whether an empty line stands between it and the text

    @property
    def is_soft(self) -> bool:
        """Whether it delimits nothing and prints nothing, as `\\item` or `\\qquad`."""
        return self.kind not in (_DISPLAY, _ENVIRONMENT) and _SILENT.fullmatch(self.kind) is not None


_DISPLAY_ENVS = ("equation", "align", "gather")
_TEXT_ENVS = ("itemize", "enumerate", "center", "tabular", "lemma", "theorem", "proof", "abstract", "document", "cases")
# What the normalization (`_lib/normalize.py`) drops, and braces. The commands of the
# last group leave their argument.
_SILENT = re.compile(
    r"\s+|[{}]|\.(?=\})|\$\$|(?P<soft>[$&]|\\\\|\\[,;:!]|\\(?:item|noindent|quad|qquad)\b)|(?P<bracket>\\[\[\]])"
    rf"|\\(?P<side>begin|end)[ \t]*\{{(?P<env>{'|'.join(_DISPLAY_ENVS + _TEXT_ENVS)})\*?\}}(?:\[[^\]]*\])?"
    r"|\\(?:text|textbf|textit|emph|paragraph|subsection|section\*?)(?=\{)"
)
_LABEL = re.compile(r"\\label\s*(?=\{)")
_PARAGRAPH = re.compile(r"\n[ \t]*\n")
_PRINTED = re.compile(r"\\(?:[A-Za-z]+|.)|[^\s\\{}$&%]+|.", re.DOTALL)


def _beside(scan: _TexScan, lo: int, hi: int, opens: bool | None = None) -> Iterator[_Delimiter]:
    """What stands in `scan.text[lo:hi]`, in order: white space, comments, labels and
    braces left out. In a manuscript the scan says whether a `$$` opens a display; for
    the text of a proposition, which may hold one side only, `opens` does."""
    at = lo
    while at < hi:
        if at in scan.comments:
            at = scan.comments[at]
            continue
        is_live = at in scan.control_starts if scan.text[at] == "\\" else scan.live[at] or scan.text[at].isspace()
        if is_live and (label := _LABEL.match(scan.text, at)):
            at = _skip_group(scan.text, label.end())
            continue
        m = _SILENT.match(scan.text, at) if is_live else None
        if m is None:
            m = _PRINTED.match(scan.text, at)
            yield _Delimiter(m[0], True, at, m.end())
            at = m.end()
            continue
        if m["env"]:
            kind = _DISPLAY if m["env"] in _DISPLAY_ENVS else _ENVIRONMENT
            yield _Delimiter(kind, m["side"] == "begin", at, m.end())
        elif m["bracket"]:
            yield _Delimiter(_DISPLAY, m[0] == "\\[", at, m.end())
        elif m[0] == "$$" and (opens is not None or at in scan.display_roles):
            yield _Delimiter(_DISPLAY, scan.display_roles.get(at) == "open" if opens is None else opens, at, m.end())
        elif m["soft"]:
            yield _Delimiter(m[0], True, at, m.end())
        at = m.end()


def _outwards(scan: _TexScan, lo: int, hi: int, before: bool, is_own: bool = False) -> list[_Delimiter]:
    """What stands in `scan.text[lo:hi]`, which lies right before the text of a
    proposition or right after it, from the text outwards."""
    found = list(_beside(scan, lo, hi, opens=before if is_own else None))
    breaks = [m.start() for m in _PARAGRAPH.finditer(scan.text, lo, hi)]
    if before:
        return [d._replace(is_apart=bool(breaks) and d.start < breaks[-1]) for d in reversed(found)]
    return [d._replace(is_apart=bool(breaks) and d.start > breaks[0]) for d in found]


def _match(own: list[_Delimiter], found: list[_Delimiter], before: bool) -> list[_Delimiter] | None:
    """Those of `found` in the manuscript that are the delimiters `own` of the
    proposition, both from the text outwards; None when one of them is not there.

    All displays are alike, and so are all environments, as they are to the
    normalization. A display between the text and an environment, opened before the
    text or closed after it, may be on one side only. No empty line can stand in a
    display, so none is crossed to reach one unless the proposition has it too.
    """
    inner_display = (_DISPLAY, before)

    def same(want: _Delimiter, d: _Delimiter) -> bool:
        in_math = d.kind in (_DISPLAY, "$")
        return want[:2] == d[:2] and (want.is_apart or not d.is_apart or not in_math)

    matched, i = [], 0
    for n, want in enumerate(own):
        delimits = want.kind in (_DISPLAY, _ENVIRONMENT)
        while delimits and i < len(found) and (
            found[i].is_soft or (want.kind == _ENVIRONMENT and found[i][:2] == inner_display)
        ):
            i += 1
        if i < len(found) and same(want, found[i]):
            matched.append(found[i])
            i += 1
        elif delimits and not (
            want[:2] == inner_display
            and i < len(found)
            and found[i].kind == _ENVIRONMENT
            and any(d.kind == _ENVIRONMENT for d in own[n + 1:])
        ):
            return None
    return matched


def cover_delimiters(span: tuple[int, int], text: str, tex_lines: list[str]) -> tuple[int, int] | None:
    """`span`, a place `find_prop_spans` found, grown over the delimiters that the
    proposition begins and ends with (issues 110, 156, 248).

    The locator compares normalized text, in which a lone `\\]`, `$$` or
    `\\begin{equation}` is nothing, so its span ends at the printed text. What stands
    between that and the next printed text is compared here, by the delimiters in it:
    whatever else the normalization ignores, and a label, makes no difference. A
    delimiter counts only where the scan finds a real one. None when a delimiter of the
    proposition is not there, or the lines would be more than MAX_SPAN.
    """
    own = _scan_tex(text.split("\n"))
    core, own_at = normalize_with_map(text)
    own_first, own_last = own_at[0], own_at[-1]
    own_before = _outwards(own, 0, own_first, before=True, is_own=True)
    own_after = _outwards(own, own_last + 1, len(own.text), before=False, is_own=True)
    if not own_before and not own_after:
        return span

    scan = _scan_for(tex_lines)
    start, end = span
    base = scan.line_starts[start - 1]
    norm, at = normalize_with_map("\n".join(tex_lines[start - 1:end]))
    lo = scan.line_starts[max(1, start - MAX_SPAN) - 1]
    high = min(len(tex_lines), end + MAX_SPAN)
    hi = scan.line_starts[high - 1] + len(tex_lines[high - 1])
    found = norm.find(core)
    while found >= 0:
        first, last = base + at[found], base + at[found + len(core) - 1]
        opening = _match(own_before, _outwards(scan, lo, first, before=True), before=True)
        closing = _match(own_after, _outwards(scan, last + 1, hi, before=False), before=False)
        if opening is not None and closing is not None:
            lines = [bisect.bisect_right(scan.line_starts, d.start) for d in opening + closing] + [start, end]
            if max(lines) - min(lines) < MAX_SPAN:
                return min(lines), max(lines)
        found = norm.find(core, found + 1)
    return None


def locate(
    text: str, spans: list[tuple[int, int]], tex_lines: list[str], claimed_start: int | None
) -> tuple[int, int]:
    """Of the places `spans`, the one that starts nearest `claimed_start`, the first if
    there is no claim. A place that holds the delimiters of the proposition too comes
    before one that does not, and starts at the first of them (issue 248), but not when
    it starts MAX_SPAN lines or more from the nearest: what stands there is more likely
    the proposition with its delimiters changed than one that moved so far."""

    def distance(span: tuple[int, int]) -> int:
        return span[0] if claimed_start is None else abs(span[0] - claimed_start)

    spans = sorted(spans, key=distance)
    best: tuple[int, int] | None = None
    for span in spans:
        # Delimiters move the start by less than MAX_SPAN lines.
        if best is not None and distance(span) - MAX_SPAN > distance(best):
            break
        whole = cover_delimiters(span, text, tex_lines)
        if whole is not None and (best is None or distance(whole) < distance(best)):
            best = whole
    if best is None or (claimed_start is not None and abs(best[0] - spans[0][0]) >= MAX_SPAN):
        return spans[0]
    return best


def read_tex_lines(path: Path) -> tuple[str, list[str]]:
    """(text, lines) of one manuscript file, as every `location` this tool writes counts them.

    `read_text()` reads with universal newlines, so a line ends at LF, CR or CRLF and at
    no other character. The Swift package counts lines the same way
    (Sources/PropositionsKit/ReadingOrder.swift, `LatexLine.splitLines`), and its ParityTests
    call this function: change the two together.
    """
    text = path.read_text()
    return text, text.split("\n")


def parse_claimed_loc(loc_str: str) -> tuple[str | None, int | None, int | None]:
    """v1.6-aware parse: returns (relpath_or_None, start, end).

    relpath None = the main file (bare `L<n>` or a literal `main.tex:` prefix).
    """
    parsed = parse_location_v16(loc_str or "")
    if parsed is None:
        return None, None, None
    return parsed


def refresh_jsonl(
    jsonl_path: Path, tex_path: Path, dry_run: bool
) -> tuple[int, int, int, int]:
    """Refresh location fields in jsonl_path.

    Returns (props_total, props_updated, props_match_failed, props_anchor_failed).
    """
    try:
        return _refresh_jsonl(jsonl_path, tex_path, dry_run)
    finally:
        _SCANS.clear()  # the scans hold every manuscript's lines


def _refresh_jsonl(
    jsonl_path: Path, tex_path: Path, dry_run: bool
) -> tuple[int, int, int, int]:
    validator = load_validator()
    normalize = validator.normalize_for_match

    # v1.6 multi-file: resolve the input tree; each prop anchors within the
    # file its location names (unprefixed → the main file). Per-file locator
    # state is built lazily so single-file repos pay nothing extra.
    try:
        tree = resolve_input_tree(tex_path)
    except InputTreeError as e:
        print(f"✗ input-tree resolution failed: {e}", file=sys.stderr)
        raise SystemExit(2)
    main_dir = tex_path.resolve().parent
    file_paths: dict[str | None, Path] = {None: tex_path}
    for part in tree[1:]:
        rel = os.path.relpath(part, main_dir).replace(os.sep, "/")
        file_paths[rel] = part

    _locator_cache: dict[str | None, tuple[list[str], str, list[str]]] = {}

    def locator_state(key: str | None) -> tuple[list[str], str, list[str]]:
        """(tex_lines, normalized_tex, window_norms) for one corpus file."""
        if key not in _locator_cache:
            text, lines = read_tex_lines(file_paths[key])
            _locator_cache[key] = (
                lines,
                normalize(text),
                precompute_window_norms(lines, normalize),
            )
        return _locator_cache[key]

    props = []
    with jsonl_path.open() as fp:
        for line in fp:
            line = line.strip()
            if line:
                props.append(json.loads(line))

    updated = 0
    match_failed = 0
    anchor_failed = 0
    new_lines = []

    for p in props:
        text = p.get("text", "")
        claimed_file, claimed_start, claimed_end = parse_claimed_loc(
            p.get("location", "")
        )
        if claimed_file is not None and claimed_file not in file_paths:
            match_failed += 1
            print(
                f"⚠ {p['id'][:8]} ({p.get('location','?')}): location file "
                f"not in input tree — leaving location unchanged",
                file=sys.stderr,
            )
            new_lines.append(p)
            continue
        tex_lines, normalized_tex, window_norms = locator_state(claimed_file)
        loc_prefix = claimed_file if claimed_file is not None else "main.tex"
        normalized_text = normalize(text)

        # Empty / whitespace-only prop.text: `"" in anything` is always True, so
        # it would slip past the R1 containment check and be silently relocated
        # to L1. Reject as match_failed instead (#123 F3).
        if not normalized_text.strip():
            match_failed += 1
            print(
                f"⚠ {p['id'][:8]} ({p.get('location','?')}): prop.text empty / whitespace-only — cannot locate",
                file=sys.stderr,
            )
            new_lines.append(p)
            continue

        # R1 normalize-aware existence check (whole-text)
        if normalized_text not in normalized_tex:
            match_failed += 1
            print(
                f"⚠ {p['id'][:8]} ({p.get('location','?')}): text (normalized) NOT in {loc_prefix} — leaving location unchanged",
                file=sys.stderr,
            )
            new_lines.append(p)
            continue

        # Map to actual line span via the windowed locator (#137)
        spans = find_prop_spans(normalized_text, window_norms, tex_lines, normalize)
        if not spans:
            # R1 (whole-text) passed but the prop is not anchorable within
            # MAX_SPAN lines. Surface loudly; never silently mis-write
            # `location`.
            anchor_failed += 1
            print(
                f"⚠ {p['id'][:8]} ({p.get('location','?')}): R1 passes but anchor failed — location unchanged",
                file=sys.stderr,
            )
            new_lines.append(p)
            continue

        actual_start, actual_end = locate(text, spans, tex_lines, claimed_start)
        new_loc = (
            f"{loc_prefix}:L{actual_start}-L{actual_end}"
            if actual_end > actual_start
            else f"{loc_prefix}:L{actual_start}"
        )

        old_loc = p.get("location", "")
        if new_loc != old_loc:
            updated += 1
            # The stored location as it was, read before it is replaced
            # (issue 110); `?` only when the key is missing.
            shown = p.get("location", "?")
            if not dry_run:
                p["location"] = new_loc
            print(
                f"✓ {p['id'][:8]}: {shown} → {new_loc}",
                file=sys.stderr,
            )
        new_lines.append(p)

    if not dry_run:
        # Write back preserving JSON structure (one object per line, no trailing newline weirdness)
        with jsonl_path.open("w") as fp:
            for p in new_lines:
                fp.write(json.dumps(p, ensure_ascii=False) + "\n")

    return len(props), updated, match_failed, anchor_failed


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jsonl", type=Path, required=True, help="propositions JSONL path")
    parser.add_argument("--tex", type=Path, default=DEFAULT_TEX, help="manuscript .tex path")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="show what would change without writing",
    )
    args = parser.parse_args()

    if not args.jsonl.exists():
        print(f"error: jsonl not found: {args.jsonl}", file=sys.stderr)
        return 2
    if not args.tex.exists():
        print(f"error: tex not found: {args.tex}", file=sys.stderr)
        return 2

    total, updated, match_failed, anchor_failed = refresh_jsonl(
        args.jsonl, args.tex, args.dry_run
    )

    print(f"\n=== {args.jsonl.name} ===", file=sys.stderr)
    print(f"total props: {total}", file=sys.stderr)
    print(f"updated: {updated}", file=sys.stderr)
    print(f"R1 match failed: {match_failed}", file=sys.stderr)
    print(f"anchor failed: {anchor_failed}", file=sys.stderr)
    if args.dry_run:
        print(f"(dry-run — no changes written)", file=sys.stderr)

    return 1 if (match_failed > 0 or anchor_failed > 0) else 0


if __name__ == "__main__":
    sys.exit(main())
