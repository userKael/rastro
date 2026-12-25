# Changelog

## Unreleased

- Behavior change: the reconciliation gate is written for the person who decides. It groups the items by what the person does (decide, confirm a fact, let the easy ones go together, act), shows the alternatives and what going back costs, and leaves the technical names to one last line, `To go deeper`. The number of an item is the number of its `D-n`.
- Behavior change: a bare "ok" to that gate closes only the two-way decisions. What is still open is shown once more, and each item gets its own answer. The agent then says in one line what it recorded.
- Each `D-n` of a reconciliation opens with `In short:` and `Why it matters:`, and declares its `Kind:`: `decision`, `fact` or `action`. A fact closes with the information, never with an approval, and stops a continuous run. A reconciliation written before these fields stays valid.
- Behavior change: `deliver` no longer asks whether the context is right. It checks the fields itself, prints one line and goes on. It asks only when a field is missing, two sources disagree, or the branch is pushed and its PR is not known.
- The class, mode and closer of a gate are for the agents and are no longer printed to the person.
- An identifier never stands alone: its first mention carries its meaning.
- The real verification of a task says what it must show, by what the task changes: `data` runs over data from before the change, a `bug` fails before the fix and passes after it, a `contract` handles a real sample from the other side, `background` work runs on the real piece and its effect is read where it lands. A command that passed without showing that is `NOT VERIFIED`.
- Installed projects get the new AGENTS.md block when `setup` runs again.

## 0.4.0

Fewer questions that return their default, and a verify trigger that no longer fails in silence.

- Behavior change: a glob that ends in `/` in `verify.integration_when` and `verify.source_globs` covers everything under the folder, as it already did in `conventions.forbidden_paths`. Before, such a pattern matched nothing and `verify.integration` was skipped without a word. A project that uses one will run its integration command more often, and the lint hooks on more files.
- `run-verify` prints one line when it skips `verify.integration`, with the reason: no changed path matches, or `verify.integration_when` is empty.
- Behavior change: no skill asks for the execution mode. A run stops at every gate unless the person asks for a continuous run, in any words. Only a continuous run is recorded in `<workspace>/mode`, and one line says the mode and how to change it. The gates themselves, their modes and who closes them do not change.
- Every PR description opens with the reviewer summary. A human step that blocks the merge is named there, and its table comes next.
- Installed projects get the new `hooks/lib/paths.sh`, `run-verify` and AGENTS.md block when `setup` runs again.

## 0.3.0

Every claim now carries proof, the verify commands declare what they need from the machine, every gate names who closes it and every answer its author, existing tests and golden paths are held by hooks, a too-big story is cut along a SPIDR axis, and work can be split into dependency-aware slices run in parallel. 0.2.0 was published twice with different content; from this release on, a test keeps this changelog and the plugin version in step.

- `conventions.forbidden_paths` supports `!pattern` negation (last match wins). The default is now `[.env*, "!.env.example", "*.bak"]`, so `.env.example` can be committed.
- A test (`tests/version.test.sh`, `scripts/check-version.sh`) fails when the top released heading of this changelog differs from the version in `.claude-plugin/plugin.json`.
- The doctor stays silent when the session directory is not inside a git work tree.
- `breakdown` records a dependency graph for complete delivery slices and previews full cards before publication. Tracker adapters identify cards by a stable marker and report partial steps for recovery.
- `implement` and `deliver` use declared prerequisites to choose branch targets. Independent slices start from the base; a multi-parent slice waits until its prerequisites land. New `implement-multiple` coordinates ready slices in isolated worktrees while keeping human gates with the coordinator.
- `setup` offers card, document and change-request destinations by capability and can draft an optional versioned layout guide for project naming and folders.
- Golden paths keep canonical examples instead of a growing inventory. Optional discovery globs let audit report changed candidate components without editing the golden path for each follower.
- PR descriptions begin with a reviewer summary and actual dependency state.

### Proof and real verification

- Each task of an `implement` plan declares a real verification: a run with the real binary, database, build, screen or CLI, besides its tests. Task 1 is the thin path, end to end through every layer the item crosses. Its result is recorded with the commit it ran on, or as `NOT VERIFIED` with who runs what.
- Proof or `NOT VERIFIED` is doctrine: every claim of state in a report, a handoff, a gate or a PR description carries the command and an excerpt of its output, or the `file:line`. A failure is pre-existing only when proved on the target branch. The AGENTS.md block gains a `## Proof` section.
- New config key `verify.requires`: an inline list of what the verify commands need, as `bin:`, `env:`, `file:` or `tcp:` entries. The doctor reports each missing entry, and `run-verify` stops before any command runs, so CI cannot pass by skipping tests. Nothing is executed to check. `setup` asks for it and proposes entries from the CI workflow.
- A review of the whole branch against its target closes every item in `implement`, inline or with subagents, recorded in the plan with its finding count. The `implement-multiple` coordinator runs a fresh-context one before publication when a worker's is missing or stale, and `deliver` sends a branch without one back to `implement`. A branch started before this change has none: run `implement` again on its item, which resumes the branch and adds the review.

### Design and slicing

- `breakdown` separates the two ways a story fails. Not understood (H5) goes back to the person, as before. Too big is a new size check, cut along a SPIDR axis (Spike, Paths, Interfaces, Data, Rules), with the candidate axes and their anchors shown at the slicing gate. The size signal of `reconcile` now counts as too big, no longer as an H5 failure, and the story rule still reads 5 of 5.
- The size check counts systems and deliverables: more than one of either is too big, except a slice that only adapts the consumer of a contract the item changes. It applies to stories and tasks; for a bug the size signal is a note. Creating an item that fails it is the person's call, recorded in the item's Context.
- `breakdown` recommends that S-01 of a feature be the thin path, end to end with an end-to-end acceptance check; a foundation before it needs a reason at the gate.
- A work item opens with two or three plain lines for people ("As … I want … so that …", or the contract and what happens instead for a bug) above the publication marker and the technical sections, which keep their titles.
- `implement` can stop at an approved skeleton before the task loop: files, signatures and one failing test per scenario, left uncommitted and approved at a decision gate. It is chosen per item, at the plan gate or when starting; no config key turns it on, and a continuous run never chooses it.
- `design-doc` collects three more sources while grounding, and checks them before its gate: a visual source any agent can open, the framework limits on the changed path, and the state of the existing data.
- `reconcile` learns the state of the existing data on the changed path, asking when the domain-state port cannot say, and never assumes an empty store. It warns at its gate when the working tree has uncommitted changes in the declared scope, which the reconciliation ignores.

### Gates with an author, protected tests

- Every gate title declares who closes it, after its mode: `Closes: human.` for a decision or team gate, `Closes: human or coordinator.` for a confirmation gate. A subagent or worker never closes a gate, and delegating a run does not let an agent close a human gate. The skills test refuses a gate without a closer.
- Every recorded answer names its author with `By: human, <name>.` or `By: agent, <role>, <model>.`: the `Decided` lines of a reconciliation, the decisions table of an item, the lines of `rulings.md` and the plan gate. The PR gains a `Decided by` column in closed decisions and a `By` column in agent rulings; an answer without an author is shown as `NOT VERIFIED`, never as the person's.
- Each `D-n` is marked `Way: one-way` (costly to reverse) or `Way: two-way`. Each one-way decision is a row of its own that only the person's answer closes; two-way decisions share one row, and in a continuous run the coordinator closes them as recommended, as their author.
- New config key `verify.test_globs`: the path patterns of test files, fixtures and mocks, with a default that covers common stacks; empty keeps the default. A file that matches and exists on `project.base_branch` changes only after a `VERDICT` block in the item's `rulings.md` names it on its `I will edit:` line. A new test is free, and so is a new case in an existing test file: a change that keeps every existing line, in order, needs no verdict.
- Behavior change: a new Claude Code hook, `protect-tests.sh` (PreToolUse on Write, Edit and MultiEdit), denies an edit that changes or removes a line of an existing test without that verdict (an Edit or MultiEdit is judged by its effect on the file, a Write by whether every current line survives in order), and `pre-commit` refuses a staged change that deletes a line, a binary change, a deletion or a rename of one, for every agent and for people. `deliver` lists each verdict in the PR.
- Behavior change: every change to a golden path file, an extension, a move to an automated check and a maintenance edit included, goes through the golden-path review gate, which the person closes even in a continuous run. `pre-commit` refuses a golden path file until `rulings.md` records the person's answer as `- Golden path \`<path>\` <version>, implement: <answer>. By: human, <name>.` With subagents, the draft stays uncommitted until that gate.
- Installed projects get the new `pre-commit` and `hooks/lib/protect.sh` when `setup` runs again.

## 0.2.0

The harness now grows with the project: golden paths are written from the first instance of a component type, a project can start from an empty directory, and drift is audited over time.

### Golden paths

- `architecture.golden_paths` names one folder (default `docs/golden-paths/`), with one `<type>.md` file per component type. The list form of 0.1.0 is reported by the doctor.
- A type with no golden path is a first instance: `implement` writes golden path 1.0.0 from its code, and the person approves it at a gate.
- `reconcile` classifies each component as follows, extends, contradicts or has no golden path. A contradiction stops at a gate.
- The doctor checks the frontmatter fields, the status and the instances of every golden path.
- A golden path can be verified by review or by an automated check. The doctor reports a check whose command is not on `PATH`.
- Golden paths of a boundary type (`architecture.boundary_types`) need a security section. `design-doc` asks for the threats of each boundary type.

### Execution mode

- Each run starts with a choice: stop at every gate, or continuous. It is never a config key.
- In continuous mode only confirmation gates proceed on their own. Content decisions and design-doc publication always stop, and `deliver` reports every gate that proceeded.

### Starting from an empty directory

- New skill `init`: it interviews the person about the first decisions and drafts them as ADRs for approval. It then runs `setup` with the answers and writes the walking skeleton as the intent of the first item.
- New template for ADRs.

### Stack profile

- New Node.js NestJS TypeScript stack profile, with verification recipes, testing recipes and security questions. `setup` detects NestJS and points to it.

### Drift audit and metrics

- New skill `audit` and the script `hooks/git/audit-drift`, which check the code against the golden paths. The verdicts are ok, review, drift and NOT VERIFIED.
- New CI templates to run the audit on a schedule.
- Lint verdicts are recorded and reported as first-pass and self-heal rates.
- Each plan task gets a footprint and a tier, with calibration guidance.

### Agents other than Claude Code

- `hooks/agents/adapt.sh` translates Codex CLI and Cursor hook payloads onto the same hook scripts Claude Code runs.
- `scripts/install-agent.sh` installs the skills and the hooks into a project for Codex CLI or Cursor.
- Both are covered by tests of the shim and the installer only. Runs in the agents themselves are not tested yet (see Agent support in the README).

### Adapters

- New tracker adapter `github-projects`: GitHub issues with sub-issues, mirrored into a GitHub Project's Status field.
- New docs adapter `claude-docs`, for design docs kept in Claude Docs.
- Neither has been run against the live tools yet. Their commands are marked NOT VERIFIED.

## 0.1.0

First release: seven skills, adapters for trackers, docs tools and code hosts, templates, and bash hooks in three layers (git, CI and Claude Code).
