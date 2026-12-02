# Checks what verify.requires declares, without running any project command.
# Needs config.sh. rastro_requires_check <root> prints one line per entry that
# is missing or malformed, and returns 0 when none is, 1 when one is, and 2
# when the key cannot be read.

_RASTRO_REQUIRES_TAIL="the verify commands need it"
_RASTRO_REQUIRES_FORMS="is not one of bin:<name>, env:<NAME>, file:<path>, tcp:<host>:<port>"

# A port that never answers must not hold the session: give up after 2 seconds.
_rastro_tcp_open() {
  local pid i=0 step=1
  (exec 3<>"/dev/tcp/$1/$2") 2>/dev/null &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$i" -ge 20 ]; then
      kill "$pid" 2>/dev/null
      wait "$pid" 2>/dev/null
      return 1
    fi
    if sleep 0.1 2>/dev/null; then step=1; else sleep 1; step=10; fi
    i=$((i + step))
  done
  wait "$pid" 2>/dev/null
}

rastro_requires_check() {
  local root=$1 list entry name host port path rc=0 missing=0
  list=$(rastro_config_list verify.requires) || rc=$?
  [ "$rc" -eq 0 ] || return "$rc"
  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    case $entry in
      bin:?*) name=${entry#bin:} ;;
      env:*)
        name=${entry#env:}
        if [[ $name =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
          if [ -z "${!name:-}" ]; then
            printf 'verify.requires: env %s is not set; %s\n' "$name" "$_RASTRO_REQUIRES_TAIL"
            missing=1
          fi
          continue
        fi
        name=""
        ;;
      file:?*)
        name=${entry#file:}
        case $name in
          /* | [A-Za-z]:/*) path=$name ;;
          *) path=$root/$name ;;
        esac
        if [ ! -e "$path" ]; then
          printf 'verify.requires: file %s does not exist; %s\n' "$name" "$_RASTRO_REQUIRES_TAIL"
          missing=1
        fi
        continue
        ;;
      tcp:*)
        name=${entry#tcp:}
        host=${name%:*}
        port=${name##*:}
        if [ "$host" != "$name" ] && [ -n "$host" ] && [[ $host != */* ]] &&
          [[ $port =~ ^[0-9]+$ ]] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ]; then
          if ! _rastro_tcp_open "$host" "$port"; then
            printf 'verify.requires: nothing accepts connections at %s:%s; %s\n' "$host" "$port" "$_RASTRO_REQUIRES_TAIL"
            missing=1
          fi
          continue
        fi
        name=""
        ;;
      *:*) name="" ;;
      *) name=$entry ;;
    esac
    if [ -z "$name" ]; then
      printf 'verify.requires: %s %s\n' "$entry" "$_RASTRO_REQUIRES_FORMS"
      missing=1
      continue
    fi
    if ! (cd "$root" 2>/dev/null && command -v -- "$name" >/dev/null 2>&1); then
      case $name in
        */*) printf 'verify.requires: %s is not an executable file; %s\n' "$name" "$_RASTRO_REQUIRES_TAIL" ;;
        *) printf 'verify.requires: %s is not on PATH; %s\n' "$name" "$_RASTRO_REQUIRES_TAIL" ;;
      esac
      missing=1
    fi
  done <<<"$list"
  return "$missing"
}
