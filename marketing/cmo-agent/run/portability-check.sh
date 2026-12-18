#!/usr/bin/env bash
# Fails when a CMO script uses something that does not run on macOS (bash 3.2 + BSD tools) as well as on Linux.
#   bash marketing/cmo-agent/run/portability-check.sh
# Checks every .sh and .py under marketing/cmo-agent (this file excluded): banned constructs, bash -n,
# Python 3.9 syntax (the macOS system python3), the launchd plist, and shellcheck when it is installed.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
fail=0
files=()
while IFS= read -r f; do [ "$f" = "$self" ] || files+=("$f"); done < <(find "$root" \( -name '*.sh' -o -name '*.py' \) -type f | sort)
[ "${#files[@]}" -gt 0 ] || { echo "no scripts found under $root"; exit 1; }

# label|extended regex (a line that only holds a comment is ignored)
rules='GNU date -d / --date / -I|date[[:space:]]+(-d|--date|-I)
grep -P|grep[[:space:]]+(-[a-zA-Z]*P|--perl)
declare -A|declare[[:space:]]+-[a-zA-Z]*A
declare -n / local -n|(declare|local)[[:space:]]+-[a-zA-Z]*n
mapfile / readarray|(mapfile|readarray)[[:space:]]
case change ${x,,} ${x^^}|[$][{][A-Za-z_0-9]+(,,|\^\^)
indirect ${!x}|[$][{]![A-Za-z_]
sed -i|sed[[:space:]]+(-[a-zA-Z]*i|--in-place)([[:space:]]|$)
flock|(^|[^A-Za-z_-])flock([^A-Za-z_-]|$)
readlink -f|readlink[[:space:]]+-[a-zA-Z]*f
stat -c|stat[[:space:]]+-c
gdate / gtimeout|(^|[^A-Za-z_])(gdate|gtimeout)([^A-Za-z_]|$)
xargs -r / -d|xargs[[:space:]]+-[a-zA-Z]*[rd]
find -printf|-printf
head -n -N|head[[:space:]]+-n[[:space:]]*-[0-9]
bash 4 pipes and fallthrough|[|]&|;;&|;&
coproc|(^|[[:space:]])coproc[[:space:]]
[[ -v var ]]|\[\[[[:space:]]+-v[[:space:]]
echo -e (shell dependent)|echo[[:space:]]+-[a-zA-Z]*e
a home folder written in a script|(/Users/|/home/)[a-z]'
rules_sh='backslash classes in grep/sed -E (\s \d \w \b)|(grep|sed)[[:space:]].*[^\\]\\[sSdDwWbB<>]'

check() { # file label regex
  local hits
  hits="$(grep -nE -- "$3" "$1" 2>/dev/null | grep -vE '^[0-9]+:[[:space:]]*#' || true)"
  if [ -n "$hits" ]; then echo "FAIL ${1#"$root"/}: $2"; echo "$hits" | sed 's/^/    /'; fail=1; fi
}
for f in "${files[@]}"; do
  while IFS= read -r r; do check "$f" "${r%%|*}" "${r#*|}"; done <<<"$rules"
  case "$f" in
    *.sh)
      check "$f" "${rules_sh%%|*}" "${rules_sh#*|}"
      bash -n "$f" || { echo "FAIL ${f#"$root"/}: bash -n"; fail=1; }
      if command -v shellcheck >/dev/null 2>&1; then
        shellcheck -s bash -S error "$f" || { echo "FAIL ${f#"$root"/}: shellcheck"; fail=1; }
      fi ;;
    *.py)
      python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1], encoding="utf-8").read(), feature_version=(3, 9))' "$f" \
        || { echo "FAIL ${f#"$root"/}: not valid Python 3.9"; fail=1; } ;;
  esac
done

plist="$root/run/macos/dev.genosai.cmo-weekly.plist"
if [ -f "$plist" ]; then
  python3 -I -c 'import plistlib, sys; d = plistlib.loads(open(sys.argv[1], "rb").read().replace(b"__HOME__", b"/h")); assert d["Label"] and d["StartCalendarInterval"]["Weekday"] == 1 and d["StartCalendarInterval"]["Hour"] == 9' "$plist" \
    || { echo "FAIL run/macos plist does not parse or is not Monday 09:00"; fail=1; }
fi
plist="$root/run/macos/dev.genosai.cmo-daily.plist"
if [ -f "$plist" ]; then
  python3 -I -c 'import plistlib, sys; d = plistlib.loads(open(sys.argv[1], "rb").read().replace(b"__HOME__", b"/h")); i = d["StartCalendarInterval"]; assert d["Label"] == "dev.genosai.cmo-daily" and sorted(x["Weekday"] for x in i) == [1, 2, 3, 4, 5] and all(x["Hour"] == 9 and x["Minute"] == 30 for x in i)' "$plist" \
    || { echo "FAIL run/macos daily plist does not parse or is not Monday to Friday 09:30"; fail=1; }
fi

if [ "$fail" = 0 ]; then echo "portability-check: ok (${#files[@]} scripts)"; else echo "portability-check: FAILED"; fi
exit "$fail"
