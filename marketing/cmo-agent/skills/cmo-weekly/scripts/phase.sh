#!/usr/bin/env bash
# cmo-weekly: resolve the phase, and check whether to PROPOSE switching launch -> grow.
# Pure local logic: no network, no writes, no Genos. It never changes the phase.
#
#   phase.sh                      print the phase: $CMO_PHASE or "launch". Stops (exit 1) on any other value.
#   phase.sh <phase>              same, for an explicit `phase` parameter.
#   phase.sh check name=number...  checks whether to propose "grow". Prints "propose-grow: ..." or
#                                 "stay-launch: ...", naming all four signals.
#
# RULE: propose grow when any TWO of these four signals held in BOTH of the last two weeks, so one
# spike (a launch-day post) does not switch the phase.
#   signal                                     this week   the week before   threshold
#   public visitors a week                     visitors=   prev_visitors=    min_visitors=
#   sign-ups a week from people we don't know  signups=    prev_signups=     min_signups=
#   search clicks a week                       clicks=     prev_clicks=      min_clicks=
#   paying workspaces outside our network      paying=     prev_paying=      min_paying=
# The thresholds have no default here: the run reads them from the strategy note, so there is one copy.
# A value or threshold that is missing or not a number counts as not met and is named in the output.
# signups_from=production|posthog (default posthog, the count that is too low).
set -euo pipefail
fail() { echo "phase: STOP: $*" >&2; exit 1; }

num() { [[ "${1:-}" =~ ^[0-9]+$ ]] && echo "$1" || echo ""; }

if [ "${1:-}" = "check" ]; then
  shift
  min_visitors="" min_signups="" min_clicks="" min_paying=""
  visitors="" signups="" clicks="" paying=""
  prev_visitors="" prev_signups="" prev_clicks="" prev_paying=""
  signups_from=posthog
  for a in "$@"; do
    case "$a" in
      min_visitors=*|min_signups=*|min_clicks=*|min_paying=*|visitors=*|signups=*|clicks=*|paying=*|prev_visitors=*|prev_signups=*|prev_clicks=*|prev_paying=*)
        printf -v "${a%%=*}" '%s' "$(num "${a#*=}")" ;;
      signups_from=production|signups_from=posthog) signups_from="${a#*=}" ;;
      *) fail "unknown argument '$a' (check takes name=number, see the top of this script)" ;;
    esac
  done

  met=0 detail=""
  signal() { # name, this week, week before, threshold
    local state
    if [ -z "$4" ]; then
      state="no threshold given, counts as not met"
    elif [ -z "$2" ] || [ -z "$3" ]; then
      state="not available, counts as not met"
    elif [ "$2" -ge "$4" ] && [ "$3" -ge "$4" ]; then
      state="met ($3 then $2, needs $4)"
      met=$((met + 1))
    else
      state="below ($3 then $2, needs $4)"
    fi
    detail="$detail; $1: $state"
  }
  signal "visitors" "$visitors" "$prev_visitors" "$min_visitors"
  signal "sign-ups" "$signups" "$prev_signups" "$min_signups"
  signal "search clicks" "$clicks" "$prev_clicks" "$min_clicks"
  signal "paying workspaces" "$paying" "$prev_paying" "$min_paying"

  if [ "$met" -ge 2 ]; then verdict="propose-grow"; else verdict="stay-launch"; fi
  echo "$verdict: $met of 4 signals held in both of the last two weeks (needs 2)$detail"
  echo "note: PostHog counts only people who accept cookies, so its visitors are too low"
  if [ "$signups_from" = "posthog" ]; then
    echo "note: these sign-ups are PostHog's: too low, and not checked for people we know"
  fi
  exit 0
fi

phase="${1:-${CMO_PHASE:-launch}}"
case "$phase" in
  launch|grow) echo "$phase" ;;
  *) fail "phase must be launch or grow, got '$phase'" ;;
esac
