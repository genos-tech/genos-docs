#!/usr/bin/env bash
# CMO weekly run on Ken's Mac (MIP-3328; moved from the Ubuntu timer on 2026-12-18). Started by the launchd agent
# dev.genosai.cmo-weekly (Monday 09:00 local time), or by hand:
#   ~/genos-cmo/bin/cmo-weekly.sh              real run (writes ONE note in Genos, may open draft docs PRs)
#   ~/genos-cmo/bin/cmo-weekly.sh --dry-run    the root skill's dry run: no Genos write, no PR, no task;
#                                              note goes to $CMO_DRAFTS/cmo-weekly-<date>.md (uses one Claude session)
# Tool list also has report.py and save_html_note (the visual weekly report, guards.md since PR 692).
# Written for macOS bash 3.2 and BSD tools (also runs on Linux). Tool list below = skills/cmo-weekly/references/guards.md.
# Never prints or logs key contents; only the key FILE PATHS are set.
set -uo pipefail

DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
DATE=$(TZ=Asia/Tokyo date +%F)
BASE=$HOME/genos-cmo
RUN=$BASE/run
DOCS=$RUN/genos-docs
LOGDIR=$BASE/logs
LOG=$LOGDIR/$DATE$([ $DRY = 1 ] && echo -dry).log
export CMO_PHASE=launch
export CMO_PROPOSALS_PARENT=5364
export CMO_DRAFTS=$BASE/drafts
export POSTHOG_KEY_FILE=$BASE/posthog.key
export GSC_KEY_FILE=$BASE/gsc-reader.json
export CMO_CONTEXT=$BASE/product-marketing.md
# CMO_PATH_PREFIX is only for tests (stub tools in front)
export PATH=${CMO_PATH_PREFIX:+$CMO_PATH_PREFIX:}/opt/homebrew/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
G=mcp__claude_ai_Genos_MCP__   # the claude.ai connector, if this Claude has it; the plugin server has its own prefix, listed too
G2=mcp__plugin_genos_genos__
MILESTONE_TASK=2578

umask 077
mkdir -p "$LOGDIR" "$CMO_DRAFTS" "$RUN/wt" "$RUN/.claude/skills"

# one run at a time: mkdir is atomic; a lock left by a dead process is removed
LOCK=$RUN/.lock.d
if ! mkdir "$LOCK" 2>/dev/null; then
  oldpid=$(cat "$LOCK/pid" 2>/dev/null || true)
  if [ -n "$oldpid" ] && kill -0 "$oldpid" 2>/dev/null; then
    echo "cmo-weekly: another run is active (pid $oldpid)"; exit 2
  fi
  rm -rf "$LOCK"
  mkdir "$LOCK" 2>/dev/null || { echo "cmo-weekly: could not take the lock"; exit 2; }
fi
echo $$ > "$LOCK/pid"
trap 'rm -rf "$LOCK"' EXIT

exec >>"$LOG" 2>&1
echo "=== cmo-weekly $DATE start $(date +%Y-%m-%dT%H:%M:%S%z) dry=$DRY"
T0=$SECONDS

# run_timeout SECONDS CMD...: stop CMD after SECONDS (TERM, then KILL after 60 s); exit 124 on timeout.
# No GNU timeout needed. stdin, stdout and stderr are inherited.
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

# keep the Mac awake while Claude runs (display may sleep); harmless if caffeinate is missing
AWAKE=()
command -v caffeinate >/dev/null 2>&1 && AWAKE=(caffeinate -i)

notify_failure() {   # $1 = reason (no secrets)
  echo "FAILED: $1"
  [ $DRY = 1 ] && return
  run_timeout 300 ${AWAKE[@]+"${AWAKE[@]}"} claude -p "Leave exactly ONE comment on Genos task $MILESTONE_TASK with add_comment and then stop. Text: \"CMO weekly run FAILED on $DATE: $1. Log on Ken's Mac: ~/genos-cmo/logs/$DATE.log . No note was written for this date unless the log says otherwise. Owner: Ken or the master session; re-run with: ~/genos-cmo/bin/cmo-weekly.sh (safe to repeat, the run stops if the note exists).\"" \
    --permission-mode dontAsk --permission-prompts none --no-session-persistence --model haiku \
    --allowedTools "${G}add_comment" "${G2}add_comment" \
    --disallowedTools Bash Write Edit WebFetch WebSearch \
    </dev/null 2>&1 | tail -n 3
}

# 1. fresh checkout of genos-docs main + skills linked where Claude Code finds them
[ -d "$DOCS/.git" ] || { notify_failure "no genos-docs checkout at ~/genos-cmo/run/genos-docs (run install.sh)"; exit 1; }
git -C "$DOCS" fetch -q origin && git -C "$DOCS" checkout -q main && git -C "$DOCS" reset -q --hard origin/main \
  || { notify_failure "could not update the genos-docs checkout"; exit 1; }
find "$RUN/.claude/skills" -maxdepth 1 -type l -delete
for d in "$DOCS"/marketing/cmo-agent/skills/*/ "$DOCS"/marketing/cmo-agent/vendor/*/*/; do
  [ -f "${d}SKILL.md" ] && ln -sfn "${d%/}" "$RUN/.claude/skills/$(basename "$d")"
done

# 2. preflight (also checks gh login, jq, drafts folder outside every repo)
bash "$DOCS/marketing/cmo-agent/skills/cmo-weekly/scripts/preflight.sh" || { notify_failure "preflight failed (see log)"; exit 1; }

# 3. headless run: allowlist EXACTLY from guards.md; dontAsk = everything else is denied
W="$RUN/wt"; D="$CMO_DRAFTS"
ALLOW=(
  Read Grep Glob
  "Write(/${D}/**)" "Edit(/${D}/**)" "Write(/${W}/**)" "Edit(/${W}/**)"
  "Bash(*/preflight.sh*)" "Bash(*collect.sh*)" "Bash(python3 -I *users.py*)"
  "Bash(*/phase.sh*)" "Bash(*/retro.sh*)" "Bash(*/channels.sh*)" "Bash(*/listings.sh*)"
  "Bash(*/replies.sh*)" "Bash(*/watch.sh*)" "Bash(*/demand.sh*)" "Bash(python3 -I *crosspost.py*)" "Bash(python3 -I *report.py*)"
  "Bash(bash *scripts/*.sh*)" "Bash(mkdir -p *)"
  "Bash(*cmo-visitors/scripts/posthog.sh*)" "Bash(*cmo-visitors/scripts/searchconsole.sh*)"
  "Bash(git fetch*)" "Bash(git worktree add*)" "Bash(git add*)" "Bash(git commit*)"
  "Bash(git push origin blog-*)" "Bash(git push -u origin blog-*)"
  "Bash(git status*)" "Bash(git log*)" "Bash(git diff*)" "Bash(git checkout -b blog-*)" "Bash(git -C *)"
  "Bash(gh pr list*)" "Bash(gh pr view*)" "Bash(gh pr create --draft*)"
  "Bash(date*)" "Bash(jq *)" "Bash(cd *)"
  WebFetch WebSearch
  "${G}search_workspace" "${G}get_note" "${G}get_task" "${G}get_task_history" "${G}list_tasks"
  "${G}get_current_user" "${G}create_note" "${G}create_task" "${G}save_html_note"
  "${G2}search_workspace" "${G2}get_note" "${G2}get_task" "${G2}get_task_history" "${G2}list_tasks"
  "${G2}get_current_user" "${G2}create_note" "${G2}create_task" "${G2}save_html_note"
  "Bash(pwd)" "Bash(ls*)"
)
DENY=(
  "Bash(gh pr ready*)" "Bash(gh pr merge*)" "Bash(gh api*)" "Bash(git push*main*)" "Bash(git push --force*)"
  "Bash(npx*)" "Bash(pip*)" "Bash(npm*)" "Bash(curl*)" "Bash(railway*)" "Bash(ssh*)"
  "${G}update_task" "${G}update_note" "${G}update_tasks_bulk" "${G}add_comment" "${G}update_comment"
  "${G}delete_comment" "${G}edit_note_block" "${G}restore_task_body" "${G}add_task_delivery"
  "${G}update_task_dependencies" "${G}create_task_plan"
  "${G2}update_task" "${G2}update_note" "${G2}update_tasks_bulk" "${G2}add_comment" "${G2}update_comment"
  "${G2}delete_comment" "${G2}edit_note_block" "${G2}restore_task_body" "${G2}add_task_delivery"
  "${G2}update_task_dependencies" "${G2}create_task_plan"
)
HINT="Unattended run: call each allowed script as its own single Bash command (no && or ; chains, no echo, no cd + ls). Genos tools on this machine are mcp__plugin_genos_genos__* (search_workspace, get_note, create_note, ...): use those. The CMO skills are symlinked in .claude/skills/<name>/SKILL.md: read them with the Read tool (Glob does not follow symlinks), and run their scripts by absolute path under .claude/skills/<name>/scripts/. This is macOS (bash 3.2, BSD tools). The product-marketing context file may be missing: go on without it."
PROMPT="/cmo-weekly"; [ $DRY = 1 ] && PROMPT="/cmo-weekly dry_run=true articles_n=0"
OUT=$CMO_DRAFTS/run-$DATE$([ $DRY = 1 ] && echo -dry).json
cd "$RUN" || exit 1
run_timeout 3600 ${AWAKE[@]+"${AWAKE[@]}"} claude -p "$PROMPT" --output-format json \
  --permission-mode dontAsk --permission-prompts none --no-session-persistence \
  --model sonnet --effort high --append-system-prompt "$HINT" \
  --allowedTools "${ALLOW[@]}" --disallowedTools "${DENY[@]}" \
  </dev/null >"$OUT" 2>>"$LOG"
RC=$?
echo "claude exit=$RC out=$OUT"
jq -r '"is_error=\(.is_error) turns=\(.num_turns) cost_usd=\(.total_cost_usd // "n/a") duration_ms=\(.duration_ms)\nRESULT:\n\(.result)"' "$OUT" >>"$LOG" 2>&1

# usage log (MIP-3365): one line per run in ~/genos-cmo/usage.tsv, read by cmo-daily.sh for the weekly cap; the weekly run itself is never skipped by the cap
USAGE=$BASE/usage.tsv
[ -f "$USAGE" ] || printf 'date\tjob\tmode\tstatus\tseconds\tcost_usd\tinput_tokens\toutput_tokens\tturns\n' > "$USAGE"
UST=failed; [ "$RC" = 0 ] && [ "$(jq -r 'if .is_error == false then "ok" else "x" end' "$OUT" 2>/dev/null)" = ok ] && UST=ok
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$DATE" "weekly$([ $DRY = 1 ] && echo -dry)" normal "$UST" "$((SECONDS - T0))" \
  "$(jq -r '.total_cost_usd // "n/a"' "$OUT" 2>/dev/null || echo n/a)" "$(jq -r '.usage.input_tokens // "n/a"' "$OUT" 2>/dev/null || echo n/a)" \
  "$(jq -r '.usage.output_tokens // "n/a"' "$OUT" 2>/dev/null || echo n/a)" "$(jq -r '.num_turns // "n/a"' "$OUT" 2>/dev/null || echo n/a)" >> "$USAGE"

# 4. success = exit 0, no error flag, and a note (or dry-run file) for this date
ISERR=$(jq -r 'if .is_error == false then "false" else "true" end' "$OUT" 2>/dev/null || echo true)
RES=$(jq -r '.result // ""' "$OUT" 2>/dev/null || true)
if [ $DRY = 1 ]; then
  [ $RC = 0 ] && [ "$ISERR" = false ] && [ -s "$CMO_DRAFTS/cmo-weekly-$DATE.md" ] && { echo "OK dry run: $CMO_DRAFTS/cmo-weekly-$DATE.md"; exit 0; }
  echo "dry run did not produce the file"; exit 1
fi
if [ $RC = 0 ] && [ "$ISERR" = false ] && ! grep -q "Genos unreachable" <<<"$RES" \
   && grep -qE "CMO weekly: $DATE|genosai\.dev/.*note" <<<"$RES"; then
  echo "OK: note for $DATE present"; exit 0
fi
notify_failure "exit code $RC, is_error=$ISERR, no new 'CMO weekly: $DATE' note reported"
exit 1
