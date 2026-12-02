#!/usr/bin/env bash
# Fails when the newest released heading of CHANGELOG.md is not the version in
# .claude-plugin/plugin.json. An "Unreleased" section above it is allowed.
root=${1:-$(cd "$(dirname "$0")/.." && pwd)}
manifest=$root/.claude-plugin/plugin.json
changelog=$root/CHANGELOG.md
[ -r "$manifest" ] || { echo "check-version: $manifest not readable" >&2; exit 2; }
[ -r "$changelog" ] || { echo "check-version: $changelog not readable" >&2; exit 2; }
version=$(sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest" | head -n 1)
[ -n "$version" ] || { echo "check-version: no version in $manifest" >&2; exit 2; }
top=""
while IFS= read -r line; do
  case $line in
    '## '*)
      h=${line#\#\# }
      h=${h%"${h##*[![:space:]]}"}
      case $h in [Uu]nreleased*) continue ;; esac
      top=${h#v}
      top=${top%%[[:space:]]*}
      break
      ;;
  esac
done <"$changelog"
[ -n "$top" ] || { echo "check-version: no released heading in CHANGELOG.md" >&2; exit 1; }
if [ "$top" != "$version" ]; then
  echo "check-version: CHANGELOG.md top release is $top but plugin.json says $version; bump them together" >&2
  exit 1
fi
