---
id: W-007
type: <story | task | bug | subtask>
parent: <id of the parent item, or empty>
created_on: <YYYY-MM-DD>
sources: [<design doc reference>, <other source>]
---

> **Template.** Delete this note when filling in. With `tracker: local` this file lives in `tracker.local_dir`, frontmatter included. With another tracker there is no frontmatter: the tracker holds id, type and parent, and the sections below are the item description. The item has no status field, because the state comes from the artifacts (the state table in `AGENTS.md`) and a status field would be a second source. Write the headings in `project.languages.human`; `## Reconciliation`, `## Acceptance criteria` and `## Delivery dependencies` stay literal, so skills and adapters can find the sections by title. The example ids use the default key `W` and 3 digits: the id of an item is `<tracker.key>-<nnn>`. Never cite a workspace path anywhere in the item.
>
> The item opens with a short part for people, with no heading, before the publication marker and the technical sections: who it is for and why, in plain words, and what it leaves out. It restates the observer and the assertion; it adds no fact the sections below do not hold, and it names no file, symbol or path. A bug writes the contract and what happens instead: `<Observer> expects <contract>; today <what happens>.` It stays out of headed sections, so `write_section` never touches it, and it follows any line the tracker adapter requires first, such as the parent line of `tracker/github`. Skills and adapters read only the headed sections below.

As <observer>, I want <the change, in plain words>, so that <what it gives them>.

Left out: <what this item does not do, in plain words>

Rastro-Publication: <publication_id>/<card_key>

## Context

<2 to 4 lines: why this item exists. Point to the source; do not repeat the design doc.>

## Observer and assertion

Observer: <who notices the item is done>

Assertion: <the sentence the observer will be able to say>

## Scope

<modules, repos and paths this item touches>

## Acceptance criteria

- <a criterion the observer can check without reading the code>

## Delivery dependencies

> Keep the table on the story, standalone item, or every flat card. Give each slice card its own **Slice:** key. Each edge has a prerequisite evidenced by the reconciliation. Keep a stable key when the display order changes.

| Slice | Outcome | Acceptance check | depends_on | Branch target |
|---|---|---|---|---|
| S-01 | <first independently reviewable result> | <check> | [] | base |
| S-02 | <second independently reviewable result> | <check> | [] | base |
| S-03 | <result requiring the code of S-01> | <check> | [S-01] | S-01 |

## Sources

- Design doc: <reference>, version <version>, captured on <YYYY-MM-DD>; the source of truth
- Reconciled against `<base_branch>@<sha7>` on <YYYY-MM-DD>

## Reconciliation

> Tables only, no free paragraph. Each cell holds at most 200 characters. Record findings and decisions, never design doc content. This section summarizes `reconciliation.md`; the five tables repeat its five sections. One exception: each `D-n` with executor `human` gets a human-execution block below the decisions table, with its artifact verbatim in a fenced block. The artifact is exempt from the 200-character budget and is never cut, because `implement` builds its `[HUMAN]` task from this block.

### Divergences: intent vs code

| Intent item | What the code says | Evidence | Proposal |
|---|---|---|---|

### Already delivered

| Slice of the intent | Where on the base | Evidence |
|---|---|---|

### Not sized

| Work needed | Why the intent did not foresee it | Evidence (file:line) | Cost in tasks and PRs |
|---|---|---|---|

### Code behavior the intent does not mention

| What the code does | Where | What the intent says | Impact |
|---|---|---|---|

### Decisions to close with the team

| D-n | Decision | Way | Executor | Decided |
|---|---|---|---|---|
| D-1 | <question and recommendation> | two-way | agent | Decided (<YYYY-MM-DD>): <option chosen>. By: <author> |
| D-2 | <what has to happen, in one line> | one-way | human | Decided (<YYYY-MM-DD>): <who runs it, when and where; pending until the human says>. By: human, <name> |

#### D-2 — human execution

| Field | Value |
|---|---|
| Executor | human: <who runs it> |
| Environments | <staging, then production, one at a time> |
| When | <before or after> the merge of <which PR> |
| Rollback | <how to undo it, or "not reversible"; a rollback script goes in a second fenced block> |
| Verification | <what proves it ran, in each environment> |

Artifact, verbatim from `reconciliation.md`:

```sql
CREATE UNIQUE INDEX books_isbn_key ON catalog.books (isbn);
```

---

Subtask shape. The delivery graph and reconciliation are in the parent.

```markdown
---
id: W-008
type: subtask
parent: W-007
created_on: <YYYY-MM-DD>
sources: [<design doc reference>]
---

**Slice:** S-01

Rastro-Publication: <publication_id>/<card_key>

**Unblocks:** <outcome and any slices that depend on it>

**Anchor:** `<file:line>` where the change lands

**Applicable decisions:** <D-n and DT-nn that bind this subtask>

**Revert:** <how to undo this subtask after rolling back its dependents, if any>

## Scope

<repository-relative write paths for this slice>

## Acceptance criteria

- <the acceptance check from this slice's graph row>
```
