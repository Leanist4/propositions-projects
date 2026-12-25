## MODIFIED Requirements

### Requirement: A Swift package holds the command-line tools

The repository SHALL have one Swift package at its root that declares a library `PropositionsKit`, an executable `propositions`, an executable `tschema-check`, an executable `cite-check` and a test target that uses Swift Testing, kept in `tests/PropositionsKitTests/` (the manifest spells out that path, because the repository already has a lower-case `tests/` directory). New mechanical checks are written in this package. The package is not inside a plugin directory and does not ship with a plugin. What each executable prints and the exit code it uses, the reading of its arguments included, SHALL be decided in `PropositionsKit`, so that it can be tested without starting a process; the executables only print the result and exit.

The `tschema-check` executable SHALL make the checks of the specification `tschema-check` on the files given by `--records` and `--document`, both required. With `--version` alone it prints the version, and with `--help` or `-h` alone its help, on standard output, and exits with 0. With an argument it does not know, with `--version`, `--help` or `-h` beside another argument, or with one of the two files missing, it prints nothing on standard output, says what is wrong on standard error and exits with 2.

The `cite-check` executable SHALL have the subcommands `list`, `pages` and `check` of the specification `cite-check`.

#### Scenario: The package builds

- **WHEN** `swift build` runs at the repository root
- **THEN** it produces the executables `propositions`, `tschema-check` and `cite-check`

##### Example: the arguments of tschema-check

| Arguments | Standard output | Exit code |
|---|---|---|
| `--version` | the version of the package | 0 |
| `--help` | the help, which names `--records` | 0 |
| `-h` | the help, which names `--records` | 0 |
| none | nothing | 2 |
| `notes.md` | nothing | 2 |
| `--version --bogus` | nothing | 2 |
| `-h --version` | nothing | 2 |
| `--records a --document b --version` | nothing | 2 |
| `--records tschema.jsonl` | nothing | 2 |
