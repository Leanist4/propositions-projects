## ADDED Requirements

### Requirement: The code pass has a directory to read for every manuscript

Before it runs the audit, the skill `propositions:prop-audit` SHALL decide which directory the code pass (R3) reads. It decides from the files of the repository, and asks the author when they do not settle it. The cases are a closed list of four:

| The manuscript's analysis code | The code pass reads |
|---|---|
| is in `analysis/` | that directory, with no option |
| is in another directory | that directory, given with `--code-root` |
| does not exist, in any language | an empty directory that the skill makes for the run and removes after it |
| is not in Python, or only a part of it is | the directory it is in |

In the third case the skill SHALL say in its report that the code pass ran on an empty directory because the manuscript has no analysis code. In the fourth case it SHALL say that the code pass reads only `.py` files, and report the rest of the code as not checked, not as clean.

On an empty directory the code pass SHALL report every name that a document under the manuscript's `docs` folder writes as a code symbol, unless the manuscript's TeX or bibliography has it as a label or a key, and SHALL exit with 0 when there is none.

#### Scenario: A manuscript without analysis code is audited

- **WHEN** the repository holds no analysis code and the author asks for the audit
- **THEN** the skill runs all the passes, the code pass on an empty directory, and says so in its report

##### Example: the code pass on an empty directory

- **GIVEN** an empty directory and a manuscript whose TeX has the label `alpha`
- **WHEN** the code pass runs with that directory as its code root
- **THEN** its result depends on the documents under `docs`:

| Documents under `docs` | Exit code | Findings |
|---|---|---|
| none | 0 | none |
| one that writes `alpha` in backticks | 0 | none |
| one that writes `fit_model` in backticks | 1 | one definite, `fit_model` |
