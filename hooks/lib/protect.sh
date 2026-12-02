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

_RASTRO_ADDITIVE_AWK='
function slurp(f,    s, r) {
  s = ""
  r = (getline s < f)
  close(f)
  return (r > 0 ? s : "")
}
function replace_every(s, o, nw,    out, p) {
  out = ""
  while ((p = index(s, o)) > 0) {
    out = out substr(s, 1, p - 1) nw
    s = substr(s, p + length(o))
  }
  return out s
}
BEGIN {
  RS = "\001"
  orig = slurp(cur)
  if (n_content > 0) final = slurp(dir "/content.1")
  else if (n_old > 0 && n_old == n_new) {
    every = 0
    for (k = 1; k <= n_all; k++) if (slurp(dir "/replace_all." k) == "true") every = 1
    final = orig
    for (i = 1; i <= n_old; i++) {
      o = slurp(dir "/old_string." i)
      nw = slurp(dir "/new_string." i)
      p = (o == "" ? 0 : index(final, o))
      if (!p) { print "no"; exit }
      if (every) final = replace_every(final, o, nw)
      else final = substr(final, 1, p - 1) nw substr(final, p + length(o))
    }
  } else { print "no"; exit }
  na = split(orig, a, "\n")
  nb = split(final, b, "\n")
  j = 1
  for (k = 1; k <= nb && j <= na; k++) if (b[k] == a[j]) j++
  print (j > na ? "yes" : "no")
}
'

# rastro_protect_additive CURRENT INPUT: status 0 when the Write, Edit or
# MultiEdit in INPUT, a hook payload, keeps every line of the file CURRENT, in
# order: a pure addition, such as a new test case. An Edit counts by its effect
# on the file, so new text that merely contains the old text but changes a line
# is not an addition. When any edit of a MultiEdit sets replace_all, every edit
# is applied to all occurrences. Needs json.sh.
rastro_protect_additive() {
  local tmp counts key n n_old=0 n_new=0 n_content=0 n_all=0 out
  tmp=$(mktemp -d) || return 1
  counts=$(rastro_json_dump "$tmp" old_string new_string content replace_all <<<"$2") || counts=""
  while read -r key n; do
    case $key in
      old_string) n_old=$n ;;
      new_string) n_new=$n ;;
      content) n_content=$n ;;
      replace_all) n_all=$n ;;
    esac
  done <<<"$counts"
  out=$(LC_ALL=C awk -v cur="$1" -v dir="$tmp" -v n_old="$n_old" -v n_new="$n_new" \
    -v n_content="$n_content" -v n_all="$n_all" "$_RASTRO_ADDITIVE_AWK" </dev/null) || out=""
  rm -rf "$tmp"
  [ "$out" = yes ]
}

# rastro_protect_staged_additive PATH: status 0 when PATH is in the index and
# its staged diff against HEAD adds lines and deletes none. A binary diff, a
# deletion and a type change are not additions.
rastro_protect_staged_additive() {
  local added="" deleted="" rest
  git cat-file -e ":$1" 2>/dev/null || return 1
  read -r added deleted rest < <(git diff --cached --numstat --no-renames -- "$1") || true
  [ "$deleted" = 0 ] && [ -n "$added" ] && [ "$added" != - ]
}
