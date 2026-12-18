#!/usr/bin/env python3
"""cmo-users: read-only PostHog aggregates for one week. Prints markdown table rows.

Usage: users.py START END [PREV_START PREV_END]     (dates YYYY-MM-DD, both inclusive, UTC)
Needs ~/.config/genos-cmo/posthog.key (read-only personal API key) or env POSTHOG_KEY_FILE.
Only aggregate counts leave PostHog: no person id, email, team id or IP is selected or printed.
Never writes. A failed query prints "unavailable: <reason>" for that row and goes on.
"""
import datetime as dt, json, os, sys, urllib.request

PROJECT = os.environ.get("POSTHOG_PROJECT", "426668")
HOST = "https://us.posthog.com"
KEY_FILE = os.environ.get("POSTHOG_KEY_FILE", os.path.expanduser("~/.config/genos-cmo/posthog.key"))
PATH = "coalesce(nullIf(properties.path,''), properties.$pathname)"
APP = f"{PATH} like '/workspace%'"
AREAS = ["tasks", "chat", "notes", "inbox", "genos"]


def key():
    try:
        return open(KEY_FILE).read().strip()
    except OSError as e:
        sys.exit(f"unavailable: PostHog key file not readable ({e.__class__.__name__})")


def hogql(sql):
    req = urllib.request.Request(
        f"{HOST}/api/projects/{PROJECT}/query/",
        data=json.dumps({"query": {"kind": "HogQLQuery", "query": sql}}).encode(),
        headers={"Authorization": f"Bearer {key()}", "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)["results"]


def window(a, b):
    end = (dt.date.fromisoformat(b) + dt.timedelta(days=1)).isoformat()
    return f"timestamp >= toDateTime('{a} 00:00:00') and timestamp < toDateTime('{end} 00:00:00')"


def one(sql):
    try:
        return str(hogql(sql)[0][0])
    except Exception as e:  # report, never guess
        return f"unavailable: {e.__class__.__name__}"


def rows(a, b):
    w = window(a, b)
    out = []
    pv = f"event='$pageview' and {APP} and {w}"
    out.append(("Active in-app users (consented, distinct)", one(f"select count(distinct person_id) from events where {pv}"), "PostHog $pageview, path starts /workspace"))
    out.append(("Teams with an active user (distinct)", one(f"select count(distinct person.properties.teamId) from events where {pv}"), "PostHog $pageview + person property teamId"))
    out.append(("In-app page views", one(f"select count() from events where {pv}"), "PostHog $pageview, path starts /workspace"))
    out.append(("Sign-ups completed", one(f"select count() from events where event='signup_completed' and {w}"), "PostHog signup_completed"))
    out.append(("Demo started", one(f"select count() from events where event='demo_started' and {w}"), "PostHog demo_started"))
    for a_ in AREAS:
        out.append((f"Area {a_}: users / views",
                    one(f"select concat(toString(count(distinct person_id)), ' / ', toString(count())) from events where {pv} and splitByChar('/', {PATH})[3]='{a_}'"),
                    f"PostHog $pageview, path /workspace/{a_}"))
    return out


def main():
    if len(sys.argv) not in (3, 5):
        sys.exit(__doc__)
    a, b = sys.argv[1:3]
    if len(sys.argv) == 5:
        pa, pb = sys.argv[3:5]
    else:
        n = (dt.date.fromisoformat(b) - dt.date.fromisoformat(a)).days + 1
        pb = (dt.date.fromisoformat(a) - dt.timedelta(days=1)).isoformat()
        pa = (dt.date.fromisoformat(pb) - dt.timedelta(days=n - 1)).isoformat()
    cur, prev = rows(a, b), rows(pa, pb)
    print(f"| Number | Value | Source | Range | Previous week ({pa} to {pb}) |")
    print("|---|---|---|---|---|")
    for (name, v, src), (_, pv_, _) in zip(cur, prev):
        print(f"| {name} | {v} | {src} | {a} to {b} | {pv_} |")
    # Retention: persons active in the previous window who are active again in this one.
    wp, wc = window(pa, pb), window(a, b)
    try:
        r = hogql(
            "select count(), countIf(back) from ("
            "select person_id, "
            f"max(if({wp}, 1, 0)) prev_active, max(if({wc}, 1, 0)) back "
            f"from events where event='$pageview' and {APP} "
            f"and ({wp} or {wc}) group by person_id) where prev_active=1"
        )[0]
        ret = f"{r[1]} of {r[0]}"
    except Exception as e:
        ret = f"unavailable: {e.__class__.__name__}"
    print(f"| Retention: active last week and again this week | {ret} | PostHog $pageview, path starts /workspace | {a} to {b} vs {pa} to {pb} | n/a |")
    print()
    print("Events that do NOT exist in genos-frontend (so no number): Spotlight/AI questions, MCP-connected agents, task/note/chat creation. Only page views, demo and sign-up events are captured.")


if __name__ == "__main__":
    main()
