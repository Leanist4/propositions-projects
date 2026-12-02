"""Helpers for the tests of the division of the propositions skills (#165).

Spec: openspec/changes/idd-165-prop-skills-by-action/specs/skill-division/spec.md.

The functions take a directory or a text, so that a test can run them on a temporary copy as
well as on the repository's own tree:

- `skill_directories`: the directories under a skills directory that hold a SKILL.md.
- `frontmatter`: the top-level keys of a SKILL.md's frontmatter.
- `retired_names_in`: the retired skill names and operation labels in a text, matched as the
  search of task 7.2 matches them.
- `retired_name_hits`: the same over a list of files, with the excepted places left out.
- `table_rows` and `skill_names_in_tables`: the cells of markdown tables, and the skill names
  in them.
- `*_problems`: one list of problems per requirement; an empty list means it holds.

The retired names are never written out in this file or in the tests: those files are tracked,
and the search for retired names reads them too. The names are built from their parts.
"""
from __future__ import annotations

import re
from pathlib import Path
from typing import Iterable

# The eighteen skills, in the order of the table of the requirement "The plugin ships one skill
# for each request".
SKILLS = (
    "prop-onboard",
    "prop-extract",
    "prop-sync",
    "prop-validate",
    "prop-audit",
    "prop-proofread",
    "prop-fix",
    "prop-clarify",
    "prop-annotate",
    "prop-structure",
    "prop-next",
    "prop-write",
    "prop-reorganize",
    "prop-outline-draft",
    "prop-outline-revise",
    "prop-approve",
    "prop-status",
    "prop-all",
)

_PREFIX = "prop-"
LEDGER, CONSTRUCT, CONSTRUCT_BATCH, OUTLINE, ANALYZE, CLARITY_AUDIT, MANUSCRIPT_AUDIT = (
    _PREFIX + part
    for part in ("ledger", "construct", "construct-batch", "outline", "analyze", "clarity-audit", "manuscript-audit")
)
# The seven retired skill names and the four operation labels of the retired ledger skill.
RETIRED = (LEDGER, CONSTRUCT, CONSTRUCT_BATCH, OUTLINE, ANALYZE, CLARITY_AUDIT, MANUSCRIPT_AUDIT)
LABELS = tuple("Operation " + letter for letter in "ABCD")

# The change that divides the skills names the retired skills in order to retire them. Its
# directory is left out of the search only while it exists: once the change is archived it lies
# under openspec/changes/archive/, which is left out anyway, and nothing else is left out.
OPEN_CHANGE = "openspec/changes/idd-165-prop-skills-by-action"

# A name is matched as the search of task 7.2 matches it (`git grep -P`): it ends at a word
# boundary that is not a hyphen, because a retired name followed by a hyphen is the beginning of
# another name (the outline-draft skill is not the outline skill); nothing is asked of the
# character before it, so a name right after an escape such as `\n` in a string literal is found.
# The longer names come first, so that the construct batch skill is reported as itself, not as
# the construct skill.
_RETIRED_RE = re.compile(
    r"(?:"
    + "|".join(re.escape(name) for name in sorted(RETIRED, key=len, reverse=True))
    + r")\b(?!-)"
    + r"|(?:"
    + "|".join(re.escape(label) for label in LABELS)
    + r")\b"
)
_TRACE_BLOCK = re.compile(r"<!--\s*@trace\b.*?-->", re.DOTALL)
_SKILL_TOKEN = re.compile(r"\bprop-[a-z0-9]+(?:-[a-z0-9]+)*")
_SEPARATOR_CELL = re.compile(r":?-+:?")
_BLOCK_INDICATORS = (">", ">-", ">+", "|", "|-", "|+")


def skill_directories(skills_dir: Path) -> list[str]:
    """The names of the directories under `skills_dir` that hold a SKILL.md, sorted."""
    return sorted(path.parent.name for path in skills_dir.glob("*/SKILL.md"))


def frontmatter(text: str) -> dict[str, str]:
    """The top-level keys of a SKILL.md's frontmatter, each value as one string.

    Enough YAML for these files: `key: value` lines, quoted values, and block scalars (`>-`,
    `|` and the like) or lists whose lines are indented under their key; the lines of a block
    are joined with spaces. A file without frontmatter has no keys, so a missing `name` is
    reported, not taken from the directory.
    """
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}
    end = next((i for i in range(1, len(lines)) if lines[i].strip() == "---"), None)
    if end is None:
        return {}
    keys: dict[str, str] = {}
    key = None
    for line in lines[1:end]:
        if not line.strip():
            continue
        if line[0] not in " \t" and ":" in line:
            key, value = (part.strip() for part in line.split(":", 1))
            if value in _BLOCK_INDICATORS:
                value = ""
            elif len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                value = value[1:-1]
            keys[key] = value
        elif key is not None:
            keys[key] = f"{keys[key]} {line.strip()}".strip()
    return keys


def retired_names_in(text: str) -> list[str]:
    """Every retired skill name and operation label in `text`, in order (see `_RETIRED_RE`)."""
    return [match.group(0) for match in _RETIRED_RE.finditer(text)]


def is_excepted(rel: str, root: Path) -> bool:
    """Whether the tracked file `rel` lies in a place where retired names may appear.

    The places are `CHANGELOG.md`, the directory `openspec/changes/archive/`, and, while it
    exists, the directory of the change that retires the names. The `@trace` blocks of the
    files under `openspec/specs/` are the third excepted place; `searchable_text` removes them.
    """
    if rel == "CHANGELOG.md" or rel.startswith("openspec/changes/archive/"):
        return True
    return rel.startswith(OPEN_CHANGE + "/") and (root / OPEN_CHANGE).is_dir()


def searchable_text(rel: str, text: str) -> str:
    """The text of the tracked file `rel` in which retired names may not appear."""
    if rel.startswith("openspec/specs/"):
        return _TRACE_BLOCK.sub("", text)
    return text


def retired_name_hits(root: Path, paths: Iterable[str]) -> dict[str, list[str]]:
    """For each file of `paths` (relative to `root`), the retired names its path or text holds.

    Files in an excepted place are left out. A path that is a symbolic link or not a regular
    file (a tracked file deleted from the work tree) is searched by its path only. Text is read
    as UTF-8, and a byte that is not UTF-8 does not stop the search.
    """
    hits: dict[str, list[str]] = {}
    for rel in paths:
        if is_excepted(rel, root):
            continue
        found = retired_names_in(rel)
        path = root / rel
        if path.is_file() and not path.is_symlink():
            text = path.read_bytes().decode("utf-8", errors="replace")
            found += retired_names_in(searchable_text(rel, text))
        if found:
            hits[rel] = sorted(set(found))
    return hits


def table_rows(text: str) -> list[list[str]]:
    """The cells of every row of every markdown table in `text`, separator rows left out."""
    rows = []
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped.startswith("|"):
            continue
        cells = [cell.strip() for cell in stripped.strip("|").split("|")]
        filled = [cell for cell in cells if cell]
        if filled and all(_SEPARATOR_CELL.fullmatch(cell) for cell in filled):
            continue
        rows.append(cells)
    return rows


def skill_names_in(text: str) -> list[str]:
    """Every skill name (`prop-` and its hyphenated words) in `text`, in order."""
    return _SKILL_TOKEN.findall(text)


def skill_names_in_tables(text: str) -> set[str]:
    """The skill names in the cells of the markdown tables of `text`."""
    return {name for row in table_rows(text) for cell in row for name in skill_names_in(cell)}


def skill_division_problems(skills_dir: Path) -> list[str]:
    """Requirement "The plugin ships one skill for each request", for one skills directory."""
    present = skill_directories(skills_dir)
    problems = [f"{name}: a skill directory that is not one of the eighteen" for name in present if name not in SKILLS]
    problems += [f"{name}: one of the eighteen skills, with no directory that holds a SKILL.md" for name in SKILLS if name not in present]
    for name in present:
        declared = frontmatter((skills_dir / name / "SKILL.md").read_text(encoding="utf-8")).get("name")
        if declared != name:
            problems.append(f"{name}: its SKILL.md declares the name {declared!r}")
    return problems


def lookup_table_problems(doc_text: str, skill_names: Iterable[str]) -> list[str]:
    """Requirement "A lookup table lists the skills by what they work on".

    `skill_names` are the names of the skill directories; the table has to name exactly these.
    """
    in_table = skill_names_in_tables(doc_text)
    expected = set(skill_names)
    problems = [f"{name}: a skill directory that the table does not name" for name in sorted(expected - in_table)]
    problems += [f"{name}: named in the table, but no skill directory has that name" for name in sorted(in_table - expected)]
    return problems


# Mode or operation words of the retired names, each in the description of the skill that now
# answers that request (requirement "Descriptions carry the words of the request").
MODE_WORDS = {
    "prop-structure": "explain",
    "prop-next": "next",
    "prop-reorganize": "reorganize",
    "prop-onboard": "onboard",
    "prop-sync": "revision",
}


def description_problems(skills_dir: Path) -> list[str]:
    """Requirement "Descriptions carry the words of the request", for one skills directory."""
    descriptions = {
        name: frontmatter((skills_dir / name / "SKILL.md").read_text(encoding="utf-8")).get("description", "")
        for name in skill_directories(skills_dir)
    }
    problems = [f"{name}: one of the eighteen skills, with no SKILL.md to hold a description" for name in SKILLS if name not in descriptions]
    for name, description in descriptions.items():
        if not description:
            problems.append(f"{name}: its SKILL.md has no description")
        for retired in sorted(set(retired_names_in(description))):
            problems.append(f"{name}: the description names {retired}, a retired name")
    for name, word in MODE_WORDS.items():
        description = descriptions.get(name)
        if description and not re.search(rf"\b{re.escape(word)}\b", description, re.IGNORECASE):
            problems.append(f"{name}: the description does not contain the word {word!r}")
    return problems


# The rows that CHANGELOG.md owes (requirement "Retired skill names are not used"): for each
# old skill, how many of its modes or operations go to another skill.
CHANGELOG_ROWS = {
    LEDGER: 4,  # the four operations
    CONSTRUCT: 5,  # the five modes
    CONSTRUCT_BATCH: 2,  # the two paths
    OUTLINE: 6,  # the six actions
    ANALYZE: 2,  # the state determination and the run
    CLARITY_AUDIT: 3,  # the three uses
    MANUSCRIPT_AUDIT: 1,
    "prop-extract": 1,  # the revision mode
    "prop-proofread": 1,  # Step 5
}


def changelog_problems(text: str) -> list[str]:
    """The scenario "The change log maps every retired name", for the text of a change log.

    A row of a table counts for an old skill when its first cell names that skill and another
    cell names one of the eighteen skills other than it. A row whose first cell names an old
    skill and whose other cells name no skill of the eighteen is a problem: it maps the name to
    nothing. A row that sends a skill to itself (a name that stays) does not count.
    """
    counts = dict.fromkeys(CHANGELOG_ROWS, 0)
    problems = []
    for row in table_rows(text):
        olds = [name for name in skill_names_in(row[0]) if name in CHANGELOG_ROWS]
        if not olds:
            continue
        if len(set(olds)) > 1:
            problems.append(f"a row names more than one old skill in its first cell: {' | '.join(row)}")
            continue
        old = olds[0]
        new = {name for cell in row[1:] for name in skill_names_in(cell) if name in SKILLS}
        if not new:
            problems.append(f"{old}: a row names no skill that replaces it: {' | '.join(row)}")
        elif new - {old}:
            counts[old] += 1
    for old, expected in CHANGELOG_ROWS.items():
        if counts[old] != expected:
            problems.append(f"{old}: {counts[old]} rows map it to a new skill, {expected} expected (one for each mode or operation)")
    return problems
