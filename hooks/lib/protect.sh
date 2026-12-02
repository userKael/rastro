# Protected tests and golden-path gate records, shared by the Claude hook
# protect-tests.sh and the pre-commit hook. Bash 3.2 compatible.
# Needs config.sh and paths.sh; golden-path checks also need goldenpath.sh.
# The git calls run in the current directory: call from the repository root.

_RASTRO_DEFAULT_TEST_GLOBS=$'tests\ntest\n__tests__\n*.test.*\n*.spec.*\n*_test.*\ntest_*.py'

# rastro_test_globs: prints verify.test_globs, one pattern per line. An absent
# or empty key prints the default, so no value turns the protection off.
# Status 2 on the unsupported block-list form.
rastro_test_globs() {
  local list=""
  if rastro_config_has verify.test_globs; then
    list=$(rastro_config_list verify.test_globs) || return $?
  fi
  [ -n "$list" ] || list=$_RASTRO_DEFAULT_TEST_GLOBS
  printf '%s\n' "$list"
}

# rastro_protect_is_test REL GLOBS: status 0 when REL matches GLOBS, in the
# syntax of conventions.forbidden_paths: the last matching pattern wins and a
# leading ! re-allows.
rastro_protect_is_test() {
  local pattern verdict=1
  while IFS= read -r pattern; do
    [ -n "$pattern" ] || continue
    if [[ $pattern == '!'* ]]; then
      ! rastro_path_matches "$1" "${pattern#!}" || verdict=1
    else
      ! rastro_path_matches "$1" "$pattern" || verdict=0
    fi
  done <<<"$2"
  return "$verdict"
}

# rastro_protect_base_ref: prints the ref of project.base_branch, the local
# branch first, then origin/<base>. Status 1 when neither resolves: without a
# base there is no telling which tests already exist.
rastro_protect_base_ref() {
  local base ref
  base=$(rastro_config_get project.base_branch 2>/dev/null) || base=""
  base=${base:-main}
  for ref in "refs/heads/$base" "refs/remotes/origin/$base"; do
    if git rev-parse -q --verify "$ref^{commit}" >/dev/null 2>&1; then
      printf '%s\n' "$ref"
      return 0
    fi
  done
  return 1
}

# rastro_protect_existing REF REL: status 0 when REL exists in REF.
rastro_protect_existing() {
  git cat-file -e "$1:$2" 2>/dev/null
}

# rastro_protect_rulings ROOT: prints each <workspace>/*/rulings.md, one per line.
rastro_protect_rulings() {
  local ws f
  ws=$(rastro_workspace 2>/dev/null) || return 0
  ws=${ws%/}
  [ -n "$ws" ] || return 0
  for f in "$1/$ws"/*/rulings.md; do
    [ -f "$f" ] && printf '%s\n' "$f"
  done
  return 0
}

# rastro_protect_has_verdict ROOT REL: status 0 when a VERDICT block in a
# rulings file names REL on its "I will edit:" line. The block runs from the
# VERDICT line to the next blank line or code fence.
rastro_protect_has_verdict() {
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    awk -v want="$2" '
      { sub(/\r$/, "") }
      /^[ \t]*VERDICT[ \t]/ { on = 1; next }
      /^[ \t]*$/ || /^[ \t]*(```|~~~)/ { on = 0; next }
      on && /^[ \t]*I will edit:/ {
        l = $0
        sub(/^[ \t]*I will edit:/, "", l)
        gsub(/[`,;]/, " ", l)
        n = split(l, tok, /[ \t]+/)
        for (i = 1; i <= n; i++) {
          t = tok[i]
          sub(/^\.\//, "", t)
          if (t == want) found = 1
        }
      }
      END { exit (found ? 0 : 1) }
    ' "$f" && return 0
  done < <(rastro_protect_rulings "$1")
  return 1
}

# rastro_protect_gp_record ROOT REL: prints "human" when a rulings line
# "- Golden path `REL` ..." says "By: human", "agent" when such lines exist and
# none says so. Status 1, nothing printed, when no line names REL.
rastro_protect_gp_record() {
  local f out seen=""
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    out=$(awk -v want="\`$2\`" '
      { sub(/\r$/, "") }
      /^[ \t]*- Golden path / && index($0, want) {
        if (index($0, "By: human")) human = 1
        else other = 1
      }
      END { print (human ? "human" : other ? "agent" : "") }
    ' "$f")
    case $out in
      human) printf 'human\n'; return 0 ;;
      agent) seen=agent ;;
    esac
  done < <(rastro_protect_rulings "$1")
  [ -n "$seen" ] || return 1
  printf '%s\n' "$seen"
}
