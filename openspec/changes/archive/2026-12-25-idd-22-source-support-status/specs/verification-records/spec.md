## ADDED Requirements

### Requirement: Source support has a status

When a result of the `tschema-check` plugin is written as a verification record, its `status` SHALL follow from the claim's `source_support`: `attested` and `doc` give `supported`, `inferred` gives `partial`, and `unsupported` gives `unresolved`, because a source that is silent does not show the statement false. A `partial` stands against its proposition by "Which verdict counts", so a claim that its source only implies is one that `not-refuted` names. The difference between `attested` and `doc` stays in the record: `evidence_ref` names the source, and `notes` says when it is not the primary one. `method` is the custom value `x-source-check`. `docs/VERIFICATION.md` and the format document of the plugin `tschema-check` SHALL both state the mapping.

No tool makes these records. A record names a proposition of a ledger by its full id, and a claim of `tschema.jsonl` holds no such id: its own `id` is not one of a ledger, and its `text` and `location` belong to the checked document. A tool SHALL NOT find the proposition by comparing texts.

#### Scenario: A source that is silent

- **WHEN** a claim whose `source_support` is `unsupported` is written as a verification record
- **THEN** the status is `unresolved` and not `refuted`

##### Example: the status of each source_support

| `source_support` | `status` |
|---|---|
| `attested` | `supported` |
| `doc` | `supported` |
| `inferred` | `partial` |
| `unsupported` | `unresolved` |
