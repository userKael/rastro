---
name: deliver
description: Prepares a branch with verified commits for review and opens its PR. It checks scope hygiene, the branch name and every commit message, writes the PR title and a durable PR description, generates a self-check from the project's rules by ID, runs a final verification that must be green, opens the PR through the code host and links it to its work item. Use when the request is "open the PR", "prepare the PR", "finish the branch", "ready for review", or right before a branch-finishing skill opens a PR. Do NOT use to write or fix feature code (that is implement), to create work items (that is breakdown), or to review someone else's PR. Ends at a continuity gate that stops by default.
---

# deliver

**Input:** a branch with verified commits, plus the workspace `<workspace>/<id>/` that `implement` left: `design-doc.md`, the frozen copy of the design doc; `reconciliation.md`; `plan.md`; and `rulings.md`, after subagent execution or a continuous run.

**Output:** a PR open on the code host and linked to its item, with a description that holds everything that has to outlive the workspace. With `code_host.kind` set to `none`, the output is the description file the code-host adapter writes, for a human to publish.

Steps 0 to 10 run in order, then the continuity gate. This skill does not write the commits: they exist when it runs. It audits them and fixes what can still be fixed.

## Requirements

- `.rastro/config.yml`. Without it, stop and tell the human to run the `setup` skill.
- Two ports, reached through their adapters and never by naming a tool:
  - Code host, with `<kind>` from `code_host.kind`. Read `.rastro/adapters/code-host/<kind>.md` when it exists, otherwise `${CLAUDE_PLUGIN_ROOT}/adapters/code-host/<kind>.md`, before `open_change_request`, `update_body`, `ci_status` or `collapsible`.
  - Tracker, with `<kind>` from `tracker.kind`. Read `.rastro/adapters/tracker/<kind>.md` when it exists, otherwise `${CLAUDE_PLUGIN_ROOT}/adapters/tracker/<kind>.md`, before `read_item`, `comment` or `link_change_request`.
- If the adapter file does not exist, stop and report. Never improvise a capability the adapter does not describe.
- The `doctor` checks each adapter's requirements at session start. When it reported a problem for an adapter this skill uses, stop and report it. Do not work around the missing tool.
- PR description template: the project's own template when there is one, that is the file named by `code_host.template`, or else the default template file that the code-host adapter names, when it exists in the repository. Otherwise `${CLAUDE_PLUGIN_ROOT}/templates/pr-description.md`.
- Team profile, optional: `.rastro/profiles/deliver.md`. Its `## PR description` section replaces the sections of the template. Its `## Additional checks` section lists extra checks, each with the step where it runs and whether it is a gate or an observation. Run each one at its step. A check marked as a gate that fails makes the recommended option of its gate "adjust", so that gate stops even in a continuous run.
- Writing rules, optional: when `.rastro/profiles/writing.md` exists, apply it to every text a person reads. That covers the PR description, comments on the item and gates.
- Optional skill: `superpowers:finishing-a-development-branch`. In a run that stops at every gate, when it is installed, it opens a new PR with the title, body and target this skill produces. Without it, this skill opens the PR directly through the code-host port. Step 9 says when this skill pushes or updates the PR itself.

## Precedence

`AGENTS.md` › the team profile › the defaults of this skill › the superpowers defaults. That order governs rules and conventions.

Doctrine is not overridable: not by a profile, not by AGENTS.md, not by any other skill. In this skill, doctrine is: every gate stops by default, the final verification gate is absolute, every claim carries its proof (the command and an excerpt of its output, or the `file:line`) or says `NOT VERIFIED`, no PR opens without the whole-branch review of `implement`, every decision in the PR names who took it and never credits the person with an agent's choice, and agent artifacts are never versioned or cited.

The rules at `architecture.rules` and the conventions in the AGENTS.md block precede this skill. It cites them by rule ID or by section title, and never copies their text: a copied rule drifts from its source.

This skill is the preprocessor of PR creation. In a run that stops at every gate, with `superpowers:finishing-a-development-branch`, run this skill until every gate is green, then hand that skill exactly the title, body and target produced here. In a run that stops at every gate, if the finishing skill has already reached PR creation, stop it, run this skill, then go back. In a continuous run, that skill is never entered: Step 9 says why. A PR never opens without passing here.

## Inviolable rules

1. It is FORBIDDEN to report completion, to say "ready" or "ready for review", or to hand off to a branch-finishing skill while any configured verify command is red.
2. No suppression closes a gate. No disabled lint rule, no skipped, focused or excluded test, no comment or cast that silences the type checker.
3. Never cite a workspace path in the PR description or in the tracker: it is a dead link the next day. Never commit a workspace file.
4. Never rewrite the history of a branch that has an open PR.
5. Never pretend the link exists. A link that was not created is reported as not created.
6. Verification numbers come from a real run on the current revision. The PR description is the only source of those numbers.
7. Known debt in a rule is never precedent, and this skill never adds to it.
8. Never write a claim of state in the PR description, a gate or a report without its proof: the command and an excerpt of its output, or the `file:line`. What has no proof is written `NOT VERIFIED`, with what would prove it, and is never counted as a pass.

## Step 0 — Traceability context

Collect these fields before anything else:

| Field | Source | Required |
|---|---|---|
| Item | the id in the branch name, read with `read_item` | yes |
| Parent item | `read_item` on the parent | when there is one |
| Design doc | provenance header of `<workspace>/<id>/design-doc.md`, the frozen copy: link, version, capture date | when there is one |
| Plan | `<workspace>/<id>/plan.md` | yes |
| Whole-branch review | `## Whole-branch review` of the plan | yes |
| Reconciliation | `<workspace>/<id>/reconciliation.md`, or the parent's `## Reconciliation` | when there was one |
| Slice and dependencies | item graph and `<workspace>/<id>/delivery.md` | for graph items |
| Target and evidence | recorded target, current ref and prerequisite state | yes |
| Branch state | Not pushed, Pushed, no PR, or Pushed with a PR open | yes |

With `tracker: none`, the item is `<workspace>/<slug>/item.md`. With `tracker: local`, `read_item` reads the item file.

Once the item and its parent are read, read the execution mode, as `## Execution mode` in the AGENTS.md block says (template: `${CLAUDE_PLUGIN_ROOT}/templates/agents-md-block.md`). For a project whose AGENTS.md block predates the section, the top item is the parent, or the item itself when it has no parent. For a flat graph use the publication id.

The branch is pushed when `git ls-remote --heads origin <branch>` prints it. A PR is open when the human, or an earlier run of this skill, gives its URL. When that is not known, the gate below asks for it. When the branch is pushed and the PR URL is not known, the gate needs the person's input and stops even in a continuous run.

Refresh readiness and target using `implement` § Resolve readiness and target. Record the actual target of an open PR. If its prerequisite moved, merged or closed, re-evaluate it. For a changed target or head, show the diff and ancestry against the intended target and resolve drift before Step 1. In particular, a squash merge may require cleaning the branch comparison before retargeting. Do not rewrite an open PR's history. Take any target or scope change to a decision gate. Use the code-host adapter to retarget when supported, otherwise request the manual retarget or an approved replacement. Verify the actual target and run scope, commit and final verification against it before handoff. If the necessary evidence or a clean comparison is unavailable, pause the delivery.

- The plan is not versioned. What lasts is its content, transposed into the PR description in Step 5. If `<workspace>/<id>/plan.md` does not exist, stop. Either the execution did not go through `implement`, or the workspace was deleted too early, and without the plan there is nothing to transpose.
- When the plan has no `## Whole-branch review`, or the commit it reviewed is not on this branch, stop and send the branch back to `implement`, to its whole-branch review. A review of each task does not replace it. A commit added after it only to answer the review of an open PR does not reopen it: the PR review covers that commit.
- The Context section of the PR carries only links that outlive the workspace: the item, and the design doc with its version and date.
- When the parent declared in the design doc differs from the item's real parent, record the divergence in the PR description. Do not propagate it.

**Context check.** Compare the fields with each other. When every required field was read and they agree, go on without asking, and print one line: `Context: <title> (<id>), <n> tasks, into <effective target>, <branch state>.` When stacked, the line also names the prerequisite slice and its PR.

Raise the gate below only when the answer is the person's to give:

- a required field is missing and none of the stops above covers it;
- two sources disagree: the plan or the reconciliation belongs to another item, the design doc of the item is not the frozen one, or the branch carries the id of another item;
- the branch is pushed and the PR URL is not known.

**Gate — context of <id>: <the question the missing or divergent field raises>?** Class: fork. Mode: decision. Closes: human. State:

| Field | Value |
|---|---|
| Item | <id> — <title> |
| <missing or divergent field> | <each value, with where it came from> |

Then ask with the structured question tool: one option per value found, or give the missing one. Without that tool, end the turn with the question.

## Step 1 — Scope hygiene

Run and read:

```bash
git status --porcelain
git diff --stat
git diff --stat <target>...HEAD
```

`<target>` is the refreshed effective target from Step 0. Use the resolved ref for all local comparisons and its branch name for the code host.

Compare every file, uncommitted or already on the branch, with the scope of the item from Step 0. A file that does not serve the item does not enter the PR.

Stage with explicit paths only. `git add -A`, `git add .` and `git commit -a` are forbidden. The agent harness denies them, and the `pre-commit` hook refuses the files they would drag in.

Without a written request from the human, these never enter: files matching `conventions.forbidden_paths`, the workspace, dumps and CSVs, and any file holding data of a class listed in `architecture.sensitive_data`.

Before each commit, read what is staged:

```bash
git diff --cached --stat
git diff --cached --name-only
```

**Scope gate.** Go on only when every line of `git diff --cached --name-only` is justified by the item in one sentence. An unjustified staged file leaves the index. An unjustified file already committed on the branch follows the Step 3 table. While no PR is open, rewrite it out of the history; when the branch was already pushed, the push in Step 9 then uses `--force-with-lease`. With a PR open, remove it in a commit of its own and record it in `## Recorded debt`. A sensitive file that was already pushed is a leak: stop and tell the human, because removing it from the branch does not remove it from the remote.

## Step 2 — Branch name

The format is `conventions.branch`. The type comes from `conventions.types`. The id is the item this PR delivers, never its umbrella story. The slug has 2 to 5 words in `project.languages.machine`.

The type of the branch matches the predominant type of its commits. Count them:

```bash
git log --format=%s <target>..HEAD | sed -E 's/^([a-z]+).*/\1/' | sort | uniq -c | sort -rn
```

A `feat` branch whose commits are all `docs` should be a `docs` branch.

| Branch state | Wrong type or format |
|---|---|
| Not pushed | Rename it: `git branch -m <type>/<id>-<slug>` |
| Pushed, no PR | Rename it, push the new name in Step 9, and tell the human the old remote branch still exists |
| Pushed with a PR open | Do not rename. Record the divergence in `## Recorded debt` |

## Step 3 — Commit audit

The commits already exist: whoever executed the plan committed each task. This step audits them.

The convention is `### Commit message` under `## Delivery conventions` in the AGENTS.md block, with the format in `conventions.commit`. Check every commit against it:

```bash
git log --format=%s <target>..HEAD
git rev-list --count <target>..HEAD
git log --format=%B <target>..HEAD | grep -c '^Co-Authored-By:'
```

- Every subject matches `conventions.commit`, with a scope from `architecture.modules` or `shared`, `infra`, `ci`, `docs`, written in `project.languages.machine`.
- Every commit has a body that says why. It cites the `DT-nn` or `D-n` it implements.
- When `conventions.co_author_trailer` is `true`, the trailer count equals the commit count. The trailer names the real model of the session that wrote the commit, never a name copied from an example. The string stays the same across the branch, and changes when the model changes mid-branch.

| Branch state | A commit out of format |
|---|---|
| Not pushed | Rewrite it with `git rebase` or `git commit --amend`, then check again with `git log --format=%s <target>..HEAD` |
| Pushed, no PR | Rewrite it. The push in Step 9 then uses `--force-with-lease`, and the push gate says so, so anyone following the branch is warned |
| Pushed with a PR open | Do not rewrite. Record it in `## Recorded debt`, and make sure the PR title is right: with squash merge, the title is what lands on the base branch |

The `commit-msg` hook validates each message when it is written. Never use `--no-verify`. When the hook refuses, the message is wrong, not the hook.

With a merge mode other than squash, every commit lands on the base branch as it is. In this mode the CI file runs `check-commits`, which validates the subject of every commit of the branch against `conventions.commit`, and the PR title check does not run. When the git hooks are installed, run the same check before the push:

```bash
bash .rastro/git-hooks/check-commits <target> <branch>
```

Many commits out of format means the convention does not reach whoever commits. The fix belongs in the AGENTS.md block, not in this skill. Say so in the report.

## Step 4 — PR title

The title is written in `project.languages.machine`. Keep any slice or legacy stack ordinal in `## Context` of the body. The title outlives the delivery order.

When `code_host.merge` is `squash`, the title becomes the commit message on the base branch, and no local hook sees it. Validate it as a commit: the format in `conventions.commit`, a valid type and scope, a non-empty subject, no trailing period, and at most 100 characters. Print the character count. When the git hooks are installed, run the check the CI runs:

```bash
bash .rastro/git-hooks/check-pr-title "<title>" "<branch>"
```

**Title gate.** Go on only when the check passes and the count is printed. With another merge mode, the title is not a commit, and only the language and the ordinal rule apply.

## Step 5 — PR description

Fill the template from Requirements: every section it does not mark optional. When `.rastro/profiles/deliver.md` has a `## PR description` section, its sections replace the template's. Write in `project.languages.human`. Markers and identifiers stay literal: `## Reconciliation`, `[HUMAN]`, `D-n`, `DT-nn`, rule IDs.

Use `## Rule self-check` only when Step 6 leaves a ⚠. With a custom template, place the reviewer summary at the top, then any pending human execution and the dependency state. Add other required sections where the template leaves room.

Rules by section:

- **Pending human execution.** From the `[HUMAN]` tasks of the plan: per environment, what already ran and what has not. Write that a step ran only when the person who ran it confirmed it. It comes right after the reviewer summary, whose last bullet names a step that blocks the merge. Collapse a script longer than the table. Remove it whole when the plan had no `[HUMAN]` task.
- **Reviewer summary.** Lead with the outcome and what reviewers should focus on, plus the verification result and any merge blocker. Keep it to three short bullets. Nothing comes before it. A real verification that ended `NOT VERIFIED` is named in the verification bullet, never folded into a pass.
- **Dependency state.** Show the effective target and the declared prerequisites with links or evidence, including any unmerged code or human steps. Retain the summary and dependency state at the top even when a project profile customizes later sections.
- **Context.** The Step 0 fields, with no placeholder and no "to be defined". The design doc enters as link, version and date, never as content. The plan enters as content in the collapsed block at the end, never as a path. When this PR adds or changes a design doc, Context also carries three counts of that document: required sections, optional sections and `DT-nn`. Each count comes with the count of the previous version, both taken from the materialized markdown.
- **What this PR delivers.** The contract and its edge: changed signatures, new fields, error statuses. When the error contract of the design doc differs from what the code maps, the implementation wins, and the divergence is recorded here.
- **Closed decisions.** By ID, with who decided, from the `By:` of its record: the person, or the agent and its role. An answer recorded without `By:` is written `NOT VERIFIED` in that column, never credited to the person. A decision taken during implementation that is not in the design doc is marked new.
- **Risks and rollback.** The order that cannot be inverted, the compensation, and what happens when the change fails halfway.
- **Verification.** The exact numbers from Step 8, never a checkbox. One row per real verification of the plan, with the commit it ran on, or `NOT VERIFIED` with who runs what. One row with the whole-branch review: its reviewer, the range it read and its count of findings, fixed and recorded.
- **Next PRs.** Only directly related slices that are ready or waiting. Show their actual prerequisite keys and current state.
- **Reconciliation.** Link to the holder when a tracker publishes it. With `tracker: none`, include the five tables and any reviewed human-execution blocks here. Collapse the full content when supported.
- **Divergences from the design doc.** Transposed from `reconciliation.md`. Without it the reviewer rereads the design doc and concludes the PR is wrong.
- **Recorded debt.** What was left out on purpose: the branch name divergence of Step 2, the commits Step 3 could not rewrite, a red check proven pre-existing in Step 8, and every ⚠ of Step 6 that was not fixed.
- **Golden paths created or evolved.** Only when the branch changed a golden path file. One row per golden path, from its `## History`, with the person who closed its review gate, from the `- Golden path` line of `rulings.md`.
- **Rule self-check.** Only when Step 6 left a ⚠.
- **Agent rulings.** From Step 7. Removed whole when Step 7 writes no row.
- **Executed plan.** The whole content of `plan.md`. Collapsed when the `collapsible` capability of the code-host adapter says supported, otherwise a plain section marked optional in its title. When the plan dominates the description, cut the tasks already delivered by prerequisite PRs and say they were cut.

The numbers stay in sync. After each commit that answers a review, rerun Step 8 and update the description with `update_body` in the same push. A test added during review without that update leaves one PR with several counts, and the description is the only source of the numbers.

## Step 6 — Self-check against the rules

Read the rules where `architecture.rules` points. Each rule is an entry `**[<rule-id>]**` with its symptom, why it matters here, what to ask the author, and its known debt. Generate the table from that list, one row per rule ID. Never number the rules and never copy their text into the table.

| Rule | Result | Evidence |
|---|---|---|
| `[<rule-id>]` | ✅, ⚠ or n/a | `file:line`, or the reason |

- ✅ cites the `file:line` that complies, or the search over the diff that found no symptom.
- n/a only when the diff does not touch what the rule covers. Say why in one sentence.
- ⚠ requires one of two things: a fix before the push, or a line in `## Recorded debt` with its justification. When any ⚠ remains, paste the table into `## Rule self-check`.
- Known debt lists the files that already broke the rule when it was written. It is not precedent, and the list does not grow. A new file with the same defect is a blocking ⚠, and this skill never adds a file to that list.

An entry whose fields are still `<...>` placeholders, as in the shipped example, is not a rule. When the target holds no rule entry, or only placeholder entries, say "no rules defined" in the report and skip the table. Never audit a placeholder entry, and never invent a rule.

When `docs.public_portal` is set, add one observation. If the diff touches a business rule, a contract or a published event and no portal file changed, answer in one sentence: is the published rule still true? If yes, go on. If not, fix the page now, or record in `## Recorded debt` which page is now wrong. This is a safety net. The primary detection belongs to `reconcile` and `breakdown`, and a page that arrives here outdated escaped both. Code commits rarely touch the public docs, which is why the question exists.

Run here every check of `## Additional checks` that names this step.

Then check the golden paths. For each `new` or `changes` component of the branch whose type has a golden path in the `architecture.golden_paths` folder, check each item of its `## Checklist` and its `## Security` against the diff. A golden path whose `verified_by` is `automated: <command>` is checked by running the command, never by reading. Add one row per golden path to the table, named by its id: ✅, or ⚠ with the `file:line`. When the rules table was skipped because no rules are defined, the golden-path rows form the table on their own. A ⚠ follows the rule above: a fix before the push, or a line in `## Recorded debt`. A component that contradicts a golden path with no decision is not debt: it goes back to `implement`, to its golden-path gate.

A current golden path with `verified_by: review` is a candidate for an automated check when at least two compatible components have been verified. Find them from the canonical examples and from the relevant conventions and diff, then check their actual code against the pattern. The components need not both appear in `instances`. It goes to the continuity gate as an observation, never as a ⚠ and never as a gate of its own.

## Step 7 — Agent rulings

`<workspace>/<id>/rulings.md` holds four kinds of entry. After subagent execution, `implement` appended the rulings it extracted before deleting the subagent workspace. In a continuous run, each confirmation gate, and each two-way `D-n` the coordinator closed, appended a line that starts with `- Continuous run,`. Before editing an existing test, the agent wrote a `VERDICT` block. At each golden-path review gate, `implement` wrote a line that starts with `- Golden path`. Read the file when it exists.

If the file holds no subagent ruling and the subagent workspace still exists, extract now from its ledger every line that carries `Ruling:`, `parked` or `minor (deferred)`. Once that workspace is deleted, nothing is recoverable.

Write one row per ruling in `## Agent rulings`: the task, the finding, the ruling, and where it went (a next item, recorded debt, or dropped). Subagents read local files and never see the session that dispatched them. A ruling that lives only in their workspace never reaches the human reviewer, and the PR description is the one durable place.

Write one row per `- Continuous run,` line too: the skill as the task, the gate title as the finding, the option taken as the ruling, and `continuous run` as where it went. Write one row per `VERDICT` block: the test file and case as the task, the wrong artifact as the finding, the why as the ruling, and the files of its `I will edit:` line as where it went. A reviewer reads there why an existing test changed. The `- Golden path` lines get no row here: they go to `## Golden paths created or evolved`. Every row carries its author in the `By` column, from the `By:` of its line, or the role of the agent that wrote it. Identical `- Continuous run,` lines, such as the one a re-run of this skill appended again, become one row. The gate of Step 9 gets no row: the open PR is its record.

When the file is absent and there was no subagent execution, remove the section whole. Never leave an empty heading.

## Step 8 — Final verification

Check the machine first: run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/claude/doctor.sh"` and read its `verify.requires` lines. Then run the configured commands in this order and capture their output: `verify.lint`, `verify.unit`, `verify.typecheck`. Also run `verify.integration` when a path in `git diff --name-only <target>...HEAD` matches `verify.integration_when`. A key left empty is reported as not configured, never as passed.

Extract the exact numbers from the output: test suites, tests, and the coverage line when the unit command prints one. They go to `## Verification`.

**Verification gate. It is absolute.** It is FORBIDDEN to report completion while any of these commands is red.

- A red lint is fixed in the code, never by disabling the rule.
- A red test follows `## Failing tests` in the AGENTS.md block: the verdict comes before any edit. It is never fixed by skipping, focusing or excluding a test, or by widening a mock or a fixture.
- A red type check is fixed in the code, never by an ignore comment, an escape-hatch type or a non-null assertion. An inventoried suppression debt only shrinks.
- A configured command that cannot run here because an entry of `verify.requires` is missing is not green either. Stop at this gate and name the entry. The person fixes the machine, or chooses to let CI run the command; the push gate then says so, and `ci_status` after the push is its proof.
- A command already red before this branch: prove it on `<target>` in a temporary worktree, never with `git stash` and never by comparison with another branch. Run `tmp=$(mktemp -d)` and `git worktree add --detach "$tmp/target" <target>`, rerun the command inside `$tmp/target`, then `git worktree remove --force "$tmp/target"`. A failure caused by the fresh worktree itself, such as missing dependencies, proves nothing. Record a proven pre-existing failure in `## Recorded debt`. Only then does the gate pass for that command.

Copy the result of each real verification from the plan, with the commit it ran on. A result taken on an earlier commit than the head is reported with that commit, never as a result on this revision. A real verification that ended `NOT VERIFIED` stays so in `## Verification`, with who runs what: it neither closes nor blocks this gate, and the reviewer summary names it.

Coverage is not evidence of behavior. A mock that returns a complete fixture hides code that wipes a field, and a guard on the wrong field passes a full suite. When the PR touches an integration with an external system, `## Verification` says whether it was tested by hand against that system, and what is still not exercised. For a component whose type is in `architecture.boundary_types`, list there each real-system scenario of its golden path: run and passed, or not run, with the reason.

## Step 9 — Handoff

With every gate green, print the delivery block:

```
Branch: <branch>
Title:  <title>   (<n> characters)
Target: <effective branch from Step 0>
Body:   <the full description, ready to paste>
```

A stacked PR targets the open PR head of its declared code prerequisite. After that prerequisite lands, the effective target is base when the diff is clean and Step 0 confirms it.

When preparing delivery in a batch, stop at each unresolved gate before taking its action and return its state to the coordinator. A batch worker returns this delivery block, the exact verified commit and check output to the coordinator before any push, PR update or tracker write. The coordinator validates the head, target and current evidence, then resumes the publication gates. A failed hard check returns a blocker.

The branch must be on the remote before the PR opens. The push is `git push -u origin <branch>`, with `--force-with-lease` added when Step 3 rewrote history. Step 3 rewrites only while no PR is open.

| Branch state | After a yes at the gate below |
|---|---|
| Not pushed, or Pushed, no PR | Push, then call `open_change_request` with the branch, the target, the title and the body |
| Pushed with a PR open | Push, then call `update_body` with the whole new description. Never open a second PR |

Who runs the row:

- With `code_host.kind` set to `none`, nothing is pushed, even when the finishing skill is installed: `none` wins. `open_change_request` or `update_body` writes the description file and gives the human the push command.
- With a PR open, this skill runs the row itself. A branch-finishing skill would open a second PR.
- With `superpowers:finishing-a-development-branch`, no PR open and a run that stops at every gate, hand it exactly this title, body and target at its PR option. Its option menu is the push decision: do not raise the gate below. After a Step 3 rewrite, raise the gate and run the lease push here first, then hand over. The lease push never leaves this skill.
- In a continuous run, raise the gate below and run the row here, even with the finishing skill installed: its option menu would stop the run at a confirmation.
- A push with lease after a Step 3 rewrite stops at the gate below even in a continuous run: the warning to whoever follows the branch is the person's to hear.
- Without that skill, raise the gate below, then run the row.

**Gate — PR for <id>: push <branch> and open the PR, or update its description?** Class: fork. Mode: confirmation. Closes: human or coordinator. State:

| | |
|---|---|
| Branch | `<branch>`, <n> commits, <branch state> |
| Target | `<target>` |
| Title | `<title>` (<n> characters) |
| Verification | <lint, tests and type check, with their numbers> |
| Push | plain, or with lease after a rewrite |
| PR | opened after the push, or <link> with its description updated |

Ask with the structured question tool, recommended option first: push and run the row, or adjust. Without that tool, end the turn with the question.

After the PR exists:

- Call `ci_status` and confirm the pipeline ran. An absent pipeline is never reported as passing.
- Confirm the open PR target matches the resolved target. When stacked, report the linked prerequisite and confirm the merge order.

## Step 10 — Item ↔ PR link

Link the item named in the branch to the PR URL. Check what exists first: this skill runs again after each review, so the step is idempotent.

- `tracker: local`: the link is the item id in the PR title. Nothing is written to the item file. Confirm the title carries the id.
- `tracker: none`: there is no item outside the workspace to link. Say so.
- Any other tracker: call `link_change_request` with the item id and the PR URL, through the tracker port. The adapter checks for an existing link, creates one when its tool can, and otherwise gives the path that exists, such as a comment on the item with the PR URL and title plus a one-line request to the human for the formal link.

Never pretend the link exists. The report names the path that produced the result: already linked by an integration, created, commented with a human action pending, or the id in the title. With every item linked to its PR, whether one item maps to one PR becomes measurable; a link reported but absent corrupts exactly that measure.

## Gate — continuity

Refresh the graph and readiness from `implement` Stage 1 after recording this PR. Classify each remaining slice as ready, waiting or in progress. A PR opened in this run can unlock a stack only when it meets the declared prerequisite's conditions. A ready sibling can start even when another sibling is blocked. A ready `[no PR]` slice is handed to its human executor. In a single-item continuous run, choose the lowest stable key among ready agent-executed slices as the tie-break. For a batch, return this information to the coordinator and let its scheduler choose from the ready set.

Print the title, then the state only:

**Gate — PR <ref> open: stop for review or continue to <next id>?** Class: fork. Mode: confirmation. Closes: human or coordinator.

| | |
|---|---|
| PR | <link> — <title> |
| Item | <id>, with <n> items left under <parent or publication> |
| Ready slices | <ids and effective targets> |
| Waiting slices | <ids and dependency blockers> |
| Item ↔ PR link | <linked, commented and pending, id in the title, or no tracker> |
| Human execution | <none, done in some environments, or all pending> |
| CI | <state from `ci_status`, or unavailable> |

Each pending action, and each candidate for an automated check from Step 6, becomes one note of one line below the table, never a parenthesis in a cell:

- `Formal link pending: <the one action the human takes>.`
- `⚠ <id> (<what it is>) is pending and blocks the merge of this PR.`
- `Golden path <id>: <n> instances, verified by review. A candidate for an automated check.`

`⚠` marks only what blocks the merge. The human should not discover it in the PR description after approving.

A candidate for an automated check is an observation: it carries no `⚠`, and it neither blocks the merge nor stops a continuous run.

Then ask with the structured question tool, without repeating the options in the text. Without that tool, end the turn with the question.

| Option | What it does |
|---|---|
| Stop here (recommended when the run stops at every gate) | Hands the PR to review: automatic through the review port when `review.kind` is not `none`, and human always. The run ends, and `<workspace>/mode` is deleted |
| Next item <id> (recommended in a continuous run) | Starts `implement` on that item: once the review of this PR is addressed, or, in a continuous run, at once, after the PR is handed to review |

The default is to stop. A continuous run is the person's choice to go on: the line of this gate goes to `<workspace>/<next id>/rulings.md`, so it reaches the next PR. Under **Next item**, a continuous run hands this PR to review, as **Stop here** does, before it starts the next item.

When no agent-executed slice is ready, there is nothing to choose. Show the evidence needed to unblock the waiting slices and report any pending human work, then print the gate title without the "continue to" question, and the state, hand the PR to review as **Stop here** does, end the run by deleting `<workspace>/mode`, and stop without asking.

A subagent never raises a gate of this skill. It returns the state as text and ends; the session that dispatched it asks the human.

## Anti-patterns: immediate refusal

- `git add -A`, `git add .` or `git commit -a`.
- `git commit --no-verify`.
- A PR title outside `conventions.commit` when merging by squash, written in `project.languages.human`, or carrying a stack ordinal.
- A commit message in `project.languages.human`, without a body, or without the trailer when `conventions.co_author_trailer` is `true`.
- A trailer with a model name copied from an example instead of the real model of the session.
- A code comment that breaks `### Comments in code` under `## Delivery conventions` in the AGENTS.md block.
- `## Verification` with a checkbox instead of a number, or with a number from an earlier push.
- A claim with no proof that does not say `NOT VERIFIED`, or a `NOT VERIFIED` counted as a pass.
- Opening a PR whose plan has no whole-branch review.
- Reporting completion with a red check.
- A suppression used to close a gate.
- Pushing without the plan in the workspace.
- Committing any workspace file.
- Citing a workspace path in the PR description or in the tracker.
- Rewriting the history of a branch that has an open PR.

## Handoff

- Stop: the PR goes to review. A review that asks for changes is answered by fix commits, and this skill runs again from Step 1. It is idempotent: the link, the description and the numbers are checked before they are written.
- Next item: `implement`, with the id of the selected ready item.

## What this skill does NOT do

| Not this skill | Who does it |
|---|---|
| Write feature code or the plan | `implement` |
| Create work items | `breakdown` |
| Write or change the design doc | `design-doc`, then the team |
| Decide `D-n` | the human, at the reconciliation gate |
| Review the PR | the review port, and a human always |
| Run a `[HUMAN]` step | the human |
| Merge, roll out, flip a flag or deploy | the human |
