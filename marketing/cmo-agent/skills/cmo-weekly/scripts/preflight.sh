#!/usr/bin/env bash
# cmo-weekly step 1: check the run can start. Read-only apart from creating $CMO_DRAFTS.
# Prints "ok" and the settings it found, or one line saying why the run must stop (exit 1).
set -euo pipefail
fail() { echo "preflight: STOP: $*" >&2; exit 1; }

runtime="${CMO_RUNTIME:-local}"
case "$runtime" in local|cloud) ;; *) fail "CMO_RUNTIME must be local or cloud (got: $runtime)" ;; esac

command -v jq >/dev/null || fail "jq is not installed"
if [ "$runtime" = "cloud" ]; then
  # Cloud sandbox: gh api answers 403 there, so gh is optional and never used (collect.sh reads git clones and public REST GETs).
  command -v curl >/dev/null || fail "curl is not installed"
  command -v git >/dev/null || fail "git is not installed"
  if ! command -v gh >/dev/null 2>&1 || ! gh auth status >/dev/null 2>&1; then
    echo "preflight: warn: gh is not usable here; fine in the cloud runtime (no gh is used)" >&2
  fi
else
  command -v gh >/dev/null || fail "gh is not installed"
  gh auth status >/dev/null 2>&1 || fail "gh is not logged in"
fi

drafts="${CMO_DRAFTS:-$HOME/.local/share/genos-cmo/drafts}"
mkdir -p "$drafts"
if git -C "$drafts" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  fail "CMO_DRAFTS ($drafts) is inside a git repository; it must live outside every repo"
fi

ctx="${CMO_CONTEXT:-$HOME/.config/genos-cmo/product-marketing.md}"
if [ -e "$ctx" ] && git -C "$(dirname "$ctx")" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  fail "CMO_CONTEXT ($ctx) is inside a git repository; it must live outside every repo"
fi

echo "ok"
echo "runtime: $runtime"
echo "date: $(TZ=Asia/Tokyo date +%F)"
echo "drafts: $drafts"
echo "context: $ctx ($( [ -e "$ctx" ] && echo present || echo 'missing: skills run without it' ))"
echo "proposals_parent: ${CMO_PROPOSALS_PARENT:-unset (draft tasks are listed, not filed)}"
