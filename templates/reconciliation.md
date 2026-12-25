# Reconciliation — <id>

> **Template.** Delete this note, the example rows, the example decisions and the revalidation block when filling in. Write the headings in `project.languages.human`; the file name, `In short:`, `Why it matters:`, `Kind:`, `Way:`, `Decided (<YYYY-MM-DD>):` and `By:` stay literal. The file has exactly five sections, in this order. Every row of the first three tables carries a `file:line` anchor; a claim without evidence becomes a `D-n` question.
>
> **Each `D-n` is read by a person before an agent.** Its title is a question, or an action, in plain words. `In short:` says the recommended path as someone who uses the product would say it, and `Why it matters:` says what goes wrong otherwise. The technical names go below, in the options and the evidence, and no identifier stands alone: its first mention carries its meaning.

- Intent: `<path of the intent file>`, type `<design doc | root cause | interview>`, captured on `<YYYY-MM-DD>`, origin `<reference and version>`
- Reconciled on: `<YYYY-MM-DD>` against `<base_branch>@<sha7>`
- Declared scope: `<modules, repos and paths>`; `exists` paths: `<paths>`; `changes` paths: `<paths>`

## Divergences: intent vs code

| Intent item | What the code says | Evidence | Proposal |
|---|---|---|---|
| Orders are refused when stock is 0 | `PlaceOrderService` accepts the order and marks it backordered | `src/orders/place-order.service.ts:48` | Change the intent: backordered is a valid outcome |

## Already delivered

| Slice of the intent | Where on the base | Evidence |
|---|---|---|
| Reserve copies when an order is placed | `<sha7>` | `src/inventory/reserve-copies.service.ts:31` |

## Not sized

| Work needed | Why the intent did not foresee it | Evidence (file:line) | Cost in tasks and PRs |
|---|---|---|---|
| Backfill `catalog.books.isbn` before the unique index | The seed data holds two books with the same ISBN | `db/seeds/books.sql:12` | 1 task, 1 PR, plus the human step in D-2 |

## Code behavior the intent does not mention

| What the code does | Where | What the intent says | Impact |
|---|---|---|---|
| Cancelling an order releases its reserved copies | `src/orders/cancel-order.service.ts:27` | Nothing | The new reservation path must keep releasing on cancel |

## Decisions to close with the team

**D-1 — When a book is out of stock, do we still take the order?**

In short: yes, the order waits for the next copies instead of being refused.
Why it matters: refusing would break two screens that already show waiting orders.
Kind: decision
Way: two-way

- (a) Yes: keep the current behavior, a `backordered` order, and rewrite the intent.
- (b) No: refuse the order when stock is 0.

**Recommendation:** (a), because `PlaceOrderService` already returns `backordered` and two callers read it (`src/orders/place-order.service.ts:48`).

Decided (<YYYY-MM-DD>): <option chosen>. By: <human, <name> | agent, coordinator, <model>>.

**D-2 — Make the shared database refuse two books with the same ISBN** · **executor: human**

In short: a person creates the rule in the shared database, after the repeated books are fixed.
Why it matters: without it, two books with the same ISBN can be sold as one.
Kind: action
Way: one-way — a unique index in the shared database blocks every duplicate write from then on

What has to happen: after the backfill, create the unique index on `catalog.books.isbn`. The agent does not run it.

Artifact:

```sql
CREATE UNIQUE INDEX books_isbn_key ON catalog.books (isbn);
```

Environments: `staging`, then `production`, one at a time.

Rollback: `DROP INDEX catalog.books_isbn_key;`

Verification after running: the index `books_isbn_key` is listed for `catalog.books` in each environment, and inserting a duplicate ISBN fails.

When: before the merge of the PR that reads the index.

Decided (<YYYY-MM-DD>): <who runs it, when, and where; pending until the human says>. By: human, <name>.

> **A fact only the person knows.** Its options are gone, and what the agent found takes their place. It is answered with the information, never with an approval.
>
> ```markdown
> **D-n — Does any project outside this repository read the order status?**
>
> In short: we need to know before changing the list of statuses.
> Why it matters: a project we cannot see from here would stop understanding its orders.
> Kind: fact
> Way: one-way — other projects depend on the published list
>
> What I found: <what the code shows, with `file:line`, and where the search stopped>
>
> Decided (<YYYY-MM-DD>): <the information, or not known>. By: human, <name>.
> ```

> **Revalidation.** Append this block, below the fifth section, only when `git log --oneline <sha>..<project.base_branch> -- <scope>` is not empty. Never rewrite the five sections above it.
>
> ```markdown
> ## Revalidation — <YYYY-MM-DD>, <base_branch>@<sha7>
>
> Commits in scope since the reconciliation: <number>
>
> | Affected item | What changed | Evidence | Consequence |
> |---|---|---|---|
> | <item> | <change> | `<file:line>` | <what this does to the plan or to a closed D-n> |
> ```
