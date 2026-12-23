## MODIFIED Requirements

### Requirement: The code pass has a directory to read for every manuscript

Before it runs the audit, the skill `propositions:prop-audit` SHALL decide which directory the code pass (R3) reads. It decides from the files of the repository, and asks the author when they do not settle it. The cases are a closed list of four:

| The manuscript's analysis code | The code pass reads |
|---|---|
| is all in `analysis/` | that directory, with no option |
| is all in another directory | that directory, given with `--code-root` |
| is in more than one directory | the closest directory that holds all of it, given with `--code-root` |
| does not exist, in any language | an empty directory named `no-analysis-code`, which the skill makes for the run and removes after it |

In the last case the skill SHALL say in its report that the code pass ran on an empty directory because the manuscript has no analysis code.

The code pass reads only `.py` files. When some or all of the analysis code is in other files, such as scripts in another language or notebooks, the manuscript is not one without analysis code: the skill SHALL name those files as not checked, not as clean, and before it handles a definite finding it SHALL look for the finding's name in them. A name that they define is no finding: the skill SHALL report it with the files that were not checked and SHALL file no issue for it.

The code pass takes a name from a Markdown document under the manuscript's `docs` folder when the name stands alone between single backticks outside a fenced block, is an identifier of three characters or more, and has an underscore or a capital letter after its first character. It does not read the documents under a folder named `rounds`, `legacy`, `audit`, `archive` or `archived`. On an empty directory it SHALL report each such name, as FYI when the manuscript's TeX or bibliography has the name as a label or a key and as definite otherwise, and SHALL exit with 1 when it reports a name and with 0 when it reports none. Exit code 0 therefore says that the documents hold no name of this form, not that they refer to no code; the skill and `docs/OBLIGATIONS.md` SHALL not say more than that.

#### Scenario: A manuscript without analysis code is audited

- **WHEN** the repository holds no analysis code and the author asks for the audit
- **THEN** the skill runs all the passes, the code pass on an empty directory, and says so in its report

##### Example: the code pass on an empty directory

- **GIVEN** an empty directory and a manuscript whose TeX has the label `main_thm`
- **WHEN** the code pass runs with that directory as its code root
- **THEN** its result depends on the documents under `docs`:

| Documents under `docs` | Exit code | Findings |
|---|---|---|
| none | 0 | none |
| `note.md` writes `main_thm` in backticks | 1 | `main_thm`, FYI |
| `note.md` writes `fit_model` in backticks | 1 | `fit_model`, definite |
| `note.md` writes `simulate` in backticks | 0 | none |
| `note.md` writes `fit_model()` in backticks | 0 | none |
| `legacy/note.md` writes `fit_model` in backticks | 0 | none |

#### Scenario: The analysis code is not all in Python

- **WHEN** an R script defines `fit_model`, a document names it, and the code pass reports it as definite
- **THEN** the skill finds the name in the script, files no issue for it, and reports the script as not checked
