tests_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$tests_dir/lib/assert.sh"
. "$tests_dir/../hooks/lib/frontmatter.sh"
export LC_ALL=C.UTF-8
root=$(cd "${1:-$tests_dir/..}" && pwd)
tpl="$root/templates"

require_file() {
  [ -f "$tpl/$1" ] && return 0
  _assert_fail "templates/$1 does not exist"
  return 1
}

require_all() {
  local file=$1 needle
  shift
  require_file "$file" || return 0
  for needle in "$@"; do
    grep -qF -e "$needle" "$tpl/$file" ||
      _assert_fail "templates/$file lacks required text" "text: $needle"
  done
}

forbid_all() {
  local file=$1 needle
  shift
  require_file "$file" || return 0
  for needle in "$@"; do
    ! grep -qF -e "$needle" "$tpl/$file" ||
      _assert_fail "templates/$file contains forbidden text" "text: $needle"
  done
}

section() {
  awk -v heading="## $2" '
    $0 == heading { on = 1; next }
    /^## / { on = 0 }
    on
  ' "$tpl/$1"
}

test_golden_path() {
  local key
  require_all golden-path.md \
    'version: 1.0.0' 'status: current' 'verified_by: review' 'instances: [' 'origin:' \
    'superseded_by' 'under-review' 'retired' 'origin: <item id>, <branch>, <YYYY-MM-DD>' \
    'stay literal in English' 'then `"automated: <command>"`, quoted' \
    '## When to use' '## Decisions' 'Why:' 'Revisit if:' '## Checklist' '## Security' \
    'none identified' '## Verification' '## Known debt' '## History' \
    '| Version | Date | Item | Change |' \
    'architecture.boundary_types' '"none identified" does not serve it' \
    'OWASP Application Security Verification Standard (ASVS)' 'OWASP API Security Top 10' \
    'never copying its text' 'A rule of the project adds a threat by its ID.' \
    'Control: <the control>. Verified by:' 'exits non-zero' 'Breaks processor, decision' 'Fix:' \
    'Make `verify.lint` run the same command, so CI runs it too.' 'without mocks' \
    '### Scenario: <what it proves>' '- Context:' '- Steps:' '- Success:' '- When blocked:'
  for key in id type version status verified_by instances origin; do
    rastro_frontmatter_get "$tpl/golden-path.md" "$key" >/dev/null ||
      _assert_fail "templates/golden-path.md frontmatter lacks $key"
  done
}

test_markers_file() {
  require_all MARKERS.md \
    '`## Reconciliation`' '`reconciliation.md`' '`NOT VERIFIED`' '`[HUMAN]`' '`[no PR]`' \
    '`## Context`' '`Decided (<YYYY-MM-DD>):`' '`D-n`' '`DT-nn`' \
    '| `follows` | `reconcile` → `implement` |' '| `new` |' '| `changes` |' '| `exists` |' '| `## Acceptance criteria` |' \
    '`- Continuous run,`' '| `NOT VERIFIED` | `domain-context`, `audit` (the skill and its script), `implement`, `deliver` → every skill and the PR reader |'
}

test_reconciliation() {
  require_all reconciliation.md \
    '# Reconciliation — <id>' 'Intent:' 'Reconciled on:' 'Declared scope:' \
    '## Divergences: intent vs code' '## Already delivered' '## Not sized' \
    '## Code behavior the intent does not mention' '## Decisions to close with the team' \
    '**Recommendation:**' 'executor: human' 'Rollback:' 'Verification after running:' \
    'Decided (' 'Way: two-way' 'Way: one-way —' '. By: ' '`git log --oneline <sha>..<project.base_branch> -- <scope>`'
  forbid_all reconciliation.md '<sha>..HEAD'
}

# Each D-n opens with what a person needs, in this order, before any option,
# artifact or evidence. Counts the three kinds, the fact inside its fence.
test_reconciliation_decisions_open_for_people() {
  local verdict
  require_file reconciliation.md || return 0
  verdict=$(sed 's/^> \{0,1\}//' "$tpl/reconciliation.md" | awk '
    function close_item() { if (id != "" && step != 4) print id " stops at field " step }
    /^\*\*D-[0-9n]+ — / { close_item(); id = $1; step = 0; next }
    id == "" || step == 4 || /^$/ { next }
    step == 0 && /^In short: ./ { step = 1; next }
    step == 1 && /^Why it matters: ./ { step = 2; next }
    step == 2 && /^Kind: (decision|fact|action)$/ { step = 3; kinds = kinds " " $2; next }
    step == 3 && /^Way: (one-way — .+|two-way)$/ { step = 4; next }
    { print id " has another line before its fields: " $0; id = "" }
    END { close_item(); print "kinds:" kinds }
  ')
  assert_eq "kinds: decision action fact" "$verdict" "templates/reconciliation.md: each D-n opens with In short, Why it matters, Kind and Way"
}

test_reconciliation_has_five_sections() {
  local count
  require_file reconciliation.md || return 0
  count=$(awk '/^```/ { fenced = !fenced; next } !fenced && /^## / { n++ } END { print n + 0 }' "$tpl/reconciliation.md")
  assert_eq 5 "$count" "reconciliation.md has exactly five level-2 sections outside code fences"
}

test_reconciliation_not_sized_has_evidence() {
  local header='| Work needed | Why the intent did not foresee it | Evidence (file:line) | Cost in tasks and PRs |'
  require_file reconciliation.md || return 0
  section reconciliation.md "Not sized" | grep -qxF -e "$header" ||
    _assert_fail "templates/reconciliation.md: the Not sized table has no Evidence (file:line) column" "header: $header"
  grep -qxF -e "$header" "$tpl/work-item.md" ||
    _assert_fail "templates/work-item.md: the Not sized table does not repeat the reconciliation columns" "header: $header"
}

test_work_item() {
  require_all work-item.md \
    'id:' 'type:' 'parent:' 'created_on:' 'sources:' \
    '## Context' '## Observer and assertion' '## Scope' '## Acceptance criteria' '## Sources' '## Reconciliation' \
    'type: <story | task | bug | subtask>' 'id: W-007' 'id: W-008' \
    '## Delivery dependencies' '| Slice | Outcome | Acceptance check | depends_on | Branch target |' \
    '**Slice:** S-01' 'Rastro-Publication: <publication_id>/<card_key>'
  forbid_all work-item.md 'status:'
}

test_work_item_carries_human_execution() {
  local verdict
  require_file work-item.md || return 0
  require_all work-item.md '| D-2 | <what has to happen, in one line> | one-way | human |' '| D-n | Decision | Way | Executor | Decided |' \
    'exempt from the 200-character budget' 'Artifact, verbatim from `reconciliation.md`:'
  verdict=$(section work-item.md Reconciliation | awk '
    $0 == "#### D-2 — human execution" { block = 1; next }
    block && /^#/ { block = 0 }
    block && /^\| (Executor|Environments|When|Rollback|Verification) \|/ { split($0, c, "|"); gsub(/ /, "", c[2]); seen[c[2]] = 1; last = NR }
    block && /^```[a-z]+$/ && last && !fence { fence = NR }
    END {
      n = 0
      for (k in seen) n++
      if (n != 5) print "fields " n
      else if (!fence || fence < last) print "no fence after the table"
      else print "ok"
    }
  ')
  assert_eq ok "$verdict" "templates/work-item.md: each human D-n carries executor, environments, when, rollback, verification, then the artifact in a fence"
}

test_work_item_opens_for_people() {
  local verdict
  require_file work-item.md || return 0
  require_all work-item.md 'As <observer>, I want <the change, in plain words>, so that <what it gives them>.' \
    'Left out: <what this item does not do, in plain words>'
  verdict=$(awk '
    /^```/ { fenced = !fenced; next }
    fenced { next }
    NR == 1 && $0 == "---" { fm = 1; next }
    fm && $0 == "---" { fm = 0; next }
    fm { next }
    /^## / { if (!people) print "technical heading before the part for people"; else if (!marker) print "marker inside a headed section"; else print "ok"; done = 1; exit }
    /^As <observer>/ { people = 1 }
    /^Rastro-Publication:/ { marker = 1 }
    END { if (!done) print "no technical heading" }
  ' "$tpl/work-item.md")
  assert_eq ok "$verdict" "templates/work-item.md: the part for people and the publication marker come before the first technical heading"
}

test_design_doc_names_sources_to_check() {
  require_all design-doc.md 'visual source' 'framework limits' 'state of the existing data'
}

test_design_doc() {
  require_all design-doc.md \
    '### DT-01 —' '**Decided:**' '**Consequence:**' '**Verifiable in:**' 'Why (b) lost' \
    '## Domain invariants and transaction boundaries' 'stateDiagram-v2' '## Code flows' \
    '## Candidate slicing' '> **Draft.**' '## Open questions'
}

test_design_doc_reading_counts() {
  local counts
  require_file design-doc.md || return 0
  counts=$(awk '
    /^```/ { fenced = !fenced; next }
    fenced || !/^## / { next }
    /\{collapsed\}[ \t]*$/ { optional++; next }
    { required++ }
    END { print required + 0, optional + 0 }
  ' "$tpl/design-doc.md")
  assert_eq "9 7" "$counts" "templates/design-doc.md: required and optional level-2 sections"
  require_all design-doc.md 'Nine sections are required reading' 'Seven are optional reading'
  grep -qF -e 'the nine required-reading sections' "$root/skills/design-doc/SKILL.md" ||
    _assert_fail "skills/design-doc/SKILL.md does not count nine required-reading sections"
}

test_plan() {
  require_all plan.md \
    '**Goal:**' '**Spec:**' '**Plan gate:**' '## Global Constraints' '## Expected test scenarios' \
    '**Given**' '**When**' '**Then**' '[HUMAN]' '**Executor:** human' '**Blocks:** Task' \
    '**Rollback:**' '### Golden paths this item creates or evolves' \
    'verified by <review | the command>' \
    '**Footprint:**' '**Tier:**' '**Actual:**' \
    '### Real verification' 'Task 1 is the thin path' '**Changes:**' '`data`, `bug`, `contract`, `background`, `behavior`' '**Run:**' '**Proves:**' '**Needs:**' '**Result:**' \
    'NOT VERIFIED' 'Run the real verification' '## Whole-branch review' '**Reviewer:**' '**Reviewed:**' \
    '| Finding | Evidence | Outcome |'
}

test_config_names_negation_for_env_example() {
  require_all config.yml 'starting with ! re-allows' '"!.env.example"'
}

test_pr_description() {
  require_all pr-description.md \
    '## Reviewer summary' '## Dependency state' '## Context' '## What this PR delivers' '## Closed decisions' '## Risks and rollback' \
    '## Verification' '## Next PRs' '## Divergences from the design doc' '## Recorded debt' \
    '## Agent rulings' '## Pending human execution' '<details>' '## Golden paths created or evolved' \
    'or says `NOT VERIFIED`' '| Real verification, Task <n> |' '| Whole-branch review |' \
    '| Decision | What was decided | Decided by | New in this PR |' '| Task | Finding | Ruling | Destination | By |'
  assert_eq '## Reviewer summary' "$(grep -m1 '^## ' "$tpl/pr-description.md")" "the reviewer summary is the first section"
}

test_calibration() {
  require_all CALIBRATION.md \
    'How many stories have no subtask?' \
    'What is the cancellation rate among those stories?' \
    'What subtask summary format does the team already use?' \
    'What do the footprint buckets mean in this project?' \
    'Which tier does each footprint get, and which model runs each tier?' \
    'Before/after probe' \
    'first-pass (first lint of each file, with rastro)' 'end-of-run lint pass (without rastro)' \
    'measure' 'not measured'
}

test_stack_detection() {
  local manifest key body
  require_file stack-detection.md || return 0
  for manifest in package.json pyproject.toml go.mod; do
    body=$(section stack-detection.md "$manifest")
    if [ -z "$body" ]; then
      _assert_fail "templates/stack-detection.md has no section for $manifest"
      continue
    fi
    for key in verify.lint verify.typecheck verify.unit verify.lint_file verify.source_globs; do
      case $body in
        *"$key"*) ;;
        *) _assert_fail "templates/stack-detection.md section $manifest proposes no $key" ;;
      esac
    done
  done
}

test_stack_detection_reads_ci() {
  local body needle
  require_file stack-detection.md || return 0
  require_all stack-detection.md 'CI workflow files and manifests'
  body=$(section stack-detection.md "CI workflows")
  if [ -z "$body" ]; then
    _assert_fail "templates/stack-detection.md has no section for CI workflows"
    return
  fi
  for needle in '.github/workflows/*.yml' '.gitlab-ci.yml' 'bitbucket-pipelines.yml' '.circleci/config.yml' 'azure-pipelines.yml' \
    '`verify.lint`' '`verify.typecheck`' '`verify.unit`' '`verify.integration`' \
    'propose the CI step' '`.rastro/git-hooks/`' 'a variable only CI sets' 'never come from CI'; do
    case $body in
      *"$needle"*) ;;
      *) _assert_fail "templates/stack-detection.md section CI workflows lacks required text" "text: $needle" ;;
    esac
  done
}

test_stack_detection_names_nestjs() {
  local body needle
  require_file stack-detection.md || return 0
  body=$(section stack-detection.md "NestJS")
  if [ -z "$body" ]; then
    _assert_fail "templates/stack-detection.md has no section for NestJS"
    return
  fi
  for needle in '`@nestjs/core`' '`nest-cli.json`' '`test:e2e`' '`verify.integration`' \
    '`verify.integration_when` is still asked' 'profiles/stacks/node-nestjs-typescript/' '"monorepo": true' \
    '["apps/**/*.ts", "libs/**/*.ts"]' '`${CLAUDE_PLUGIN_ROOT}/profiles/stacks/node-nestjs-typescript/`' \
    'or under `RASTRO_ROOT` for an agent other than Claude Code'; do
    case $body in
      *"$needle"*) ;;
      *) _assert_fail "templates/stack-detection.md section NestJS lacks required text" "text: $needle" ;;
    esac
  done
  [ -d "$tpl/../profiles/stacks/node-nestjs-typescript" ] ||
    _assert_fail "templates/stack-detection.md names a stack profile folder that does not exist"
}

test_adr() {
  local key
  require_all adr.md \
    'An agent drafts the ADR; a person decides it.' 'is fabricated' \
    'docs/adr/<NNNN>-<kebab-case title>.md' 'a number is never reused' 'never overwritten' \
    'superseded by <NNNN>' 'never how to build one type of component' \
    '## Context' '## Decision' 'Why:' '<reason not given>' '## Alternatives considered' 'None weighed' \
    '## Consequences' 'Revisit if:'
  for key in status date decided_by origin; do
    rastro_frontmatter_get "$tpl/adr.md" "$key" >/dev/null ||
      _assert_fail "templates/adr.md frontmatter lacks $key"
  done
}

test_no_origin_calibration_numbers() {
  local f hits
  for f in "$tpl"/*.md "$tpl"/ci/*; do
    [ -f "$f" ] || continue
    hits=$(grep -nE '[0-9]+([.,][0-9]+)?[[:space:]]*%' "$f")
    [ -z "$hits" ] || _assert_fail "$f states a percentage; calibration figures belong to the adopter" "$hits"
  done
}

test_config_has_no_mode_key() {
  local hits
  hits=$(grep -nE '^[[:space:]]*([a-z_]*_)?mode:' "$tpl/config.yml")
  [ -z "$hits" ] || _assert_fail "templates/config.yml has a mode key; the execution mode is chosen per run" "$hits"
}

test_layout_guide() {
  require_all config.yml '  layout:' '  site:'
  require_all layout-guide.md '## Naming' '## Source and test layout' '## Documentation and pages' \
    '## Discovery' 'file:line'
  grep -qF 'templates/layout-guide.md' "$root/skills/setup/SKILL.md" ||
    _assert_fail "setup does not reference the layout guide template"
}

test_layout_guide

test_golden_path
test_markers_file
test_reconciliation
test_reconciliation_decisions_open_for_people
test_reconciliation_has_five_sections
test_reconciliation_not_sized_has_evidence
test_work_item
test_work_item_carries_human_execution
test_work_item_opens_for_people
test_design_doc_names_sources_to_check
test_design_doc
test_design_doc_reading_counts
test_plan
test_config_names_negation_for_env_example
test_pr_description
test_calibration
test_stack_detection
test_stack_detection_reads_ci
test_stack_detection_names_nestjs
test_adr
test_no_origin_calibration_numbers
test_config_has_no_mode_key
finish
