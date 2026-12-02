"""The division of the propositions skills by request (Spectra change idd-165-prop-skills-by-action).

Spec: openspec/changes/idd-165-prop-skills-by-action/specs/skill-division/spec.md, the requirements
"The plugin ships one skill for each request", "Retired skill names are not used", "A lookup table
lists the skills by what they work on" and "Descriptions carry the words of the request".

The skills are moved in batches, and the old directories go last (design: "move in batches,
delete the old directories last"). The assertions about the repository's own tree therefore hold
only when the last batch is done. Until then they are marked xfail(strict=True): the suite
passes, and a batch that makes one of them hold early makes the suite fail, so that batch
removes the mark. The tests of the checking functions run on temporary directories and strings,
and hold now.

Which batch is expected to make each tree test hold, as tasks.md orders them:

- the eighteen directories, and the descriptions: task 6.1, which removes the last old directory;
- the lookup table and the change log: task 7.1, which writes them;
- no retired name in a tracked file: not before the change is archived, and not after it either
  while the spec stays as it is. Requirements under openspec/specs/ that name retired skills
  outside their @trace blocks change only through this change's delta specs, which apply when the
  change is archived; and the requirement "Retired skill names are not used" names the seven
  names itself, so once archived it holds them in openspec/specs/skill-division/spec.md, outside
  the excepted places. The test states the requirement as written.

The retired names are not written out here: this file is tracked, and the search for retired
names reads it too. `skill_division_case` builds them from their parts.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).parent))
from skill_division_case import (  # noqa: E402
    ANALYZE,
    CHANGELOG_ROWS,
    CLARITY_AUDIT,
    CONSTRUCT,
    CONSTRUCT_BATCH,
    LABELS,
    LEDGER,
    MANUSCRIPT_AUDIT,
    OPEN_CHANGE,
    OUTLINE,
    SKILLS,
    changelog_problems,
    description_problems,
    frontmatter,
    is_excepted,
    lookup_table_problems,
    retired_name_hits,
    retired_names_in,
    skill_directories,
    skill_division_problems,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
SKILLS_DIR = REPO_ROOT / "plugins" / "propositions" / "skills"
SKILLS_DOC = REPO_ROOT / "plugins" / "propositions" / "docs" / "SKILLS.md"
CHANGELOG = REPO_ROOT / "CHANGELOG.md"

NOT_DONE = pytest.mark.xfail(strict=True, reason="idd-165: true only when the division is complete")


def _write_skill(skills_dir: Path, name: str, description: str = "", declared: str | None = None) -> None:
    """A SKILL.md under `skills_dir/name` whose frontmatter declares `declared` (default: `name`)."""
    directory = skills_dir / name
    directory.mkdir(parents=True, exist_ok=True)
    description = description or f"Answers the request of {name}: explain, next, reorganize, onboard, revision."
    (directory / "SKILL.md").write_text(
        f"---\nname: {declared or name}\ndescription: >-\n  {description}\nallowed-tools:\n  - Read\n---\n\n# {name}\n",
        encoding="utf-8",
    )


def _eighteen(tmp_path: Path) -> Path:
    skills_dir = tmp_path / "skills"
    for name in SKILLS:
        _write_skill(skills_dir, name)
    return skills_dir


def _tracked_files() -> list[str]:
    """`git ls-files` of the repository; skips loudly when git cannot answer."""
    try:
        proc = subprocess.run(["git", "ls-files", "-z"], cwd=REPO_ROOT, capture_output=True, check=False)
    except FileNotFoundError:
        pytest.skip("git executable not found: which files are tracked is unknown here")
    if proc.returncode != 0:
        pytest.skip("not inside a git work tree: `git ls-files` cannot say which files are tracked")
    return [path for path in proc.stdout.decode("utf-8", errors="replace").split("\0") if path]


# ---------- The plugin ships one skill for each request ----------


def test_eighteen_skills_that_declare_their_names_pass(tmp_path: Path) -> None:
    assert skill_division_problems(_eighteen(tmp_path)) == []


def test_a_name_outside_the_table_is_named(tmp_path: Path) -> None:
    """Example "a name outside the table": a directory prop-check fails the check and is named."""
    skills_dir = _eighteen(tmp_path)
    _write_skill(skills_dir, "prop-check")
    problems = skill_division_problems(skills_dir)
    assert len(problems) == 1 and "prop-check" in problems[0], problems


def test_a_missing_skill_and_a_wrong_name_are_named(tmp_path: Path) -> None:
    skills_dir = _eighteen(tmp_path)
    (skills_dir / "prop-fix" / "SKILL.md").unlink()
    _write_skill(skills_dir, "prop-next", declared="prop-nxt")
    problems = skill_division_problems(skills_dir)
    assert len(problems) == 2, problems
    assert any("prop-fix" in problem for problem in problems), problems
    assert any("prop-next" in problem and "prop-nxt" in problem for problem in problems), problems


def test_a_name_is_read_from_the_frontmatter_only(tmp_path: Path) -> None:
    """A SKILL.md without frontmatter declares no name; the directory's name is not taken for it."""
    skills_dir = _eighteen(tmp_path)
    (skills_dir / "prop-all" / "SKILL.md").write_text("# prop-all\n\nname: prop-all\n", encoding="utf-8")
    problems = skill_division_problems(skills_dir)
    assert len(problems) == 1 and "prop-all" in problems[0] and "None" in problems[0], problems


@NOT_DONE
def test_the_skills_directory_holds_the_eighteen_names() -> None:
    problems = skill_division_problems(SKILLS_DIR)
    assert not problems, "\n".join(problems)


# ---------- Retired skill names are not used ----------


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        (f"propositions:{OUTLINE}", [OUTLINE]),
        ("prop-outline-draft", []),
        (CONSTRUCT_BATCH, [CONSTRUCT_BATCH]),
        ("prop-audit", []),
    ],
    ids=["skill-of-the-plugin", "new-name-that-begins-like-a-retired-one", "retired-batch-name", "new-audit-name"],
)
def test_names_that_only_begin_like_a_retired_name(text: str, expected: list[str]) -> None:
    """Example "names that only begin like a retired name", one row per case."""
    assert retired_names_in(text) == expected


def test_every_retired_name_and_label_is_found() -> None:
    names = [LEDGER, CONSTRUCT, CONSTRUCT_BATCH, OUTLINE, ANALYZE, CLARITY_AUDIT, MANUSCRIPT_AUDIT]
    text = " ".join(f"`/propositions:{name}`," for name in names) + " " + ", ".join(f"{label}." for label in LABELS)
    assert retired_names_in(text) == names + list(LABELS)
    assert retired_names_in(f"{LEDGER}s {ANALYZE}d Operations A {LABELS[0]}B") == []
    # Right after an escape in a string literal, as a Swift or Python test writes it.
    assert retired_names_in("\\n" + LEDGER + "\\t" + LABELS[1]) == [LEDGER, LABELS[1]]


def test_the_search_leaves_out_the_excepted_places(tmp_path: Path) -> None:
    files = {
        "CHANGELOG.md": f"| {OUTLINE} | derive | prop-outline-draft |\n",
        "openspec/changes/archive/2026-01-01-old/proposal.md": f"{LEDGER} {LABELS[0]}\n",
        f"{OPEN_CHANGE}/tasks.md": f"delete {ANALYZE}\n",
        "openspec/specs/kept/spec.md": f"Text.\n\n<!-- @trace\nsource: {OUTLINE}\n-->\n",
        "openspec/specs/stale/spec.md": f"Use {CONSTRUCT}.\n\n<!-- @trace\nsource: x\n-->\n",
        "README.md": f"See {LABELS[3]} and prop-outline-draft.\n",
        f"plugins/p/skills/{LEDGER}/SKILL.md": "---\nname: x\n---\n",
        "docs/trace.md": f"<!-- @trace\n{CLARITY_AUDIT}\n-->\n",
    }
    for rel, text in files.items():
        (tmp_path / rel).parent.mkdir(parents=True, exist_ok=True)
        (tmp_path / rel).write_text(text, encoding="utf-8")
    assert retired_name_hits(tmp_path, list(files)) == {
        "openspec/specs/stale/spec.md": [CONSTRUCT],
        "README.md": [LABELS[3]],
        f"plugins/p/skills/{LEDGER}/SKILL.md": [LEDGER],
        "docs/trace.md": [CLARITY_AUDIT],
    }


def test_the_open_change_is_left_out_only_while_it_exists(tmp_path: Path) -> None:
    rel = f"{OPEN_CHANGE}/tasks.md"
    assert not is_excepted(rel, tmp_path)
    (tmp_path / OPEN_CHANGE).mkdir(parents=True)
    assert is_excepted(rel, tmp_path)


def test_a_tracked_file_that_is_not_on_disk_is_searched_by_its_path(tmp_path: Path) -> None:
    assert retired_name_hits(tmp_path, [f"gone/{MANUSCRIPT_AUDIT}.md", "gone/other.md"]) == {
        f"gone/{MANUSCRIPT_AUDIT}.md": [MANUSCRIPT_AUDIT]
    }


SKILL_SETUP = REPO_ROOT / "plugins" / "propositions" / "docs" / "skill-setup"
FINAL_FORM = [
    Path(__file__),
    Path(__file__).parent / "skill_division_case.py",
    # Names that begin with a dot (`.DS_Store`) are not setup text, as in the payload test.
    *sorted(path for path in SKILL_SETUP.glob("*") if path.is_file() and not path.name.startswith(".")),
]


@pytest.mark.parametrize("path", FINAL_FORM, ids=lambda p: p.name)
def test_files_in_their_final_form_hold_no_retired_name(path: Path) -> None:
    """Files this change writes in their final form are clean now, not only at the end."""
    rel = path.resolve().relative_to(REPO_ROOT).as_posix()
    assert retired_names_in(rel + "\n" + path.read_text(encoding="utf-8")) == []


@NOT_DONE
def test_no_tracked_file_uses_a_retired_name() -> None:
    hits = retired_name_hits(REPO_ROOT, _tracked_files())
    assert not hits, "retired names in tracked files:\n" + "\n".join(
        f"  {rel}: {', '.join(names)}" for rel, names in sorted(hits.items())
    )


def _changelog(rows: list[tuple[str, str, str]]) -> str:
    return "| Old skill | Mode or operation | New skill |\n|---|---|---|\n" + "".join(
        f"| `{old}` | {mode} | `propositions:{new}` |\n" for old, mode, new in rows
    )


CHANGELOG_EXAMPLE = [
    (LEDGER, LABELS[0], "prop-validate"),
    (LEDGER, LABELS[1], "prop-sync"),
    (LEDGER, LABELS[2], "prop-extract"),
    (LEDGER, LABELS[3], "prop-onboard"),
    (CONSTRUCT, "annotate", "prop-annotate"),
    (CONSTRUCT, "explain", "prop-structure"),
    (CONSTRUCT, "next", "prop-next"),
    (CONSTRUCT, "write", "prop-write"),
    (CONSTRUCT, "reorganize", "prop-reorganize"),
    (CONSTRUCT_BATCH, "batches", "prop-annotate"),
    (CONSTRUCT_BATCH, "moves only", "prop-annotate"),
    (OUTLINE, "derive", "prop-outline-draft"),
    (OUTLINE, "draft", "prop-outline-draft"),
    (OUTLINE, "revise", "prop-outline-revise"),
    (OUTLINE, "check", "prop-proofread"),
    (OUTLINE, "approve", "prop-approve"),
    (OUTLINE, "status", "prop-status"),
    (ANALYZE, "state", "prop-status"),
    (ANALYZE, "run", "prop-all"),
    (CLARITY_AUDIT, "reactive", "prop-clarify"),
    (CLARITY_AUDIT, "tidy", "prop-clarify"),
    (CLARITY_AUDIT, "sweep", "prop-proofread"),
    (MANUSCRIPT_AUDIT, "audit", "prop-audit"),
    ("prop-extract", "revision mode", "prop-sync"),
    ("prop-proofread", "Step 5", "prop-fix"),
]


def test_a_change_log_with_a_row_for_each_mode_passes() -> None:
    assert sum(CHANGELOG_ROWS.values()) == len(CHANGELOG_EXAMPLE)
    assert changelog_problems(_changelog(CHANGELOG_EXAMPLE)) == []


def test_a_change_log_without_a_row_or_a_replacement_is_named() -> None:
    rows = [row for row in CHANGELOG_EXAMPLE if row != (OUTLINE, "status", "prop-status")]
    problems = changelog_problems(_changelog(rows) + f"| `{ANALYZE}` | report | (gone) |\n")
    assert any(problem.startswith(f"{OUTLINE}: 5 rows") for problem in problems), problems
    assert any(problem.startswith(f"{ANALYZE}: a row names no skill") for problem in problems), problems
    assert len(problems) == 2, problems


@NOT_DONE
def test_the_change_log_maps_every_retired_name() -> None:
    assert CHANGELOG.is_file(), "CHANGELOG.md does not exist"
    problems = changelog_problems(CHANGELOG.read_text(encoding="utf-8"))
    assert not problems, "\n".join(problems)


# ---------- A lookup table lists the skills by what they work on ----------


def _lookup_table(names: list[str]) -> str:
    cells = ", ".join(f"`propositions:{name}`" for name in names)
    return (
        "# Skills\n\nStart from `propositions:prop-status`.\n\n"
        f"| Works on | Skills |\n|---|---|\n| the whole article | {cells} |\n"
    )


def test_a_table_that_names_every_skill_passes(tmp_path: Path) -> None:
    doc = tmp_path / "SKILLS.md"
    doc.write_text(_lookup_table(list(SKILLS)), encoding="utf-8")
    assert lookup_table_problems(doc.read_text(encoding="utf-8"), skill_directories(_eighteen(tmp_path))) == []


def test_a_skill_missing_from_the_table_is_named(tmp_path: Path) -> None:
    """Example "a skill missing from the table": every skill but prop-fix fails and names prop-fix."""
    doc = tmp_path / "SKILLS.md"
    doc.write_text(_lookup_table([name for name in SKILLS if name != "prop-fix"]), encoding="utf-8")
    problems = lookup_table_problems(doc.read_text(encoding="utf-8"), skill_directories(_eighteen(tmp_path)))
    assert len(problems) == 1 and "prop-fix" in problems[0], problems


def test_a_name_in_the_table_without_a_directory_is_named(tmp_path: Path) -> None:
    problems = lookup_table_problems(_lookup_table([*SKILLS, "prop-check"]), skill_directories(_eighteen(tmp_path)))
    assert len(problems) == 1 and "prop-check" in problems[0], problems


@NOT_DONE
def test_the_lookup_table_names_exactly_the_skill_directories() -> None:
    assert SKILLS_DOC.is_file(), "plugins/propositions/docs/SKILLS.md does not exist"
    problems = lookup_table_problems(SKILLS_DOC.read_text(encoding="utf-8"), skill_directories(SKILLS_DIR))
    assert not problems, "\n".join(problems)


# ---------- Descriptions carry the words of the request ----------


def test_descriptions_with_their_words_pass(tmp_path: Path) -> None:
    assert description_problems(_eighteen(tmp_path)) == []


def test_a_description_is_read_from_a_folded_block() -> None:
    text = "---\nname: prop-x\ndescription: >-\n  Says how the sentences\n  relate (explain).\nallowed-tools:\n  - Read\n---\n"
    assert frontmatter(text)["description"] == "Says how the sentences relate (explain)."


def test_a_description_without_its_mode_word_is_named(tmp_path: Path) -> None:
    skills_dir = _eighteen(tmp_path)
    _write_skill(skills_dir, "prop-structure", description="Says how the sentences of a paragraph relate.")
    problems = description_problems(skills_dir)
    assert len(problems) == 1 and "prop-structure" in problems[0] and "'explain'" in problems[0], problems


def test_a_description_that_names_a_retired_skill_is_named(tmp_path: Path) -> None:
    skills_dir = _eighteen(tmp_path)
    _write_skill(skills_dir, "prop-structure", description=f"Explain how sentences relate; formerly {CONSTRUCT}.")
    problems = description_problems(skills_dir)
    assert len(problems) == 1 and "prop-structure" in problems[0] and CONSTRUCT in problems[0], problems


@NOT_DONE
def test_descriptions_carry_the_words_of_the_request() -> None:
    problems = description_problems(SKILLS_DIR)
    assert not problems, "\n".join(problems)
