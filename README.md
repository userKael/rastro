# rastro

A development workflow for coding agents, packaged as a Claude Code plugin: skills, adapters, templates and bash hooks. The aim is that two people with the same request walk the same path and leave the same trail. *Rastro* is Portuguese for trail.

## What rastro is

rastro is ten skills that take a project from an empty directory, and a change from an unshaped request, to an open pull request, and the files they share.

| Skill | Takes | Produces |
|---|---|---|
| `init` | an empty directory, or a repository with no source code | ADRs in `docs/adr/`, the setup, and the walking skeleton as the first intent |
| `setup` | your repository | `.rastro/config.yml`, a block in `AGENTS.md`, git hooks |
| `design-doc` | a request with no shape, an ADR, a requirements document | a design doc published for the team to discuss |
| `breakdown` | a design doc, a bug or a well-formed request | work items, with the reconciliation in the top item |
| `reconcile` | an intent file and a scope | `reconciliation.md`, with `file:line` evidence |
| `domain-context` | a domain question | the real state of the domain: schema, rules, constraints |
| `implement` | a work item id | a branch with verified commits |
| `implement-multiple` | several published, ready slices | coordinated worktrees and a delivery report |
| `deliver` | that branch | a PR that is open and linked to its item |
| `audit` | the golden paths and the code | a drift report in the workspace, compared with the previous one |

The skills never name a tool. A skill reads `.rastro/config.yml`, finds the adapter for the tool you declared, and asks the adapter how to do each step. The adapters are markdown files, so you can read them, change them or replace them.

What ships in the repository:

| Directory | Holds |
|---|---|
| `skills/` | the ten skills |
| `adapters/` | one markdown file per tool, grouped by port, and the contract they follow |
| `templates/` | the config, the `AGENTS.md` block, the ADR, the work item, the design doc, the plan, the PR description, the reconciliation file, the golden path, the layout guide, the stack detection, `CALIBRATION.md`, the marker list, CI files |
| `hooks/` | the git hooks, the Claude Code hooks and the shim for Codex CLI and Cursor (not tested) |
| `profiles/` | `examples/`: an example architecture profile and an example set of writing rules. `stacks/`: stack profiles, which teach how to verify in a stack and impose no pattern |
| `scripts/` | the agent installer and the checks the repository runs on itself |

rastro does not ship an automated review engine. It defines the format of a review rule, and the `none` review adapter. It does not measure the impact of a change across repositories.

Status: version 0.4.0. The tool commands in the shipped adapters were not verified against live tools. Agents other than Claude Code are untested (see Agent support).

## The flow

A repository with no source code yet starts with `rastro:init`. It interviews you about the first decisions, drafts them as ADRs for you to approve, runs `setup` with your answers, and writes the walking skeleton, one entry point end to end with the verify commands green, as the intent of the first item. The skeleton then goes through the stages below like any change, and each component type it creates writes its first golden path from its code.

Five stages, in this order:

1. `design-doc`, when the request has no shape yet.
2. `breakdown`, which turns an intent into work items.
3. `implement`, which turns one item into a branch with verified commits.
4. `deliver`, which opens the PR and links it to the item.
5. Review of the open PR: automatic when `review.kind` is not `none`, human always.

`reconcile` and `domain-context` run inside the stages. `breakdown` and `implement` call `reconcile`, which compares the intent with the code in both directions: what the intent says that the code contradicts, and what the code does that the intent ignores. It calls `domain-context` to read the real schema. Zero findings in the second direction is treated as suspect, not as success. The exception is a repository with no source code yet: there the second direction is empty by construction, and the gate says so.

`breakdown` records each delivery under `## Delivery dependencies`, with a stable slice key, acceptance check, prerequisites and branch target. Independent slices target the project base. A slice that needs one other branch can stack on it; a slice that needs several predecessors waits for them to land on the base. The complete item bodies are previewed before publication. The tracker adapter records each published card and pending step so a partial publication can resume without creating duplicate cards. `implement-multiple` optionally coordinates ready slices in separate worktrees, keeps human gates in the coordinating session and reports each branch and blocker. A single item still uses `implement`.

No skill drives the flow. The position follows from the artifacts: read the tracker and git, and the next step is in this table. `setup` writes the table into your `AGENTS.md`, with "item" worded for your tracker.

| What you observe | Next step |
|---|---|
| No source code yet, and no item for the walking skeleton | `rastro:init` (not the built-in `/init`) |
| No work item exists | `breakdown` |
| An item exists, without `## Reconciliation` | `implement`, which calls `reconcile` |
| An item with `## Reconciliation`, no branch | `implement` |
| A branch with verified commits, no PR | `deliver` |
| A PR is open | review |

Every skill stops at a gate before the step that is hard to undo, and a gate stops by default: no skill moves to the next stage without an explicit choice. A gate asks for something only a person can give. What the agent can find out alone is a check, and it asks nothing unless the answer turns out to depend on you. A gate has three parts.

1. A title that is the question: `Gate — PR #12 open: stop or continue to W-14?`.
2. A two-column state table.
3. The decision. A fork between two to four paths goes through the structured question tool when the agent has one. A list of `D-n` or `DT-nn` items that each need an answer goes in a table, one item per row, except at the reconciliation gate. Where there is no question tool, the gate ends the turn with the question. A subagent never asks the human.

In the skill, the title line also says who closes the gate. You see the question; that part is for the agents. A gate whose answer changes the content, or belongs to the team, says `Closes: human.`: only the person answers it, and delegating the run does not change that. A gate that confirms what the agent prepared says `Closes: human or coordinator.`. A subagent or a worker never closes a gate. Every recorded answer names its author, `By: human, <name>.` or `By: agent, <role>, <model>.`, and the PR shows who took each decision.

Each `D-n` of a reconciliation is one-way, costly to reverse (a published contract, persisted data, a migration, a golden path), or two-way, cheap to reverse. The reconciliation gate groups them by what you do, in plain words: decide what is hard to undo, confirm a fact only you know, let the easy ones go together, and take the actions the agent cannot run. A bare "ok" closes only the easy ones, and each of the others gets its own answer. The last line says where the technical detail is and which `D-n` each item is.

Every run stops at every gate, the default, unless you ask for a continuous run in your own words; no skill asks. In a continuous run, a gate that only confirms what the agent prepared takes the recommended option, and the PR lists it among the agent's rulings. So do two-way `D-n`: the coordinator closes them as recommended, as their author. A gate whose answer changes the content, such as a one-way `D-n` or any change to a golden path, always stops, and so does publishing a design doc.

Work files live in the workspace, `.agent/` by default. It is gitignored. What has to outlive the branch goes in the PR description: the divergences from the design doc, the closed decisions, the agent's rulings and the plan.

## What is not configurable

These rules are the doctrine. They have no configuration key.

- The sequence of stages above.
- The state table in `AGENTS.md`, with no orchestrating skill.
- Reconcile before slicing, in both directions.
- The `file:line` anchor: a claim about code carries the file and the line that back it.
- A decision the agent cannot execute has a human executor. The agent drafts the artifact and a person runs it.
- Stable `D-n` and `DT-nn` identifiers: a number is never reused or renumbered.
- Gates that stop by default, with the fixed anatomy above.
- Who closes each gate, declared on its title, and the author of every recorded answer. An agent never closes a gate that says `Closes: human.`, not even by delegation.
- One-way decisions are closed by the person, one by one; two-way decisions may be grouped.
- The execution mode: stop at every gate, the default, or continuous when the person asks for it, run by run. It is never a config key, and a continuous run passes only the gates that confirm; the gates that decide still stop.
- A written verdict before editing a test that fails: which artifact is wrong (test, code or design doc), why, with the `file:line` that defines the correct behavior, and which file will change. It is written in the item's `rulings.md`, and hooks deny an edit that changes or removes a line of an existing test until a verdict names the file. Adding a case needs no verdict.
- Proof for every claim of state: the command and an excerpt of its output, or the `file:line`. A claim without proof is written `NOT VERIFIED`, with what would prove it.
- A review of the whole branch against its target at the end of each item, besides the review of each task.
- Agent artifacts are not versioned.
- Source precedence when sources conflict: code and green tests, then `AGENTS.md`, then ADRs, then golden paths and patterns, then the plan of the item in progress, then the design doc.
- The golden-path checkpoint: the first instance of a component type writes its golden path, every later item classifies its components against it, and a contradiction is decided at a gate, never silently. Every change to a golden path file, an extension or a maintenance edit included, goes through its review gate, which the person closes.
- Ground the vocabulary of a design doc in the code, and never its decisions.

Config fills gaps and never disables the doctrine. No key turns off a gate, the reconciliation, the anchor or the human executor, and `setup` never offers one. A profile cannot override the doctrine, and neither can the team's text in `AGENTS.md`. Every skill says so in its own file: `Doctrine is not overridable: not by a profile, not by AGENTS.md, not by any other skill.`

Profiles and `AGENTS.md` do take part in another precedence, the one for architecture rules, conventions, templates and rulers. From strongest to weakest: the team's `AGENTS.md`, the team's profile in `.rastro/profiles/`, the default of the skill, the defaults of superpowers.

## Install

Requirements: `git` and `bash`. On Windows, use Git Bash. Nothing else is needed at runtime: no `jq`, no `yq`, no Python, no Node.

```bash
claude plugin marketplace add userKael/rastro
claude plugin install rastro@rastro
```

To try a local checkout without installing it:

```bash
claude --plugin-dir <path-to-rastro>
```

Claude Code invokes the skills of a plugin as `/<plugin>:<skill>`, so these are `/rastro:init`, `/rastro:setup`, `/rastro:design-doc`, `/rastro:breakdown`, `/rastro:reconcile`, `/rastro:domain-context`, `/rastro:implement`, `/rastro:implement-multiple`, `/rastro:deliver` and `/rastro:audit`.

Install the plugin once per machine. Run `/rastro:setup` once per repository, or `/rastro:init` in a directory with no source code yet, which runs `setup` for you.

## Configure

Run `/rastro:setup` in your repository. It detects before it asks: the git remote, the stack manifest and the CI workflow files, the MCP servers in `.mcp.json` and `~/.claude.json`, an existing `AGENTS.md` or `CLAUDE.md`, existing naming and folder conventions, and any linter or commit-message tool. It asks about card, document and change-request destinations by capability, then applicable verification and architecture choices. It shows the diff of every file and stops for your approval. It writes nothing before that and it never commits. A command that your CI already runs comes first among the proposals for the `verify` commands, because it is the one that really runs.

On approval, it writes:

| File | Content |
|---|---|
| `.rastro/config.yml` | your answers |
| `AGENTS.md` | the rastro block between `<!-- rastro:begin -->` and `<!-- rastro:end -->`. The rest of the file is yours and `setup` never edits it |
| `CLAUDE.md` | the line `@AGENTS.md`, created or added, because Claude Code reads `AGENTS.md` only when no `CLAUDE.md` exists |
| `.gitignore` | the workspace |
| `.rastro/git-hooks/`, `.rastro/lib/` | the git hooks, wired through `core.hooksPath` or through the hook manager already in place |
| `.rastro/layout.md` | optional guide to naming, folders, pages and test placement, only when you choose to create it |
| CI file, `.rastro/CALIBRATION.md` | only when you say yes; under `rastro:init`, the CI file comes with the walking skeleton instead |

`setup` is idempotent: a second run with the same answers changes nothing. `/rastro:setup --doctor` prints the health of the installation and writes nothing.

The shortest valid config:

```yaml
project:
  name: bookstore
  languages:
    human: en

tracker:
  kind: local
  key: W

code_host:
  kind: github

verify:
  unit: npm test
```

Required: `project.name`, `project.languages.human`, `tracker.kind`, `tracker.key` unless the kind is `none`, `code_host.kind`, and at least one `verify` command. `templates/config.yml` lists every key with its default and a comment. A key left out takes that default, so the config above still refuses `.env*`, `*.bak` and `.agent/` at commit time, and still validates the PR title as with `squash`. An explicit empty list, `[]`, stays empty. Lists are written inline (`[a, b]`), because the hooks read nothing else.

`verify.requires` declares what the verify commands need from the machine: `bin:ffmpeg`, `env:DATABASE_URL`, `file:.env`, `tcp:localhost:5432`. The doctor reports each missing entry at session start, and `run-verify` stops in CI before any command runs. Neither executes anything to check: a test that skips because a tool is missing, or a red that comes from the environment, would otherwise read as a result about the code.

`verify.test_globs` says which files are tests, fixtures and mocks, in the syntax of `conventions.forbidden_paths`. Left out or empty, it is `[tests, test, __tests__, "*.test.*", "*.spec.*", "*_test.*", "test_*.py"]`, so no value turns the protection off; a list replaces it. A file that matches and exists on `project.base_branch` is an existing test: it changes only after a written verdict names it in `<workspace>/<item id>/rulings.md`, on the `I will edit:` line of the `VERDICT` block. A new test is free to create, and so is a new case in an existing test file: an edit that keeps every existing line passes. Changing or removing an existing line needs the verdict. An added line can still widen a fixture, which is what the whole-branch review is for.

The default `conventions.forbidden_paths` is `[.env*, "!.env.example", "*.bak"]`: it refuses `.env*` but lets `.env.example` through. A pattern that starts with `!` re-allows what an earlier pattern refused, and the last matching pattern wins. Quote negations in the inline list.

`tracker.kind` chooses where cards are published. `tracker.site` can select a Jira site when an account has several; `tracker.project` selects a GitHub Project when using that adapter. With no site configured, setup or breakdown resolves the only accessible site or asks when the choice is ambiguous. `conventions.layout` optionally names a tracked, repository-relative guide; setup can draft `.rastro/layout.md` from observed code and `templates/layout-guide.md`. The guide informs design, breakdown and audit without imposing a framework-specific folder tree on other repositories. These keys do not change the per-run gate mode.

### Starting from an empty directory

In an empty directory, or a repository with no source code yet, run `/rastro:init`. It asks one question at a time: the purpose of the project, the stack, the modules ("none yet" is an answer), the component types in `architecture.layers`, which of them cross a trust boundary in `architecture.boundary_types`, the verify commands, the tracker, the docs tool, the code host and the languages. It drafts at most three ADRs (stack, structure, verification) in `docs/adr/`, from `templates/adr.md`, and you confirm, rewrite or drop each one at its gate: an ADR the agent wrote without your decision would be fabricated. It writes nothing before that gate, runs `git init` only after it, when the directory has no repository of its own, or you chose a new one inside another, and never commits. Then it runs `setup` with your answers, and `setup` asks only the rest. Last, it writes the walking skeleton as the intent of the first item: one entry point end to end through the layers you chose, with the verify commands green. Commit the files it lists, then run `/rastro:init` again or `/rastro:breakdown`. `init` writes no golden path: each component type of the skeleton writes its own from its code, as any first instance does.

### Profiles

A profile is a markdown file that replaces a default of one skill. Put it at `.rastro/profiles/<skill>.md`, for example `.rastro/profiles/breakdown.md`. Each skill says, at the step where it uses a ruler or a template, which section of its profile replaces it.

| Skill | What a profile can replace |
|---|---|
| `design-doc` | the section template, the rule for splitting a document |
| `breakdown` | the story and subtask rulers, the format of the subtask summary; a story rule with its own size item replaces the count of systems and deliverables, while a size failure is still cut, never returned |
| `reconcile` | the threshold of the size signal |
| `deliver` | the sections of the PR description |
| every skill | `## Additional checks`: extra checks, each with the step where it runs, what it verifies and whether it is a gate or an observation |

Writing rules go in `.rastro/profiles/writing.md`, and every skill applies them to the text a person reads. `profiles/examples/writing.md` is a starting point. `profiles/examples/architecture-services/` holds an example set of architecture rules in a bookstore domain, and four example golden paths in the format of `templates/golden-path.md`, with gaps for your stack.

A stack profile is reference material for one stack, kept under `profiles/stacks/`. `profiles/stacks/node-nestjs-typescript/` covers Node.js with NestJS and TypeScript. A stack profile teaches how to verify, with recipes for a module boundary check, tests for a module and a path, and security questions per boundary type. It imposes no pattern and ships no golden path. `setup` points to it when it detects the stack; you read it where it is, and take into your own golden paths only what your team adopts.

`setup` does not create `.rastro/profiles/` or `.rastro/adapters/`, because git does not version an empty directory. Create each one when you have a first file for it.

### Rules

The non-negotiable rules of your project live in `AGENTS.md`, in the section `## Non-negotiable rules` of the rastro block. `setup` keeps that section when it runs again. Every rule has an ID and four parts:

```markdown
- **[module-public-api]** A module imports another only through its public API.
  **Symptom:** an import of `<other-module>/internal/...`.
  **Why here:** <the real consequence in your codebase>.
  **Ask the author:** <what the review comment asks for>.
  **Known debt:** <files that already violate the rule; optional>.
```

Skills cite a rule by its ID, never by its position. `deliver` generates its self-check from the list, so no skill copies the text of a rule. Known debt is not precedent: a new file with the same defect is a blocking violation.

### Golden paths

A golden path is how the project builds one type of component: a file in the `architecture.golden_paths` folder, by default `docs/golden-paths/`, in the format of `templates/golden-path.md`. rastro ships none, and `setup` does not create the folder. The first instance of a type writes its golden path in the same change and points to its own code by `file:line`. Later items classify each component against it as `follows`, `extends`, `contradicts` or `no golden path`. `instances` holds a few canonical examples, not an inventory: a component that follows the pattern leaves the golden-path file untouched. A semantic extension or contradiction changes its version and History at the appropriate gate. Every change to a golden path file goes through the golden-path review gate of `implement`, which a person closes, and the `pre-commit` hook refuses the file until the workspace records the person's answer. Optional `discovery` globs identify candidate files for audit. Existing golden paths remain readable without a migration. The doctor reports a canonical example that no longer exists or missing fields.

A check that enforces a golden path exits non-zero when a component breaks it, and prints one line per violation: what is wrong, at its `file:line`; why, by the id of the golden path and the decision it breaks; and how to fix it. `templates/golden-path.md` shows the shape. rastro ships no check: you write it in your stack, name it in `verified_by: "automated: <command>"`, and make `verify.lint` run it, so CI runs it too. A check written against the first example freezes its accidents, so `deliver` suggests one only after a second compatible component is verified from the examples or project conventions: a note at its continuity gate, never a block. The doctor reports a check whose command is not on PATH, and never runs it.

`architecture.boundary_types` lists the component types that cross a trust boundary: an exposed service, an external client, an integration, a queue consumer. It is empty by default. The golden path of a boundary type fills `## Security` with the threats considered, each cited by its item in a public reference such as the OWASP ASVS or the OWASP API Security Top 10, the control for each and how each control is verified; "none identified" is not accepted. Its `## Verification` holds at least one scenario against the real system, without mocks: context, steps, success criteria and what to do when blocked. `design-doc` asks for the threats and `implement` writes both. The doctor reports a boundary type whose `## Security` section is missing, empty or says "none identified", and a boundary type that is not in `architecture.layers`.

In rastro 0.1.0, `architecture.golden_paths` was a list of files. It now names one folder, and the doctor reports the list form.

### Calibration

rastro ships no calibration numbers. Where another workflow would quote a figure, the default rulers say "measure". `.rastro/CALIBRATION.md`, from `templates/CALIBRATION.md`, is where you record your own measurements, each with a date and a source.

### Drift audit

The `audit` skill looks for drift between your golden paths and your code, and writes a report to `<workspace>/audit/<YYYY-MM-DD>.md`. Reports stay in the workspace and are never committed. The mechanical script `.rastro/git-hooks/audit-drift` checks canonical examples against their baseline (the later of the last version change and the commit that listed the example), missing examples, duplicate types, boundary security sections and age under review by `audit.under_review_days`. When a golden path has `discovery` globs, it also reports changed candidate files that are not examples. The skill reads the code to judge whether those candidates follow the pattern and whether a `Revisit if:` condition now holds. It may use the optional layout guide and project conventions to find candidates without globs. Each report is compared with the previous one. Treat a `review` row as a request for judgment; `drift` is reserved for a proven mechanical violation such as a missing canonical example; `NOT VERIFIED` means the check could not be completed, for example with shallow history. `--fail-on-drift` counts only `drift`. An actual contradiction returns to the golden-path gate of `implement`.

The report also prints numbers, cumulative since the log began: first-pass and self-heal of the per-file lint, which the hook records in `<workspace>/metrics/`, and golden paths created, evolved and contradicted, read from git history and the `## History` table of each golden path. `templates/ci/audit-github.yml` and `templates/ci/audit-gitlab-ci.yml` run the script on a schedule; they are optional and you copy one by hand. `.rastro/CALIBRATION.md` also holds the footprint buckets that choose a model for each task of a plan, and the steps of a before/after probe.

## Working without an issue tracker or a docs tool

You need neither. Each row below is a mode that needs no external tool. Together they cover the tracker, the docs tool, the code host, the database connection and superpowers.

| Setting | What the flow does | What you lose |
|---|---|---|
| `tracker: local` | An item is a markdown file in `tracker.local_dir` (default `work/`), with frontmatter and the same sections as a tracker item. There is no status field: the state table reads the branch and the PR | An item exists for other clones only after its PR merges into the base branch |
| `tracker: none` | The item lives in the conversation and in the workspace. The reconciliation goes to the PR description | The same workspace can resume it, but the first durable record outside it is the PR. The state table has no item rows. `setup` says so before it accepts `none` |
| `docs: repo` | `design-doc` creates the branch `docs/design-<slug>` and opens a PR with `docs/design/<slug>.md`. The PR is where the team discusses, and its merge is the approval. The publication gate opens the PR and never merges it | The version is a commit sha, not a counter. With `code_host: none` there is no PR, so there is no place for the discussion |
| `code_host: none` | `deliver` audits the branch and writes the PR description to `<workspace>/<id>/pr-description.md` | A person pushes the branch and opens the PR. There is no URL, no CI state and no automatic link between item and PR |
| `domain_state: none` | `domain-context` reads the migrations and the ORM schema | Every claim about the live database is marked `NOT VERIFIED` |
| superpowers absent | Each skill uses a built-in fallback, listed below | Not measured: how the built-in fallbacks compare with the superpowers skills |

With `tracker: local`, the item enters the base branch like any other change. After the breakdown gate, `breakdown` creates the branch `chore/<id>-<slug>`, commits the item files and opens a PR through the code host. With `code_host: none` it commits on the branch and says that the merge is manual. The link between an item and its PR is the item id in the PR title.

Without superpowers, the skills fall back like this:

| Where | With superpowers | Without |
|---|---|---|
| `implement`, the plan | `writing-plans` | `templates/plan.md` |
| `implement`, the execution | `subagent-driven-development` when the skill's size criteria are met | inline, one task at a time, one commit per task |
| `breakdown`, the bug branch | `systematic-debugging` | a short built-in protocol: reproduce, hypothesis, evidence, root cause with `file:line` |
| `deliver`, opening the PR | `finishing-a-development-branch`; in a continuous run, `deliver` opens the PR through the `code_host` port | straight through the `code_host` port |
| `design-doc`, the craft | a general design-doc skill, when installed | `templates/design-doc.md` |

## Bring your own adapter

Adapters ship for these tools:

| Port | Config key | Shipped adapters |
|---|---|---|
| `tracker` | `tracker.kind` | `jira`, `github`, `github-projects`, `local`, `none` |
| `docs` | `docs.kind` | `notion`, `repo`, `claude-docs` |
| `code-host` | `code_host.kind` | `github`, `gitlab`, `none` |
| `domain-state` | `domain_state.kind` | `db-mcp`, `schema-files`, `none` |
| `review` | `review.kind` | `none` |

The tool commands and tool names in these adapters were not verified against live tools. Check each one once before you rely on it.

If your tool has no adapter, write one. Create `.rastro/adapters/<dir>/<kind>.md`, for example `.rastro/adapters/tracker/linear.md`, then set the port's `kind` to `linear` in `.rastro/config.yml`. The format is the public contract in [`adapters/CONTRACT.md`](adapters/CONTRACT.md): the sections every adapter has, the marker lines that declare its requirements, and the capabilities of each port by name.

A skill looks for the adapter in your repository first, then in rastro. Yours wins, so you can also replace a shipped adapter by writing one with the same `kind`. When neither exists, the skill stops and reports the missing file. It never improvises a capability that no adapter describes. `/rastro:setup --doctor` reports the same condition as `missing adapter <dir>/<kind>`, and it reads the requirements of your adapter like those of a shipped one.

Until your adapter exists, set the port to its tool-free kind: `local` or `none` for the tracker, `repo` for docs, `none` for the code host.

## Hooks in three layers

| Layer | What it does | Applies to |
|---|---|---|
| 1. Git hooks | `pre-commit` refuses a staged file that matches `conventions.forbidden_paths`. It also refuses a change to an existing test (a file that matches `verify.test_globs` and is on `project.base_branch`) that deletes a line or the file and that no verdict in the workspace names, and a change to a golden path whose review gate the person has not closed. `commit-msg` validates the message against `conventions.commit`. It requires the `[id]` only when the branch name carries an id, and a design doc branch does not | Any agent, and people |
| 2. CI | `check-changed-paths` fails when a forbidden path is in the change set. `check-pr-title` validates the PR title as a commit message when `code_host.merge` is `squash`. `check-commits` validates the message of every commit of the branch when it is not. `run-verify` runs the `verify.*` commands, and fails when none is configured or when an entry of `verify.requires` is missing. Templates ship for GitHub and GitLab in `templates/ci/`, and `setup` offers to write one | Any agent, and people |
| 3. Agent harness | `guard-git.sh` denies `git add -A`, `git add .`, `git add --all`, `git commit -a` and `--no-verify`, also behind `git -C <dir>`. It also denies any `core.hooksPath` other than `.rastro/git-hooks`, set with `git config` or `git -c`. Before an edit that changes or removes a line of an existing test, `protect-tests.sh` denies it until a verdict in the workspace names the file, and says what to write; an edit that only adds lines passes. After each file edit, the hook runs `verify.lint_file` on that file, and tells the agent when the linter is missing. It also records each lint verdict in the workspace, for the audit's metrics. When the agent tries to stop, the hook lints the changed files that match `verify.source_globs` and blocks while the result is red, and lists the `verify.typecheck`, `verify.unit` and `verify.integration` commands that still need to run. At session start, the hook runs the doctor | Claude Code; Codex CLI and Cursor through `scripts/install-agent.sh`, not tested (see Agent support) |

Five limits:

- With `code_host.merge` set to `squash`, the default, CI validates the PR title, because the title becomes the commit on the base branch. The individual commit messages are then checked by the local `commit-msg` hook, not by CI, because they never reach the base branch. With any other merge mode, `check-commits` validates every commit message of the branch in CI, so a commit made in a clone without the hook is caught there.
- Layer 3 starts once `setup` has written `.rastro/config.yml`. Until then, `guard-git.sh` and the lint hooks exit without checking anything, and the doctor says to run `setup`, or `rastro:init` in a directory with no source code. Installing the plugin is not enough.
- Git has no hook for `git add`, so only layer 3 denies the wildcard forms. A file that a wildcard drags in is still refused by layer 1.
- `guard-git.sh` reads the command text of each shell call. It is a guard against slips, not a sandbox: a command that a script assembles at run time is not seen.
- The protected-test hook runs before an edit in Claude Code only. Codex CLI and Cursor (not tested) meet the same rule at commit time, through `pre-commit`, and so do people. CI does not check verdicts or golden-path answers, because they live in the workspace, which is never committed; the PR description shows them instead.

The git hooks, the CI scripts and the Claude Code hooks need bash and git, and no other dependency. On Windows they run in Git Bash. The doctor never blocks a session. It reports each problem, and it says so when it could not check something instead of reporting a pass.

`setup` installs the git hooks by copying them to `.rastro/git-hooks/` and setting `core.hooksPath`. Git keeps that setting in the local configuration, which is not versioned, so each clone runs `git config core.hooksPath .rastro/git-hooks` once. When a hook manager is already in place, `setup` appends a call to its `pre-commit` and `commit-msg` hooks instead.

## Agent support

Claude Code is the reference. The plugin, the `/rastro:<skill>` commands and layer 3 of the hooks were built for it. Layers 1 and 2 work with any agent and for people. Codex CLI and Cursor get the skills and the layer 3 hooks through an installer.

Codex CLI and Cursor: compatible by design, verified only by the tests of the shim that translates their hook protocol. The flow has not been run end to end in Codex CLI or Cursor yet; that run is a human acceptance step, and until it happens treat the support below as not tested.

Other agents that read AGENTS.md and SKILL.md: compatible by design, not tested.

What works per agent:

| What | Claude Code | Codex CLI (not tested) | Cursor (not tested) | How it is wired |
|---|---|---|---|---|
| Skills | yes | yes | yes | Claude Code: the plugin. Codex CLI and Cursor: `.agents/skills/` in the project |
| Git hooks and CI (layers 1 and 2) | yes | yes | yes | `.rastro/git-hooks/` and the CI scripts, no agent involved |
| Agent hooks (layer 3): git guard, lint per edited file, check on stop, doctor at session start | yes | yes | yes | Claude Code: the plugin's `hooks/hooks.json`. Codex CLI: `.codex/hooks.json`. Cursor: `.cursor/hooks.json` |

To install rastro for one agent in one project:

```
bash scripts/install-agent.sh codex <project dir>
bash scripts/install-agent.sh cursor <project dir>
bash scripts/install-agent.sh --link codex <project dir>
```

`--link` works only as the first argument.

The script copies each skill to `<project dir>/.agents/skills/<skill>/` (`--link` makes symlinks instead) and writes the hook file for that agent, pointing at `hooks/agents/adapt.sh`, a shim that translates the agent's hook protocol to the Claude Code hooks, so the hook logic exists once. It is safe to run again: it records the skills it installed in `.agents/skills/.rastro-installed` and replaces only those (and symlinks), so a skill of your own with the same name, such as `setup`, is left alone, named on stderr, and the script exits with 3. It refuses, with exit 2, a skills folder that resolves into the rastro directory. It never merges or overwrites an existing hook file that differs, an older rastro one included: it prints the block to merge by hand and exits with 3.

Then export the path of the rastro directory in the shell that starts the agent:

```
export RASTRO_ROOT=<path to the rastro directory>
```

The skills cite their files as `${CLAUDE_PLUGIN_ROOT}/...`, which Claude Code replaces by itself. Another agent reads the same directory from `RASTRO_ROOT`. Run `setup` for the repository as usual.

Two warnings. Codex runs a project hook only after you trust the `.codex/` layer of the project and review the hooks in `/hooks`; until then they do not run. And the hook file holds an absolute path to the rastro directory on your machine, so do not commit it: run the installer again in each clone.

What does not port:

- The structured question tool. Without it, a gate ends the turn with the question, and the answer comes in the next message.
- The plugin and its `/rastro:<skill>` commands. An agent invokes a skill by its own mechanism, for example `$<skill>` or `/skills` in Codex CLI.
- Layer 3 messages that need the agent to read a hook's output. NOT VERIFIED in Cursor: whether the agent sees the lint failure of `afterFileEdit`, and the informational stop message, which the shim drops. NOT VERIFIED in Codex CLI: whether the `systemMessage` of the stop hook is accepted, and whether `timeout` is read from `.codex/hooks.json`. NOT VERIFIED in Cursor: whether `.agents/skills/` accepts symlinks, so `--link` is for Codex CLI.
- `PowerShell` tool calls: the Codex matcher for the git guard covers `Bash` only.
- NOT VERIFIED on Windows: whether Codex CLI and Cursor run `bash` as Git Bash, and accept the `/c/...` path form the installer writes into the hook file.
- NOT VERIFIED in Codex CLI: whether the Stop payload carries `stop_hook_active`, and whether exit 2 on Stop continues the turn. If it does not, a red lint the agent cannot fix could block every stop.
- NOT VERIFIED in Cursor: whether its payloads carry `session_id`. Without it, the lint metrics for Cursor are recorded under the session `-`.

## License

MIT. See [LICENSE](LICENSE).
