## 1. The port

- [x] 1.1 The rules S1 to S9, the text and the JSON output, and the exit codes
- [x] 1.2 One Swift source for the relations, the commitment kinds and the section roles, compared with the Python
- [x] 1.3 A strict reader for `vocabulary.yaml`, compared with PyYAML
- [x] 1.4 Both languages print the same for `tests/fixtures/`, for a case of every fault and for generated articles

## 2. The report

- [x] 2.1 `--report`: every path by which a rule passes over a unit is a reason in the report
- [x] 2.2 For the generated articles, every unit of the input is in exactly one list for every rule, and every printed problem is a finding

## 3. Documentation

- [x] 3.1 `STRUCTURE.md`, `OBLIGATIONS.md`, the language rule, `CLAUDE.md` and the changelog

## 4. After this change

- [ ] 4.1 Compare the two languages on the ledgers and sidecars of the two reference manuscripts, which were not at hand
- [ ] 4.2 After the release of the next binary and the move of `hooks/cli.lock`, the skills call the command, with `--vocabulary`
