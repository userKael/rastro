#!/usr/bin/env bash
# PreToolUse on Write, Edit and MultiEdit: an existing test file changes only
# after a written verdict names it. A test is a file that matches
# verify.test_globs; it exists when project.base_branch has it. A new test is
# free. The pre-commit hook applies the same rule to every agent and person.
set -eu
lib=${RASTRO_LIB:-$(dirname "$0")/../lib}
. "$lib/config.sh"
. "$lib/paths.sh"
. "$lib/json.sh"
. "$lib/protect.sh"
RASTRO_CONFIG=$(rastro_config_path) || exit 0

input=$(cat)
file=$(rastro_json_string file_path <<<"$input")
[ -n "$file" ] || exit 0
root=$(rastro_root)
rel=$(rastro_relative_to_root "$root" "$file") || exit 0
globs=$(rastro_test_globs)
rastro_protect_is_test "$rel" "$globs" || exit 0
cd "$root"
ref=$(rastro_protect_base_ref) || exit 0
rastro_protect_existing "$ref" "$rel" || exit 0
rastro_protect_has_verdict "$root" "$rel" && exit 0

ws=$(rastro_workspace)
ws=${ws%/}
cat >&2 <<EOF
rastro: $rel is an existing test (it is on ${ref#refs/*/}), and no verdict names it.
A red test is a diagnosis before it is a fix. Write the verdict in ${ws:-.agent}/<item id>/rulings.md first:

VERDICT — $rel::<case name>
Wrong artifact: test | code | design doc
Why: <the correct behavior, with the file:line that defines it>
I will edit: $rel

When the wrong artifact is the code, edit the code and leave the test. When it is the design doc, stop and bring it to the human.
A new test file needs no verdict. verify.test_globs in .rastro/config.yml says which files are tests.
EOF
exit 2
