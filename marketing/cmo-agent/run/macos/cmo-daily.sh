#!/usr/bin/env bash
# CMO daily run on Ken's Mac (MIP-3365). Started by the launchd agent dev.genosai.cmo-daily (weekdays 09:30 local time), or by hand:
#   ~/genos-cmo/bin/cmo-daily.sh              real run (answer check: may write Genos comments, notes, tasks; nothing outward)
#   ~/genos-cmo/bin/cmo-daily.sh --dry-run    no Genos write; what it would do goes to $CMO_DRAFTS/cmo-daily-<date>.md
#   ~/genos-cmo/bin/cmo-daily.sh --force      run again although one already ran today
# One attempt per run: a failure leaves ONE comment and the next try is the next weekday's timer (no retry loop).
# Usage log: every run appends one line to ~/genos-cmo/usage.tsv (see README "Reading usage.tsv").
# Weekly cap: ~/genos-cmo/cap.env may hold CMO_WEEK_CAP=<usd> ; when this ISO week's recorded cost has reached it, the run is skipped
# with ONE comment per week. No cap file = no cap. The first three daily runs are marked "trial" in the log.
# Written for macOS bash 3.2 and BSD tools (also runs on Linux). Never prints or logs key contents; only key FILE PATHS are set.
set -uo pipefail

DRY=0; FORCE=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --force) FORCE=1 ;;
    *) echo "cmo-daily: unknown argument $a" >&2; exit 64 ;;
  esac
done
DATE=$(TZ=Asia/Tokyo date +%F)
JOB=daily; [ $DRY = 1 ] && JOB=daily-dry
BASE=$HOME/genos-cmo
RUN=$BASE/run
DOCS=$RUN/genos-docs
LOGDIR=$BASE/logs
LOG=$LOGDIR/daily-$DATE$([ $DRY = 1 ] && echo -dry).log
USAGE=$BASE/usage.tsv
CAPFILE=$BASE/cap.env
export CMO_DRAFTS=$BASE/drafts
export POSTHOG_KEY_FILE=$BASE/posthog.key
export GSC_KEY_FILE=$BASE/gsc-reader.json
export CMO_CONTEXT=$BASE/product-marketing.md
# the Genos task that gets the daily log and the failure/skip comments (the CMO milestone task); override for tests only
DAILY_TASK=${CMO_DAILY_TASK:-5505}
# CMO_PATH_PREFIX is only for tests (stub tools in front)
export PATH=${CMO_PATH_PREFIX:+$CMO_PATH_PREFIX:}/opt/homebrew/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
G=mcp__claude_ai_Genos_MCP__   # the claude.ai connector, if this Claude has it; the plugin server has its own prefix, listed too
G2=mcp__plugin_genos_genos__

umask 077
mkdir -p "$LOGDIR" "$CMO_DRAFTS" "$RUN/.claude/skills"

# one run at a time (shared with the weekly run: same lock): mkdir is atomic; a lock left by a dead process is removed
LOCK=$RUN/.lock.d
if ! mkdir "$LOCK" 2>/dev/null; then
  oldpid=$(cat "$LOCK/pid" 2>/dev/null || true)
  if [ -n "$oldpid" ] && kill -0 "$oldpid" 2>/dev/null; then
    echo "cmo-daily: another CMO run is active (pid $oldpid); this daily run is skipped"; exit 2
  fi
  rm -rf "$LOCK"
  mkdir "$LOCK" 2>/dev/null || { echo "cmo-daily: could not take the lock"; exit 2; }
fi
echo $$ > "$LOCK/pid"
trap 'rm -rf "$LOCK"' EXIT

exec >>"$LOG" 2>&1
echo "=== cmo-daily $DATE start $(date +%Y-%m-%dT%H:%M:%S%z) dry=$DRY force=$FORCE"
T0=$SECONDS

# run_timeout SECONDS CMD...: stop CMD after SECONDS (TERM, then KILL after 60 s); exit 124 on timeout.
run_timeout() {
  local secs=$1; shift
  python3 -I -c '
import os, signal, subprocess, sys
p = subprocess.Popen(sys.argv[2:], start_new_session=True)
try:
    rc = p.wait(timeout=int(sys.argv[1]))
except subprocess.TimeoutExpired:
    os.killpg(p.pid, signal.SIGTERM)
    try:
        p.wait(timeout=60)
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        p.wait()
    sys.exit(124)
sys.exit(rc if rc >= 0 else 128 - rc)
' "$secs" "$@"
}

AWAKE=()
command -v caffeinate >/dev/null 2>&1 && AWAKE=(caffeinate -i)

# usage_line MODE STATUS COST IN OUT TURNS: append one line (header first when the file is new)
usage_line() {
  [ -f "$USAGE" ] || printf 'date\tjob\tmode\tstatus\tseconds\tcost_usd\tinput_tokens\toutput_tokens\tturns\n' > "$USAGE"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$DATE" "$JOB" "$1" "$2" "$((SECONDS - T0))" "$3" "$4" "$5" "$6" >> "$USAGE"
}

# post_comment TEXT: one comment on the CMO milestone task by a tiny haiku session that can do nothing else
post_comment() {
  [ $DRY = 1 ] && { echo "(dry run: no comment) $1"; return; }
  run_timeout 300 ${AWAKE[@]+"${AWAKE[@]}"} claude -p "Leave exactly ONE comment on Genos task $DAILY_TASK with add_comment and then stop. Text: \"$1\"" \
    --permission-mode dontAsk --permission-prompts none --no-session-persistence --model haiku \
    --allowedTools "${G}add_comment" "${G2}add_comment" \
    --disallowedTools Bash Write Edit WebFetch WebSearch \
    </dev/null 2>&1 | tail -n 3
}

notify_failure() {   # $1 = reason (no secrets)
  echo "FAILED: $1"
  post_comment "CMO daily run FAILED on $DATE: $1. Log on Ken's Mac: ~/genos-cmo/logs/daily-$DATE.log . Nothing outward was done. No retry today: the next weekday timer tries again. Owner: Ken or the master session; next check: the next weekday."
}

# 1. one daily run per day (a launchd catch-up after sleep must not run twice)
if [ $DRY = 0 ] && [ $FORCE = 0 ] && [ -f "$USAGE" ] \
   && awk -F'\t' -v d="$DATE" '$1 == d && $2 == "daily" && $4 == "ok" { f = 1 } END { exit f ? 0 : 1 }' "$USAGE"; then
  echo "already ran OK today ($DATE); use --force to run again"; exit 0
fi

# 2. weekly cap: sum of cost_usd of this ISO week (Monday to Sunday) over every line of usage.tsv (weekly and daily)
CAP=""
if [ -f "$CAPFILE" ]; then
  CAP=$(sed -n 's/^CMO_WEEK_CAP=//p' "$CAPFILE" | tail -n 1 | tr -d '"'"'"' ')
  if [ -n "$CAP" ] && ! printf '%s' "$CAP" | grep -Eq '^[0-9]+([.][0-9]+)?$'; then
    echo "WARN: CMO_WEEK_CAP in cap.env is not a number ($CAP); no cap applied"; CAP=""
  fi
fi
WK=$(python3 -I -c '
import csv, datetime, sys
path, today, cap = sys.argv[1], sys.argv[2], sys.argv[3]
y, w, _ = datetime.date.fromisoformat(today).isocalendar()
total, na = 0.0, 0
try:
    f = open(path, encoding="utf-8")
except OSError:
    f = None
if f:
    for r in csv.DictReader(f, delimiter="\t"):
        try:
            d = datetime.date.fromisoformat(r.get("date") or "")
        except ValueError:
            continue
        if d.isocalendar()[:2] != (y, w):
            continue
        try:
            total += float(r.get("cost_usd") or "")
        except ValueError:
            if r.get("status") == "ok":
                na += 1
print("%.4f %d %d-W%02d" % (total, na, y, w))
sys.exit(3 if cap and total >= float(cap) else 0)
' "$USAGE" "$DATE" "$CAP")
CAPRC=$?
read -r WTOTAL WNA WKEY <<<"$WK"
echo "week $WKEY: recorded cost so far $WTOTAL USD ($WNA ok line(s) without a cost), cap ${CAP:-none}"
if [ "$CAPRC" = 3 ] && [ $DRY = 0 ]; then
  usage_line skipped skipped-cap n/a n/a n/a n/a
  MARK=$BASE/.cap-skip-$WKEY
  if [ -f "$MARK" ]; then echo "SKIPPED: weekly cap reached (comment already left this week)"; exit 0; fi
  : > "$MARK"
  echo "SKIPPED: weekly cap reached"
  post_comment "CMO daily run SKIPPED on $DATE: this week's recorded cost ($WTOTAL USD, week $WKEY) has reached the weekly cap ($CAP USD, set in ~/genos-cmo/cap.env). No daily run until Monday; the Monday weekly run is not stopped by this. Owner: Ken; to continue sooner raise CMO_WEEK_CAP in ~/genos-cmo/cap.env (or tell the master session). Next check: Monday."
  exit 0
fi

# 3. trial marker: the first three daily runs are "trial" (cost being measured), whatever the cap
NPRIOR=0
[ -f "$USAGE" ] && NPRIOR=$(awk -F'\t' '$2 == "daily" && $4 !~ /^skipped/ { n++ } END { print n + 0 }' "$USAGE")
MODE=normal; [ "$NPRIOR" -lt 3 ] && MODE=trial
[ $DRY = 1 ] && MODE=dry
echo "mode=$MODE (daily runs before this one: $NPRIOR)"

# 4. skills: refresh the genos-docs checkout (the daily run goes on with the old copy if the network fails) and link the skills
[ -d "$DOCS/.git" ] || { usage_line "$MODE" failed n/a n/a n/a n/a; notify_failure "no genos-docs checkout at ~/genos-cmo/run/genos-docs (run install.sh)"; exit 1; }
git -C "$DOCS" fetch -q origin && git -C "$DOCS" checkout -q main && git -C "$DOCS" reset -q --hard origin/main \
  || echo "WARN: could not update the genos-docs checkout; using the copy that is there"
[ -f "$DOCS/marketing/cmo-agent/skills/cmo-daily/SKILL.md" ] \
  || { usage_line "$MODE" failed n/a n/a n/a n/a; notify_failure "skill cmo-daily is not in the genos-docs checkout (is its pull request merged?)"; exit 1; }
find "$RUN/.claude/skills" -maxdepth 1 -type l -delete
for d in "$DOCS"/marketing/cmo-agent/skills/*/ "$DOCS"/marketing/cmo-agent/vendor/*/*/; do
  [ -f "${d}SKILL.md" ] && ln -sfn "${d%/}" "$RUN/.claude/skills/$(basename "$d")"
done
for t in jq python3 claude; do
  command -v "$t" >/dev/null 2>&1 || { usage_line "$MODE" failed n/a n/a n/a n/a; notify_failure "$t is not installed or not on PATH"; exit 1; }
done

# 5. headless run, ONE attempt: the allowlist is the daily tool list of skills/cmo-daily/SKILL.md; dontAsk = everything else is denied
D="$CMO_DRAFTS"
ALLOW=(
  Read Grep Glob
  "Write(/${D}/**)" "Edit(/${D}/**)"
  "Bash(date*)"
  "${G}search_workspace" "${G}get_note" "${G}get_task" "${G}get_task_history" "${G}list_tasks" "${G}list_milestones"
  "${G}get_current_user" "${G}create_note" "${G}update_note" "${G}create_task" "${G}update_task" "${G}add_comment" "${G}record_question_answer"
  "${G2}search_workspace" "${G2}get_note" "${G2}get_task" "${G2}get_task_history" "${G2}list_tasks" "${G2}list_milestones"
  "${G2}get_current_user" "${G2}create_note" "${G2}update_note" "${G2}create_task" "${G2}update_task" "${G2}add_comment" "${G2}record_question_answer"
)
DENY=(
  WebFetch WebSearch
  "Bash(git*)" "Bash(gh*)" "Bash(curl*)" "Bash(npx*)" "Bash(pip*)" "Bash(npm*)" "Bash(railway*)" "Bash(ssh*)" "Bash(rm*)"
  "${G}update_tasks_bulk" "${G}update_comment" "${G}delete_comment" "${G}edit_note_block" "${G}restore_task_body"
  "${G}add_task_delivery" "${G}update_task_dependencies" "${G}create_task_plan" "${G}save_html_note" "${G}delete_note"
  "${G2}update_tasks_bulk" "${G2}update_comment" "${G2}delete_comment" "${G2}edit_note_block" "${G2}restore_task_body"
  "${G2}add_task_delivery" "${G2}update_task_dependencies" "${G2}create_task_plan" "${G2}save_html_note" "${G2}delete_note"
)
HINT="Unattended run, about 10 minutes at most. Genos tools on this machine are mcp__plugin_genos_genos__* (or mcp__claude_ai_Genos_MCP__*): use those. The CMO skills are symlinked in .claude/skills/<name>/SKILL.md: read them with the Read tool (Glob does not follow symlinks). This is macOS. You do nothing outward: no post, no reply, no submission, no payment. If nothing is new, say so in one line and stop."
PROMPT="/cmo-daily task=$DAILY_TASK date=$DATE mode=$MODE"; [ $DRY = 1 ] && PROMPT="/cmo-daily task=$DAILY_TASK date=$DATE dry_run=true mode=dry"
OUT=$CMO_DRAFTS/run-daily-$DATE$([ $DRY = 1 ] && echo -dry).json
cd "$RUN" || exit 1
run_timeout 1500 ${AWAKE[@]+"${AWAKE[@]}"} claude -p "$PROMPT" --output-format json \
  --permission-mode dontAsk --permission-prompts none --no-session-persistence \
  --model sonnet --effort medium --append-system-prompt "$HINT" \
  --allowedTools "${ALLOW[@]}" --disallowedTools "${DENY[@]}" \
  </dev/null >"$OUT" 2>>"$LOG"
RC=$?
echo "claude exit=$RC out=$OUT"

# 6. result, and the usage line (also for a failed run: it cost something)
COST=$(jq -r '.total_cost_usd // "n/a"' "$OUT" 2>/dev/null || echo n/a)
TIN=$(jq -r '.usage.input_tokens // "n/a"' "$OUT" 2>/dev/null || echo n/a)
TOUT=$(jq -r '.usage.output_tokens // "n/a"' "$OUT" 2>/dev/null || echo n/a)
TURNS=$(jq -r '.num_turns // "n/a"' "$OUT" 2>/dev/null || echo n/a)
ISERR=$(jq -r 'if .is_error == false then "false" else "true" end' "$OUT" 2>/dev/null || echo true)
RES=$(jq -r '.result // ""' "$OUT" 2>/dev/null || true)
echo "is_error=$ISERR turns=$TURNS cost_usd=$COST tokens_in=$TIN tokens_out=$TOUT"
echo "RESULT: $RES"
OK=0
if [ "$RC" = 0 ] && [ "$ISERR" = false ] && grep -q "^CMO daily: $DATE" <<<"$RES" && ! grep -q "Genos unreachable" <<<"$RES"; then
  # a dry run is fine with a draft file or with a plain "no news" result (nothing to draft)
  if [ $DRY = 1 ]; then { [ -s "$CMO_DRAFTS/cmo-daily-$DATE.md" ] || grep -q "^CMO daily: $DATE: no news" <<<"$RES"; } && OK=1; else OK=1; fi
fi
if [ $OK = 1 ]; then
  usage_line "$MODE" ok "$COST" "$TIN" "$TOUT" "$TURNS"
  echo "OK"; exit 0
fi
usage_line "$MODE" failed "$COST" "$TIN" "$TOUT" "$TURNS"
notify_failure "exit code $RC, is_error=$ISERR, no 'CMO daily: $DATE' result line (or Genos unreachable)"
exit 1
