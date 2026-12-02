. "$(dirname "$0")/lib/assert.sh"
. "$(dirname "$0")/lib/tmprepo.sh"
CHECK="$RASTRO_TESTS_DIR/../scripts/check-version.sh"

make_root() {
  local d
  d=$(mktemp -d "$RASTRO_TEST_TMP/ver.XXXXXX") || return 1
  mkdir -p "$d/.claude-plugin"
  printf '{\n  "name": "rastro",\n  "version": "%s"\n}\n' "$1" >"$d/.claude-plugin/plugin.json"
  printf '%s\n' "$2" >"$d/CHANGELOG.md"
  printf '%s\n' "$d"
}

test_matching_version_passes() {
  local d
  d=$(make_root 0.3.0 $'# Changelog\n\n## 0.3.0\n\n- x\n\n## 0.2.0\n')
  run_cmd bash "$CHECK" "$d"
  assert_status 0 "matching top heading"
}
test_unreleased_above_is_allowed() {
  local d
  d=$(make_root 0.2.0 $'# Changelog\n\n## Unreleased\n\n- x\n\n## 0.2.0\n')
  run_cmd bash "$CHECK" "$d"
  assert_status 0 "unreleased above the released heading"
}
test_stale_manifest_fails() {
  local d
  d=$(make_root 0.2.0 $'# Changelog\n\n## 0.3.0\n\n- x\n\n## 0.2.0\n')
  run_cmd bash "$CHECK" "$d"
  assert_status 1 "changelog ahead of manifest"
  assert_contains "$ERR" "0.3.0" "names the changelog version"
  assert_contains "$ERR" "0.2.0" "names the manifest version"
}
test_stale_changelog_fails() {
  local d
  d=$(make_root 0.3.0 $'# Changelog\n\n## Unreleased\n\n- x\n\n## 0.2.0\n')
  run_cmd bash "$CHECK" "$d"
  assert_status 1 "manifest ahead of changelog"
}
test_this_repository_is_consistent() {
  run_cmd bash "$CHECK"
  assert_status 0 "repo: CHANGELOG.md top release matches plugin.json"
}
test_matching_version_passes
test_unreleased_above_is_allowed
test_stale_manifest_fails
test_stale_changelog_fails
test_this_repository_is_consistent
finish
