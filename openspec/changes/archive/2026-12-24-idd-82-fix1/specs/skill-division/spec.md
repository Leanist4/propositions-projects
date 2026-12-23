## MODIFIED Requirements

### Requirement: Descriptions carry the words of the request

The description of each skill SHALL state the request of its row in the table of the requirement "The plugin ships one skill for each request" and SHALL list the words a user says for that request, among them the mode or operation word the skill had under its retired name where there was one (for example "explain", "next sentence", "reorganize", "onboard", "revision"). A description SHALL NOT contain a retired skill name.

Planning the paper and putting the lines of its ledger in reading order are two requests with similar words. The descriptions of these five skills and no others SHALL send a request to plan or reorder the paper, each in its words of the table below, to `/propositions:prop-outline-draft`: `prop-annotate`, `prop-next`, `prop-status`, `prop-all` and `prop-reorganize`. The descriptions of `prop-outline-draft` and `prop-outline-revise` SHALL send the order of the ledger's lines to `/propositions:prop-annotate`. These sentences SHALL stand within the first 1,536 characters of the description, the part that the skill listing of Claude Code shows.

#### Scenario: A mode word reaches its skill

- **WHEN** the description of `propositions:prop-structure` is read
- **THEN** it contains the word "explain" and does not contain `prop-construct`

#### Scenario: Reordering the paper is not reordering its ledger

- **WHEN** a user asks to reorder the paper, or says that the lines of the ledger are not in reading order
- **THEN** the description of the skill that does not answer the request names the one that does

##### Example: which description names which skill

- **GIVEN** the part of each description that the skill listing shows
- **WHEN** it is read
- **THEN** it holds:

| Skill | Request it sends away | Named skill |
|---|---|---|
| `prop-annotate` | outlining the paper or reordering its sections and paragraphs | `/propositions:prop-outline-draft` |
| `prop-next` | planning the sections and paragraphs of the paper | `/propositions:prop-outline-draft` |
| `prop-status` | outlining the paper or reordering it | `/propositions:prop-outline-draft` |
| `prop-all` | outlining the paper or reordering it | `/propositions:prop-outline-draft` |
| `prop-reorganize` | reordering a paper that has no approved outline yet | `/propositions:prop-outline-draft` |
| `prop-outline-draft` | putting the lines of its ledger in reading order | `/propositions:prop-annotate` |
| `prop-outline-revise` | putting the lines of the ledger in reading order | `/propositions:prop-annotate` |
