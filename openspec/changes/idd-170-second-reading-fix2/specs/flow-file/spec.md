## MODIFIED Requirements

### Requirement: Decisions, reader reports and approvals are kept beside the flow

The directory of a flow SHALL hold, beside `FLOW.md`, `SOURCES.md` and `REMOVED.md`: `DECISIONS.md`, with one dated entry per decision that gives the author's words verbatim, how they were read, what was applied, what was not applied and why, and what is left for the author; a directory `readers/` with one report per reading, named `v<version>-<read or sentences>-<scope>-<integer>.md`, where the integer of a new name SHALL be one more than the largest integer of the reports of that kind, scope and version already in `readers/` and of the names of that kind, scope and version that lines `Read again in:` of the entries for that version already give, and 1 when there is neither, so that a missing number is not filled, a new name is never the name of a report that was already there, a name that a line `Read again in:` already gives is taken whether or not its report is in `readers/`, and no two lines `Read again in:` give the same name; a reading that answers a line `Read again in:` SHALL be saved under the name that line gives, and that is not a new name: the rule for a new name does not apply to it; and `APPROVALS.md`, to which one entry per approval is appended and in which no earlier entry is changed. An approval entry SHALL hold the time with its UTC offset, the version, the SHA-256 of `FLOW.md` and of `SOURCES.md` as they were shown, and the author's statement verbatim.

#### Scenario: An approval entry holds its five things

- **WHEN** an approval is recorded
- **THEN** the appended entry gives the time with its offset, the version, the two SHA-256 values and the author's words, and every earlier entry of `APPROVALS.md` is unchanged

##### Example: report file names

| Reading | File name |
| ------- | --------- |
| first sequential reading of the main sections of version 3 | `v3-read-main-1.md` |
| second sequential reading of Appendix B of version 3 | `v3-read-appendix-B-2.md` |
| sentence check of ideas K1 to K9 of version 4 | `v4-sentences-K1-K9-1.md` |

#### Scenario: The next report of a scope is numbered after the largest

- **WHEN** `readers/` holds `v3-read-K3-K3-2.md` and no `v3-read-K3-K3-1.md`, no line `Read again in:` already gives a name of that kind, scope and version with a larger integer, and a reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, not `v3-read-K3-K3-2.md`

#### Scenario: A name that a line Read again in already gives is taken

- **WHEN** `readers/` holds `v3-read-K3-K3-1.md`, a line `Read again in:` of an entry for version 3 already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/`, and a new reading of the range `K3` to `K3` of version 3 is to be named
- **THEN** its name is `v3-read-K3-K3-3.md`, and no second line `Read again in:` gives `v3-read-K3-K3-2.md`

##### Example: the integer of the next report

| Reports of the scope `K3-K3` of version 3 in `readers/`, and names that lines `Read again in:` already give | Name of the next report |
| ------------------------------------------------------- | ----------------------- |
| none | `v3-read-K3-K3-1.md` |
| `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` |
| `v3-read-K3-K3-2.md` only | `v3-read-K3-K3-3.md` |
| `v3-read-K3-K3-1.md` and `v3-read-K3-K3-3.md` | `v3-read-K3-K3-4.md` |
| `v3-read-K3-K3-1.md`, and a line `Read again in:` already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/` | `v3-read-K3-K3-3.md` |

#### Scenario: A reading that answers a line Read again in is saved under the name the line gives

- **WHEN** a line `Read again in:` of an entry for version 3 gives `v3-read-K3-K3-1.md`, `readers/` holds `v3-read-K3-K3-2.md`, and the reading that answers the line is saved
- **THEN** it is saved as `v3-read-K3-K3-1.md`, not under a new name

##### Example: the name a reading is saved under

| The reading | `readers/` holds | Saved as |
| ----------- | ---------------- | -------- |
| the reading that answers a line `Read again in:` giving `v3-read-K3-K3-1.md` | `v3-read-K3-K3-2.md` | `v3-read-K3-K3-1.md` |
| a new reading of `K3` to `K3`, when no line `Read again in:` gives a name of that scope | `v3-read-K3-K3-2.md` | `v3-read-K3-K3-3.md` |
