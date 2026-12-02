---
name: setup
description: Installs or updates rastro in a repository. It detects the git remote, the stack, the MCP servers and the existing agent instruction files, asks only what it could not detect, one question at a time, shows the full diff and stops for approval, then writes .rastro/config.yml, the rastro block of AGENTS.md, the AGENTS.md import in CLAUDE.md, the workspace entry in .gitignore and the git hooks. Running it again with the same answers changes nothing. "setup --doctor" reports the health of an installation. Use when adopting rastro, when changing the tracker, docs tool or code host, after upgrading rastro, or to check an installation. Do NOT use to start work on a request (design-doc, breakdown or implement), or to write the team's rules, profiles or adapters. In a directory with no source code yet, init runs first and calls setup with its answers.
---

# setup

**Input:** the adopter's repository, at its root. With `--doctor`, the installation to check.

**Output:** after approval, these files in the repository:

- `.rastro/config.yml`
- `AGENTS.md`, with the rastro block between `<!-- rastro:begin -->` and `<!-- rastro:end -->`
- `CLAUDE.md`, holding the line `@AGENTS.md`
- `.gitignore`, ignoring the workspace
- `.rastro/git-hooks/` and `.rastro/lib/`, with the git hooks wired through `core.hooksPath` or through the hook manager already in place
- optionally, the CI file, `.rastro/CALIBRATION.md`, and a versioned layout guide

With `--doctor`, the output is the doctor's report, verbatim.

## Requirements

- `git` and `bash`. Setup calls no port capability. It reads the `## Detection` section of the adapters to propose values.
- Framework files: `${CLAUDE_PLUGIN_ROOT}/templates/config.yml`, `${CLAUDE_PLUGIN_ROOT}/templates/agents-md-block.md`, `${CLAUDE_PLUGIN_ROOT}/templates/stack-detection.md`, `${CLAUDE_PLUGIN_ROOT}/templates/layout-guide.md`, `${CLAUDE_PLUGIN_ROOT}/templates/ci/`, `${CLAUDE_PLUGIN_ROOT}/templates/CALIBRATION.md`, the hooks under `${CLAUDE_PLUGIN_ROOT}/hooks/git/` and `${CLAUDE_PLUGIN_ROOT}/hooks/lib/`, the doctor at `${CLAUDE_PLUGIN_ROOT}/hooks/claude/doctor.sh`, and the adapters under `${CLAUDE_PLUGIN_ROOT}/adapters/`.
- Adapter contract: `${CLAUDE_PLUGIN_ROOT}/adapters/CONTRACT.md`, for a tool that has no shipped adapter.
- Writing rules, optional: when `.rastro/profiles/writing.md` exists, apply it to the questions, the gate and the closing report.

## Precedence

Setup writes configuration. It does not decide doctrine.

Doctrine is not overridable: not by a profile, not by AGENTS.md, not by any other skill. No key of `.rastro/config.yml` turns off a gate, the reconciliation, the `file:line` anchor or the human executor, and no key sets the execution mode, which the person chooses at the start of each run. Setup never offers such a key and never writes one.

The text of `AGENTS.md` outside the markers belongs to the team. Setup never edits it.

## Inviolable rules

1. Detect before asking. A value that a file, the remote or the MCP configuration can answer is proposed, never asked from scratch.
2. One question at a time.
3. Write nothing before the gate. Every file and every git setting appears in the diff first.
4. Never touch `AGENTS.md` outside `<!-- rastro:begin -->` and `<!-- rastro:end -->`.
5. Refuse a `tracker.local_dir` inside the workspace. Work items must be versioned, and the workspace is gitignored.
6. Never create an empty `.rastro/profiles/` or `.rastro/adapters/`. Git does not version an empty directory, so the directory would vanish on the next clone. Say where each one goes instead.
7. Setup is idempotent. A second run with the same answers changes no file.
8. Never commit and never push. Setup leaves the files for the human to commit.

## Step 0 — Mode

With `--doctor`, run from the repository root:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/hooks/claude/doctor.sh"
```

Show its output verbatim. Do not summarize it, rank it or soften it, and never call an installation fine when the output lists a problem or says it could not check something. Then stop: `--doctor` writes nothing.

Without `--doctor`, check whether `.rastro/config.yml` exists.

When it does not, and `init` did not invoke this skill, check that the directory has source code, as rule 1 of `${CLAUDE_PLUGIN_ROOT}/skills/init/SKILL.md` defines it. In a directory with no source code, run `rastro:init` instead, and stop: `init` interviews first and calls this skill with its answers.

When `.rastro/config.yml` exists, this is a re-run: its values count as answered, and the steps below ask only what is missing or what the human asked to change.

When `init` invokes this skill, the answers it hands over count as answered, as the values of an existing config do on a re-run, and Step 2 asks only what is still open. In a repository with no source code, Step 1 finds no manifest and no CI workflow to propose from: that is expected, not a gap to report.

## Step 1 — Detect

Detect before asking. Run every detection below, then print one report: a two-column table of what was found, with no decision in it.

- **Adapters.** List the adapter files of each port, in `.rastro/adapters/<dir>/` first and then in `${CLAUDE_PLUGIN_ROOT}/adapters/<dir>/`, for `tracker`, `docs`, `code-host`, `domain-state` and `review`. An adopter file overrides a shipped file of the same kind. Read the `## Detection` section of each, and check each signal against the repository. A signal proposes a kind; it never selects one.
- **Git remote.** Run `git remote -v` and check each URL against the remote signals of the code-host and tracker adapters.
- **Base branch.** `git symbolic-ref --short refs/remotes/origin/HEAD` proposes `project.base_branch`, without the remote prefix. Without `origin/HEAD` (a repository with no remote, or one that was never fetched), `git symbolic-ref --short HEAD` proposes the current branch instead. The proposal shows in the gate diff like any other value, so a branch that is not the base branch is corrected there, and the template default `main` never lands unseen.
- **Stack.** Read the CI workflow files and the manifests as `${CLAUDE_PLUGIN_ROOT}/templates/stack-detection.md` describes, and take its proposals for the verify commands, `verify.lint_file` and `verify.source_globs`, and note the stack profile when the detection section names one. A command that a CI workflow runs comes first, because it is the one that really runs. When neither gives a proposal, the key stays empty: a command that cannot fail reports success without checking anything.
- **MCP servers.** Take only the server names from `.mcp.json` and `~/.claude.json`: the keys of their `mcpServers` objects. Never print `~/.claude.json` and never read it whole: it may hold tokens. Check each MCP signal of the adapters with a command that prints nothing but the result, such as `grep -qE '"<name>"[[:space:]]*:' ~/.claude.json`. A server that exists only in `~/.claude.json` is personal: other clones do not have it. Say so. Moving it to `.mcp.json` is a decision for whoever manages the credentials, not for setup.
- **Instruction files.** Whether `AGENTS.md` exists, and whether it already has the rastro markers. Whether `CLAUDE.md` exists, and whether it has the line `@AGENTS.md`. An `AGENTS.md` with one marker and not the other is broken: stop and report it, and do not guess where the block ends.
- **Existing linters.** A lint configuration feeds the stack proposals. A commit-message linter configuration runs next to the rastro `commit-msg` hook, so both validate every commit: report it, because two different formats reject every commit.
- **Hooks.** The value of `git config --local --get core.hooksPath`. Then the directory that `git rev-parse --git-path hooks` prints, never an assumed `.git/hooks`, and any active hook in it that is not a `.sample` file. That command honors a `core.hooksPath` set at any level.
- **PR template.** The default template path the code-host adapter names, and any tracked file whose name matches `pull_request_template` in any case, as `git ls-files` lists them. A file found proposes `code_host.template`.
- **superpowers.** Whether the superpowers skills are installed, as the doctor checks. Without them, every skill uses its built-in fallback, and the report says so.
- **Project name and modules.** The manifest or the directory name proposes `project.name`. The top-level source directories propose `architecture.modules`.
- **Design document destination.** Read any existing config or tracked project instruction that names it. A directory of design documents or a documented parent page proposes `docs.location`.
- **Layout.** Read the configured guide (`conventions.layout`) when set. Otherwise inspect tracked files and repository instructions for naming, feature and module folders, routes or screens, test placement, and documentation pages or indexes. Record representative examples by `file:line` and flag competing conventions. Propose an existing tracked guide when one already covers these decisions. When there is none, offer a versioned guide based on the observed examples. Use the repository's terms and paths.

## Step 2 — Ask

One question at a time. Each question names the detected value, when there is one, as the recommended answer. Ask with the structured question tool, recommended option first. Without that tool, end the turn with the question.

A detected value the human has no reason to doubt is not asked: it shows in the diff, where the human can still correct it. Collect card, document and change-request destinations first. Then open only the applicable verification, architecture and optional topics. Existing config and answers from `init` remain valid. Ask, in this order, only what is still open:

1. Start with where cards should live. Show each detected or tool-free option's destination, hierarchy, recovery support and visibility from the adapter's `publication` capability. An older custom adapter without that capability can still be selected for manual publication. Offer versioned repo cards (`tracker.kind` set to `local`) for a workflow backed by Git alone, workspace cards (`none`) for session-local work, and any available shared issue tracker or board for collaborators. Repo cards also support teams through review and merge. Prefer an existing configured tracker, an evidenced shared tracker, or the versioned repo cards in that order. Each capability is chosen independently.
2. `tracker.key`, unless the kind is `none`. Propose `W` for `local`. When the tracker adapter fixes the key, propose that key: `GH` for the shipped adapter whose item ids are `GH-<n>`. Read the key from the adapter file, never from memory.
3. The destination keys the tracker adapter names in `## Requirements`. Read them from the adapter file, never from memory. When the adapter names a project number and a project owner (`tracker.project` and `tracker.project_owner`), ask `tracker.project` with no value proposed, because the person types the number, then `tracker.project_owner` with an empty value proposed, which means the owner of the repository. The shipped adapter that mirrors item status in a project board is the one that names them. When a site selector is available, offer to set `tracker.site` or let breakdown resolve it from the account before publication.
4. `tracker.local_dir`, only for `local`, with `work/` proposed.
5. Choose the design document destination. Propose `docs.kind` set to `repo` with the existing design folder or `docs/design/` when there is no configured destination. Ask `docs.location` when the chosen adapter still needs a folder, parent page or database.
6. Choose how to open change requests. Offer the detected `code_host.kind` or `none` for local delivery. For a code host, ask `code_host.merge`, with `squash` proposed, then `code_host.template` when Step 1 found a PR template. With repo cards and no code host, explain that publication leaves an item branch for a manual merge.
7. `domain_state.kind`: `none`, `schema-files` with `domain_state.schema_files`, or `db-mcp` with `domain_state.server` among the detected MCP servers.
8. `project.languages.human`.
9. The verify commands the stack did not propose, then `verify.integration` and `verify.integration_when`, which have no portable proposal. Then `verify.requires`: what those commands need from the machine, proposed from the CI workflow as `${CLAUDE_PLUGIN_ROOT}/templates/stack-detection.md` describes. Empty is an answer.
10. `architecture.modules`, confirming the proposal.
11. `architecture.layers`, one question, with nothing proposed: the component types, in the order a request crosses them. Golden-path types are layers, so this answer names the types the golden paths are written for. Empty is an answer. No anticipated architecture is proposed: proposing nothing is the point.
12. `architecture.boundary_types`, one question, with nothing proposed: the layers that cross a trust boundary. A name outside the layers is refused, and the question comes back. The security section of a golden path depends on this key. Empty is an answer.
13. `architecture.sensitive_data`: the classes of data never logged and never committed, such as customer addresses.
14. Offer to reference the existing layout guide, create `.rastro/layout.md` using `${CLAUDE_PLUGIN_ROOT}/templates/layout-guide.md`, or defer. Record the selected repository-relative path in `conventions.layout`. When the human asks to change a configured path, offer the same choices again. Ask `docs.public_portal` only when the repository publishes documentation for other teams.
15. Whether to write the CI file from `${CLAUDE_PLUGIN_ROOT}/templates/ci/`. Offer it only when a template exists whose file name starts with `code_host.kind`, and only when its destination does not exist. The first line of the template says where the file goes. Under `init`, never offer it and never write it: the skeleton has no manifest yet, so a CI run would fail on the first change request. The walking skeleton writes the CI file with its own toolchain step.
16. Whether to write `.rastro/CALIBRATION.md` from `${CLAUDE_PLUGIN_ROOT}/templates/CALIBRATION.md`, where the team records its own measurements. Offer it only when that file does not exist.

An optional file whose destination exists can be referenced and is never overwritten. Leave it as it is, and say so at the gate: the team may have filled its toolchain step or recorded its measurements there. When the first line of the CI template says to merge its job into a file that already exists, show the job to merge in the closing report, and never overwrite that file.

Answers that need a check before they are accepted:

- **`tracker.local_dir`.** Refuse a directory equal to the workspace or inside it, and a directory that `git check-ignore -q` reports as ignored. Say why, then ask again: the state table reads items from git, and an unversioned item makes the table lose its source.
- **`tracker: none`.** Before accepting it, say what it loses. The item lives only in the conversation and the workspace. The work cannot be resumed before the PR exists. The reconciliation goes to the PR description. The state table has no item rows. Name `local` as the option that keeps items versioned without a tracker tool.
- **Publication destination.** Resolve the destination from the adapter's requirements, current config and detected repository defaults. Ask only for identifiers still needed. Confirm the site if local evidence gives a choice. Leave an unresolved site selector for the read-only publication preparation. Show each boundary explicitly: repository and Project owner/number for a board, site and project key for a hosted project tracker, relative folder and base branch for repo cards, or workspace folder for session-local cards. Setup reports what it can detect locally. Leave live destination checks to breakdown's publication preparation.
- **`conventions.layout`.** Verify that the chosen path is inside the repository, outside the workspace and unignored. Reference an existing versioned file, or create the chosen path in the setup diff. Preserve the existing guide's wording.
- **A tool with no adapter.** When the answer names a tool that has no adapter file in either location, point to `${CLAUDE_PLUGIN_ROOT}/adapters/CONTRACT.md`. The team writes `.rastro/adapters/<dir>/<kind>.md` from it. Until that file exists, every skill that uses the port stops, and the doctor reports `missing adapter <dir>/<kind>`. Offer the tool-free kind of that port for the meantime: `local` or `none` for the tracker, `repo` for docs, `none` for the code host.

## Step 3 — Compose

Build every file in a temporary directory outside the repository, from `mktemp -d`. Nothing in the repository changes in this step.

### `.rastro/config.yml`

Start from `${CLAUDE_PLUGIN_ROOT}/templates/config.yml`, keeping its comments, and fill in the answers. Lists stay inline, as `[a, b]`: the hooks read nothing else. On a re-run, start from the existing file instead. Change only the keys answered in this run, and add the keys that are new in the template with their defaults. The optional `tracker.site` and `conventions.layout` are empty by default. The existing tracker kind is preserved. When site selection is required, resolve it before publishing. An empty layout path uses existing repository guidance. An existing config on a normal re-run can leave a new guide deferred by default. Also on a re-run, when `architecture.golden_paths` is empty, write the template's default and its new comment: the key changed from a list of files to a folder.

### The AGENTS.md block

Copy `${CLAUDE_PLUGIN_ROOT}/templates/agents-md-block.md` and fill its two placeholders:

- `{{tracker_item}}`: what an item is for the chosen tracker, in the words of its adapter, such as "issue". For `tracker: local`, it is an item file in `tracker.local_dir` on `project.base_branch`.
- `{{state_table_first_row}}`: for any tracker other than `none`, replace that line with the row below, with `<item>` worded like `{{tracker_item}}`.

```
| No <item> exists | `breakdown` |
```

With `tracker: none`, delete the `{{state_table_first_row}}` line and the two rows that contain `{{tracker_item}}`. Delete the lines themselves, so no blank line is left inside the table: after the `init` row, the table goes on at the branch row.

After filling, search the block for `{{`. When any placeholder remains, stop and report it with its line: the template has a placeholder this skill does not fill, and writing it would put a raw placeholder in `AGENTS.md`.

The block never carries an installation path. `AGENTS.md` is versioned and read on other machines, and a path written there is right on one machine only. Claude Code substitutes `${CLAUDE_PLUGIN_ROOT}` by itself. Another agent reads the installation directory from the environment variable `RASTRO_ROOT`, so the closing report tells the human to export it on each machine that runs such an agent.

`## Non-negotiable rules` inside the block belongs to the team. The section runs from its heading to the next `## ` heading inside the block, or to `<!-- rastro:end -->` when no heading follows. On a re-run, when the existing block's `## Non-negotiable rules` section differs from the shipped example, keep that section verbatim. Everything else between the markers is regenerated from the template.

Place the block:

- `AGENTS.md` with the markers: replace everything from `<!-- rastro:begin -->` to `<!-- rastro:end -->`, both included.
- `AGENTS.md` without them: append the block at the end, after a blank line.
- No `AGENTS.md`: create it with the block alone.

### `CLAUDE.md`

When an agent harness finds `CLAUDE.md`, it may read that file instead of `AGENTS.md`. The line `@AGENTS.md` imports the block.

- No `CLAUDE.md`: create it with the single line `@AGENTS.md`.
- `CLAUDE.md` without that line: add it as the first line, and keep the rest as it is.
- `CLAUDE.md` with the line: leave it untouched.

### `.gitignore`

When `git check-ignore -q` says the workspace (`workspace` in the config) is not ignored, add it as one line of `.gitignore`. Create the file when it does not exist. Never add the line twice.

### Git hooks

Copy `${CLAUDE_PLUGIN_ROOT}/hooks/git/*` to `.rastro/git-hooks/` and `${CLAUDE_PLUGIN_ROOT}/hooks/lib/*` to `.rastro/lib/`, replacing what a previous run installed. The files in `.rastro/git-hooks/` are executable. `pre-commit` and `commit-msg` are the git hooks; the other files there are the checks the CI file calls.

Then wire them by the value of `git config --local --get core.hooksPath`:

- Already `.rastro/git-hooks`: nothing to change.
- Pointing to another directory: a hook manager owns the hooks.
  - Resolve the directory from the repository root, `git rev-parse --show-toplevel`. When it resolves outside the repository, stop and report: a hooks directory outside the repository is not versioned with it, and may serve other repositories.
  - Append the line `.rastro/git-hooks/pre-commit "$@"` to its `pre-commit` hook and `.rastro/git-hooks/commit-msg "$@"` to its `commit-msg` hook, only when that hook file is tracked: `git ls-files --error-unmatch <dir>/<hook>` exits 0. Otherwise stop and ask the human where the manager's versioned hook lives. A manager may generate the directory from its own versioned file, and a line appended to a generated or untracked file reaches one clone only.
  - Never append a line that is already there.
- Not set: plan to run `git config core.hooksPath .rastro/git-hooks`. Git keeps that setting in the local configuration, which is not versioned, so each clone runs the command once. When the directory that `git rev-parse --git-path hooks` printed holds active hooks, that setting turns them off: say so at the gate.

### Optional files

- The CI file, when the human said yes and its destination is absent: the template from `${CLAUDE_PLUGIN_ROOT}/templates/ci/` for `code_host.kind`, at the path its first line names. Its toolchain step stays for the team to fill: rastro cannot guess the runtime the verify commands need.
- `.rastro/CALIBRATION.md`, when the human said yes and the file is absent: a copy of `${CLAUDE_PLUGIN_ROOT}/templates/CALIBRATION.md`.
- The layout guide, when selected and its destination is absent: start with the template, fill observed conventions and their anchors, and leave unconfirmed fields open. It is a source for planning and discovery. Keep stack-specific details in the guide and any machine-readable discovery metadata in the artifact that consumes them.
- Nothing else. No empty `.rastro/profiles/` and no empty `.rastro/adapters/`.
- Setup does not create `tracker.local_dir`. The `breakdown` skill creates it with the first item.

## Step 4 — Gate

Show the diff of each file against the repository, with `git diff --no-index` for a changed file and the whole content for a new one. Then show the git setting setup will change, if any.

When nothing differs, say that the installation is current and stop: there is nothing to approve.

**Gate — setup of <project.name>: write these files?** Class: fork. Mode: decision. Closes: human. State:

| | |
|---|---|
| Cards | <tracker kind, destination, hierarchy and recovery support> |
| Layout guide | <repository-relative path or deferred> |
| Docs and code host | `<docs.kind>`; `<code_host.kind>` with `<code_host.merge>` merge |
| Verify | <n> of 4 commands set; per-file lint <set or empty> |
| Git hooks | `core.hooksPath` set, or calls appended to <manager directory> |
| Files | <n> created, <m> changed, <k> unchanged |

Below the table, one line per note that applies:

- With `tracker: none`: what it loses, in one line.
- A kind without an adapter: the skills that use that port stop until `.rastro/adapters/<dir>/<kind>.md` exists.
- With `core.hooksPath` set by this run: each clone runs `git config core.hooksPath .rastro/git-hooks` once.
- Active hooks in the current hooks directory that the new setting turns off.
- An optional file left as it is because it exists, and a CI job to merge by hand.
- A personal MCP server the config relies on, absent from `.mcp.json`.
- Profiles and adapters: create `.rastro/profiles/<skill>.md` or `.rastro/adapters/<dir>/<kind>.md` when the team needs one. The rastro README explains both, and `${CLAUDE_PLUGIN_ROOT}/adapters/CONTRACT.md` gives the adapter format.

Ask with the structured question tool, recommended option first: write the files, change an answer, or stop. Without that tool, end the turn with the question. Write nothing until the human chooses to write.

## Step 5 — Write

After the human chose to write:

1. Copy each composed file into the repository.
2. Make the files in `.rastro/git-hooks/` executable with `chmod +x`.
3. Apply the hook wiring of Step 3: the `git config` command, or the appended lines.
4. Run the doctor as in Step 0, and show its output verbatim.

Then print the closing report:

- The files to commit, each by its explicit path. Hooks are staged with `git add --chmod=+x .rastro/git-hooks/<file>`, so the executable bit survives on systems that do not record it.
- When this run set `core.hooksPath`: each clone runs `git config core.hooksPath .rastro/git-hooks` once.
- When the CI file was written: the team fills in its toolchain step, the `toolchain:` comment in the file, before the first pipeline runs. When the job must be merged by hand: the job, ready to merge.
- When the block is new: the team replaces the example rule in `## Non-negotiable rules` with its own rules, each by ID. Setup keeps that section on every re-run once it differs from the example.
- For an agent other than Claude Code: export `RASTRO_ROOT` with the rastro installation directory on each machine that runs it.
- When the stack detection names a stack profile, point to it in the closing report, by the path the detection gives; the profile is read where it is and never copied. The detection names it as `${CLAUDE_PLUGIN_ROOT}/profiles/stacks/<name>/`, or under `RASTRO_ROOT` for an agent other than Claude Code.
- Every problem the doctor reported, with nothing added and nothing removed.

## Handoff

Run on its own, setup stops after the closing report. The state table in the new block says where work starts: an unshaped request goes to `design-doc`, a shaped one to `breakdown`.

When `init` invoked this skill, return to `init` after the closing report: it writes the walking skeleton, the intent of the first item.

## What this skill does NOT do

| Not this skill | Who does it |
|---|---|
| Write the team's rules, profiles or adapters | the team, from the README and `${CLAUDE_PLUGIN_ROOT}/adapters/CONTRACT.md` |
| Commit or push the files it writes | the human |
| Edit `AGENTS.md` outside the markers | nobody: that text is the team's |
| Fix what the doctor reports | the human, then a re-run of setup |
| Offer a key that turns off a gate, the reconciliation, the anchor or the human executor | nobody: doctrine is not configurable |
| Start work on a request | `design-doc`, `breakdown`, `implement` |
| Start a project in a directory with no source code | `init`, which calls this skill with its answers |
