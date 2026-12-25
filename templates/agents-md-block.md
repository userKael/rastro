<!-- rastro:begin -->
## rastro

The rastro `setup` skill manages this block. `## Non-negotiable rules` belongs to the team and is preserved when setup runs again. Everything else between the markers is regenerated, so edit it outside the markers.

In rastro skills, `${CLAUDE_PLUGIN_ROOT}` means the rastro installation directory. Claude Code substitutes it; other agents read it from the environment variable `RASTRO_ROOT`. Project settings live in `.rastro/config.yml`.

Doctrine is not overridable: not by a profile, not by team text elsewhere in this file, not by any other skill. Doctrine is the stage sequence, the state table, reconciling before slicing, the `file:line` anchor, a human executor for work the agent cannot run, stable `D-n` and `DT-nn`, gates that stop by default, who closes each gate and the author of every answer, one-way decisions closed by the person, the execution mode chosen per run, the verdict before editing a failing test, proof or `NOT VERIFIED` for every claim of state, the whole-branch review before delivery, unversioned agent artifacts, the golden-path checkpoint, and the source precedence below.

## Where you are in the flow

No skill drives the flow. The position follows from the artifacts: read the tracker and git, and the next step is in this table.

| What you observe | Next step |
|---|---|
| No source code yet, and no item for the walking skeleton | `rastro:init` (not the built-in `/init`) |
{{state_table_first_row}}
| A {{tracker_item}} exists, without `## Reconciliation` in its description | `implement`, which calls `reconcile` |
| Published graph with multiple slices to coordinate on request | `implement-multiple` |
| A {{tracker_item}} with `## Reconciliation`, no branch | `implement` |
| A branch with verified commits, no PR | `deliver` |
| A PR is open | Review: automatic when `review.kind` is not `none`; human always |

A request with no shape ("I want to rethink how stock reservation works") does not enter here. It goes to `design-doc`, which writes the design doc and publishes it. Publishing is not approving: the design doc goes back to the team for discussion, and then it enters through `breakdown`.

A repository with no source code yet starts at `rastro:init`. It records the first decisions as ADRs with the person, runs `setup`, and writes the walking skeleton as the intent of the first item, which `breakdown` takes. No golden path is written ahead of that code. In such a repository, the reconciliation's search for code behavior the intent does not mention is empty by construction: the gate says so, instead of treating the empty result as suspect.

Every gate stops by default. No skill moves to the next stage without an explicit choice: at the gate, or, in a continuous run, when the person asked for it, as `## Execution mode` says.

## Non-negotiable rules

The team writes its rules here, each in the format below. Skills cite a rule by ID, never by its position in the list, and `architecture.rules` in `.rastro/config.yml` points here by default. Replace the example with your own rules, then delete this paragraph.

- **[module-public-api]** A module imports another only through its public API.
  **Symptom:** an import of `<other-module>/internal/...`, or of any path outside `<other-module>/index.ts`.
  **Why here:** <the real consequence in this codebase>.
  **Ask the author:** <what the review comment asks for>.
  **Known debt:** <files that already violate the rule; optional>.

Known debt is not precedent and does not grow: a new file with the same defect is a blocking violation.

## Delivery conventions

These apply to every agent and every person who produces a commit, subagents included.

### Language

Branch, commit and PR title use `project.languages.machine`. The PR description and every other artifact for people use `project.languages.human`. With squash merge, the PR title becomes the commit message on the base branch.

Domain identifiers are never translated: `order`, `isbn`, `reserveCopies`.

### Branch name

The format is `conventions.branch`, by default `<type>/<id>-<short-slug>`. The `type` comes from `conventions.types` and matches the predominant type of the commits on the branch. The `<id>` is the item this PR delivers, never its umbrella story.

### Commit message

The format is `conventions.commit`, by default `<type>(<scope>): [<id>] <subject>`.

- The `scope` is a module from `architecture.modules`, or `shared`, `infra`, `ci` or `docs`.
- The subject is imperative, lowercase, without a trailing period, and at most 72 characters.
- The body is required. It explains why: the decision, the constraint or the bug behind the change. A commit that implements a named decision cites its ID (`DT-03`, `D-2`).
- When `conventions.co_author_trailer` is `true`, every commit ends with `Co-Authored-By: <the model that generated this commit> <vendor noreply address>`, review-response commits included. The trailer names the real model of the session, never a name copied from an example. The string stays the same across a branch, and changes when the model changes mid-branch.

The `commit-msg` hook validates the format. Never use `--no-verify`.

### Scope hygiene

`git add -A`, `git add .` and `git commit -a` are forbidden. Stage with explicit paths. Before each commit, compare `git diff --cached --name-only` with the scope of the item.

Without a written request, these never enter a commit: files matching `conventions.forbidden_paths`, the workspace, dumps and CSVs, and any file holding data listed in `architecture.sensitive_data`.

Git has no hook for `git add`, so only an agent harness can deny the wildcard forms. The `pre-commit` hook still refuses staged files that match `conventions.forbidden_paths`.

### Comments in code

The default is no comment. Write one only when the why is not obvious from the code: a hidden constraint, a workaround for a specific bug, a behavior that would surprise the reader. Never describe the what; a well-chosen name already does.

Never reference the task, the ticket or the caller in a comment (`// used by the order-cancel flow`, `// added for <item id>`). That belongs in the PR description. In code it rots when the code changes owner or the task is forgotten.

## Golden paths

A golden path is how this project builds one type of component, in the `architecture.golden_paths` folder, `docs/golden-paths/` by default and when the key is empty. Nobody writes one ahead of the code: the first instance of a type writes its golden path, in the same change, with the person implementing it. During the reconciliation, every later item classifies each component it adds or changes as `follows`, `extends`, `contradicts` or `no golden path`. A contradiction is a decision, never a block and never silent. Every change to a golden path file, an extension, a new verification or a maintenance edit included, goes through the golden-path review gate of `implement`, and a person closes it.

## Source precedence

When sources conflict, the one higher in this list wins.

1. Code and green tests: what runs in production.
2. `AGENTS.md`: the non-negotiable rules and these conventions.
3. ADRs: durable architecture decisions.
4. Golden paths and patterns: how to build.
5. Current plan: the plan of the item in progress.
6. Design doc: the source of the why, never of how the code is today.

Precedence settles what the code is. When code contradicts a `current` golden path, the golden-path gate settles what it should be: the golden path evolves to a new version, or the code changes. Neither wins silently.

## Gate anatomy

A gate asks the human for something only a person can give: a choice, a fact, a permission or an action. What the agent can find out alone is a check: it runs without a question, and opens a gate only when its answer depends on the person. A gate prints three parts, in this order.

1. **Title.** The title is the question, in one line: `Gate — PR #12 open: stop or continue to W-14?`. A title that names the stage and hides the decision is wrong: `GATE 3 — continuity`.
2. **State.** A two-column table with at most 6 rows and at most 80 characters per cell. What does not fit becomes a note below the table, prefixed `⚠` only when it blocks the merge. The reconciliation gate opens with two or three sentences instead of a table.
3. **Decision.** The class of the gate sets the channel.

| Class | When | Channel |
|---|---|---|
| Fork | 2 to 4 mutually exclusive paths | The structured question tool, recommended option first. The text above the question does not repeat the options |
| Deliberation | N items that each need an answer (`D-n`, `DT-nn`) | A table, one item per row, plus a quick-exit row. No widget. The reconciliation gate groups its items by what the person does, as `reconcile` lays out |

Four prohibitions:

- **Never align by whitespace.** No padding with spaces, no `  ·  ` separators, no monospace key-value lists. Outside a code block they collapse into one line. Structure is bold, table and list.
- **Never exceed the cell budget, and never nest an explanatory parenthesis in a cell.** A generous slot gets filled with prose. The budget applies to prose: a value that must stay verbatim, such as a PR title, a `file:line` or a URL, is exempt, because truncating an identifier is worse than overflowing the cell.
- **Never print the same question twice.** A menu in the text plus a question widget is one decision in two formats.
- **Never let an identifier stand alone.** The first mention of a `D-n`, a `DT-nn` or a rule ID carries its meaning: `visibility has its own field (D-2)`.

Every gate declares its class and its mode on its title line, then who closes it, as in `Class: fork. Mode: confirmation. Closes: human or coordinator.`, and `## Execution mode` defines the modes. That declaration is for agents: a worker returns it to its coordinator, and the person sees the question without it. The skill that prints the gate is its authority.

Who closes a gate follows from its mode. A `decision` or `team` gate says `Closes: human.`: only the person answers it. A `confirmation` gate says `Closes: human or coordinator.`: the person answers it, or, in a continuous run, the coordinator takes its recommended option. The coordinator is the session that runs the work for the person: the main session of a single run, or the coordinating session of `implement-multiple`. A subagent or a worker never closes a gate. Delegation does not move a `human` gate: when the person says "decide for me", the agent recommends and the gate still waits for the person's answer. "As recommended", said by the person, is the person's answer.

Every recorded answer names its author after the answer: `By: human, <name>.` or `By: agent, <role>, <model>.`, where the role is `coordinator`, `worker` or `subagent`. That holds for each `Decided (<YYYY-MM-DD>):` line, each line of `rulings.md` and the plan gate in `plan.md`. An answer recorded without `By:` reaches the PR as `By: NOT VERIFIED`, never as the person's.

For a multi-slice run, the coordinator owns the mode, raises each gate a worker returns, records the answer with its author, and owns publication and dependency decisions. Each worker has one slice and an isolated worktree. A subagent never asks the human. A subagent that meets a constraint returns the finding as text and ends its task; the session that dispatched it raises the gate. If there is no structured question tool, end the turn with the question.

## Execution mode

Every run stops at every gate, unless the person asks for a continuous one. The choice holds for that run only and is never a config key.

- **No question.** No skill asks for the mode. A run is continuous only when the person plainly says so, in any words, when starting it or later. Doubt means stop. An agent never chooses it.
- **What continuous does.** The confirmation gates take the recommended option and the PR lists them, while the decision and team gates still stop. `design-doc`, `init`, `setup`, and `reconcile` called on its own always stop.
- **Where it lives.** Only a continuous run is recorded, in `<workspace>/mode`, in three lines: `mode: continuous`, then `item: <top item id>`, then `date: <YYYY-MM-DD>`. The top item is the parent of the item, or the item itself when it has no parent. A file for another top item, or written on an earlier day, does not count: the run stops at every gate.
- **When it ends.** A continuous run ends when the person stops at a gate or asks to stop at every gate again, when a skill stops and sends the request elsewhere, or when the continuity gate of `deliver` finds no ready item. Delete `<workspace>/mode` then. In a multi-slice run only the coordinator deletes it.
- **Saying it.** `breakdown`, `implement`, `deliver` and the coordinator of `implement-multiple` print one line before their first gate, once per conversation: `Execution mode: <stop at every gate | continuous> for <top item>. Say "continuous" or "stop at every gate" to change it.`

Every gate declares its mode next to its class. The mode says what a continuous run does at that gate.

| Mode | The answer | Closes | In a continuous run |
|---|---|---|---|
| `confirmation` | confirms what the agent prepared | human or coordinator | takes the recommended option |
| `decision` | changes the content: a `D-n`, a revalidation, a discovered constraint, a golden path | human | stops |
| `team` | belongs to the team, such as publishing a design doc | human | stops |

At a confirmation gate, a continuous run still prints the title and the state, then one line, `Continuous run: took <option>.`, and appends `- Continuous run, <skill>: <gate title> Took: <option>. By: agent, coordinator, <model>.` to `rulings.md` in the workspace folder of the item. `deliver` turns those lines into rows of `## Agent rulings`. A confirmation whose recommended option needs the person's input, such as adjusting the slicing, stops.

A decision gate with no open item counts as a confirmation: a reconciliation with no `D-n`. A reconciliation whose open `D-n` are all two-way decisions, with an agent executor, counts as one too: the coordinator closes them as recommended, each `Decided` line names it as the author, and the PR lists them. A one-way `D-n` with an agent executor always stops: no agent closes it. So does a `D-n` that asks for a fact, whatever its way. The exception never applies to the golden-path review gate: every change to a golden path stops for the person, a new golden path, an extension, a move to an automated check and a maintenance edit alike, and `pre-commit` refuses the golden-path file until `rulings.md` records the person's answer. A `D-n` with a human executor does not stop a continuous run: its `[HUMAN]` task stays open, the run goes on unless that task blocks a later one, and the step appears under `Pending human execution` in the PR.

A continuous run passes gates only. A question that gathers input, such as the interview of `breakdown` or the repositories that consume a contract, still waits for the answer.

## Failing tests

A red test is a diagnosis before it is a fix. Before editing any file, write the verdict in `<workspace>/<id>/rulings.md`, the rulings file of the item:

```
VERDICT — <test file>::<case name>
Wrong artifact: test | code | design doc
Why: <the correct behavior, with the file:line that defines it>
I will edit: <file>
```

The `I will edit:` line names each file the verdict frees, by its path from the repository root. If the wrong artifact is the design doc, stop and bring it to the human. A design doc is not fixed during execution.

Editing an existing test without a written verdict is a scope violation, even when the suite turns green. These count as editing a test: loosening an assertion, changing the expected value, skipping a case, widening a mock or a fixture so it accepts the current output, and deleting a case.

Adding a case is not editing a test: a change that keeps every existing line of the file, in order, needs no verdict, and neither does a new test file. Changing or removing any existing line does. Hooks hold this rule for every file that matches `verify.test_globs` and exists on `project.base_branch`: the agent harness denies an edit that changes or removes a line, and `pre-commit` refuses a staged change that deletes a line or the file, until a verdict in the workspace names the file. An addition can still widen what a fixture accepts without touching an old line; the whole-branch review is there to catch that.

The rule asks for a diagnosis instead of saying "do not change tests" on purpose. A ban gets worked around. A written diagnosis forces the question "which artifact is wrong?" to be answered before the first edit.

## Proof

A claim about the state of the system carries its proof: the command and an excerpt of its output, or the `file:line` that shows it. That covers a check that passes or fails, a failure called pre-existing, the cause of a bug, a gain in time or size, a behavior that works in real use, and a premise handed to the next agent. A failure is pre-existing only when it fails the same way on the target branch, never by comparison with another branch. A hypothesis is fine when it says it is one.

A claim with no proof is written `NOT VERIFIED`, with what would prove it, and a summary never rounds it up to a pass. A proof names the revision it ran on: a result from an earlier commit is reported with that commit.

## Agent artifacts are not versioned

The workspace (`workspace` in `.rastro/config.yml`, `.agent/` by default) is a gitignored working directory. The materialized design doc, the plan, the reconciliation and the execution ledger live there and never enter the repository. The repository's docs hold only what outlives the history: ADRs, patterns and golden paths.

What has to last goes in the PR description: divergences from the design doc, closed decisions, agent rulings, and the plan in a `<details>` block. Never cite a workspace path in the PR description or in the tracker: it is a dead link the next day.
<!-- rastro:end -->
