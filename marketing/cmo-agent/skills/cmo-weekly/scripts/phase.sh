#!/usr/bin/env bash
# cmo-weekly: resolve the phase, and check whether to PROPOSE switching launch -> grow.
# Pure local logic: no network, no writes, no Genos. It never changes the phase.
#
#   phase.sh                      print the phase: $CMO_PHASE or "launch". Stops (exit 1) on any other value.
#   phase.sh <phase>              same, for an explicit `phase` parameter.
#   phase.sh check V S [PV PS]    V/S = this week's visitors/sign-ups, PV/PS = the week before.
#                                 Prints "propose-grow: <why>" or "stay-launch: <why>".
#                                 A missing or non-numeric argument counts as "unavailable".
#
# THRESHOLD (a PROPOSAL for Ken, not a decision; he sets it by editing here or by the env below):
#   propose grow when, in BOTH of the last two weeks,
#     weekly visitors >= GROW_MIN_VISITORS (default 200) AND weekly sign-ups >= GROW_MIN_SIGNUPS (default 10).
#   Two weeks in a row, so one spike (a launch-day post) does not switch the phase.
set -euo pipefail
fail() { echo "phase: STOP: $*" >&2; exit 1; }

num() { [[ "${1:-}" =~ ^[0-9]+$ ]] && echo "$1" || echo ""; }

if [ "${1:-}" = "check" ]; then
  shift
  minv="${GROW_MIN_VISITORS:-200}"; mins="${GROW_MIN_SIGNUPS:-10}"
  v=$(num "${1:-}"); s=$(num "${2:-}"); pv=$(num "${3:-}"); ps=$(num "${4:-}")
  if [ -z "$v" ] || [ -z "$s" ] || [ -z "$pv" ] || [ -z "$ps" ]; then
    echo "stay-launch: not enough numbers to judge (need visitors and sign-ups for this week and the week before; unavailable: $( [ -z "$v" ] && echo -n 'visitors ' ; [ -z "$s" ] && echo -n 'sign-ups ' ; [ -z "$pv" ] && echo -n 'previous-visitors ' ; [ -z "$ps" ] && echo -n 'previous-sign-ups' ))"
    exit 0
  fi
  if [ "$v" -ge "$minv" ] && [ "$s" -ge "$mins" ] && [ "$pv" -ge "$minv" ] && [ "$ps" -ge "$mins" ]; then
    echo "propose-grow: two weeks in a row at or above $minv visitors and $mins sign-ups (this week $v / $s, week before $pv / $ps)"
  else
    echo "stay-launch: below $minv visitors or $mins sign-ups in at least one of the last two weeks (this week $v / $s, week before $pv / $ps)"
  fi
  exit 0
fi

phase="${1:-${CMO_PHASE:-launch}}"
case "$phase" in
  launch|grow) echo "$phase" ;;
  *) fail "phase must be launch or grow, got '$phase'" ;;
esac
