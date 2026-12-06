#!/usr/bin/env python3
"""Collect one month of compliance evidence into compliance/evidence/YYYY-MM/ (MIP-2276).

Counts and settings only: no file content, no secret values, no emails or names.
GitHub logins and their permission level are recorded for the access review
(they are the org's own public handles).

It reads GitHub through the `gh` CLI with whatever login is present (the Actions
GITHUB_TOKEN, or a person's `gh auth login`). It never needs a new token:
a section the login cannot read is written as "not collected" with the HTTP
status, so a gap in the evidence is visible instead of silent.

Usage: python3 compliance/evidence/collect_evidence.py [--month YYYY-MM] [--out DIR]
"""

import argparse
import datetime as dt
import json
import pathlib
import re
import subprocess
import sys

ORG = "genos-tech"
REPOS = [
    "genos-api",
    "genos-frontend",
    "genos-sockets",
    "genos-collab",
    "genos-platform",
    "genos-docs",
    "genos-claude-plugin",
]
# Workflows whose latest result on the default branch is evidence (a repo that
# lacks one simply has no entry).
WORKFLOWS = ["CI", "CodeQL", "SBOM", "secret-scan"]
NOT_COLLECTED = "not collected"

ROOT = pathlib.Path(__file__).resolve().parents[2]


def gh(path):
    """GET a GitHub API path. Returns (data, None) or (None, reason).

    The reason is the HTTP status only; an error body is never stored.
    """
    p = subprocess.run(
        ["gh", "api", "-i", path], capture_output=True, text=True, timeout=120
    )
    parts = re.split(r"\r?\n\r?\n", p.stdout, maxsplit=1)
    head, body = parts[0], parts[1] if len(parts) > 1 else ""
    m = re.match(r"HTTP/\S+ (\d{3})", head)
    status = int(m.group(1)) if m else 0
    if status == 204:
        return True, None
    if 200 <= status < 300:
        try:
            return json.loads(body), None
        except ValueError:
            return None, "unreadable answer"
    return None, f"HTTP {status}" if status else "no answer"


def section(value, reason):
    return {"collected": True, "value": value} if reason is None else {
        "collected": False,
        "status": NOT_COLLECTED,
        "reason": reason,
    }


def repo_evidence(repo):
    base = f"repos/{ORG}/{repo}"
    meta, why = gh(base)
    out = {"repo": repo}
    if meta is None:
        out["repository"] = section(None, why)
        return out
    branch = meta["default_branch"]
    sa = meta.get("security_and_analysis") or {}
    out["repository"] = section(
        {
            "visibility": "private" if meta["private"] else "public",
            "default_branch": branch,
            "archived": meta["archived"],
            "secret_scanning": (sa.get("secret_scanning") or {}).get("status"),
            "push_protection": (sa.get("secret_scanning_push_protection") or {}).get(
                "status"
            ),
            "dependabot_security_updates": (
                sa.get("dependabot_security_updates") or {}
            ).get("status"),
        },
        None,
    )

    rs, why = gh(f"{base}/rulesets")
    if rs is None:
        out["rulesets"] = section(None, why)
    else:
        detail = []
        for r in rs:
            d, why2 = gh(f"{base}/rulesets/{r['id']}")
            rules = sorted({x["type"] for x in d["rules"]}) if d else None
            detail.append(
                {
                    "name": r["name"],
                    "enforcement": r["enforcement"],
                    "rules": rules if d else NOT_COLLECTED,
                    "bypass_actor_count": len(d.get("bypass_actors", [])) if d else None,
                    "required_checks": sorted(
                        c["context"]
                        for x in (d["rules"] if d else [])
                        if x["type"] == "required_status_checks"
                        for c in x["parameters"]["required_status_checks"]
                    ),
                }
            )
        out["rulesets"] = section(sorted(detail, key=lambda x: x["name"]), None)

    prot, why = gh(f"{base}/branches/{branch}/protection")
    out["branch_protection"] = (
        section({"protected": False}, None)
        if why == "HTTP 404"
        else section(prot and {"protected": True}, why)
    )

    col, why = gh(f"{base}/collaborators?per_page=100")
    out["collaborators"] = section(
        None
        if col is None
        else sorted(
            ({"login": c["login"], "permission": c["role_name"]} for c in col),
            key=lambda c: c["login"],
        ),
        why,
    )

    _, why = gh(f"{base}/vulnerability-alerts")
    out["dependabot_alerts_enabled"] = section(why is None, None if why in (None, "HTTP 404") else why)

    alerts, why = gh(f"{base}/dependabot/alerts?state=open&per_page=100")
    out["dependabot_open_alerts"] = section(
        None if alerts is None else _by_severity(alerts, "security_advisory"), why
    )

    cs, why = gh(f"{base}/code-scanning/default-setup")
    out["codeql_default_setup"] = section(cs and cs.get("state"), why)
    cas, why = gh(f"{base}/code-scanning/alerts?state=open&per_page=100")
    out["codeql_open_alerts"] = section(
        None if cas is None else _by_severity(cas, "rule"), why
    )

    wf, why = gh(f"{base}/actions/workflows?per_page=100")
    runs = {}
    if wf is not None:
        for w in wf["workflows"]:
            if w["name"] in WORKFLOWS:
                r, _ = gh(
                    f"{base}/actions/workflows/{w['id']}/runs"
                    f"?branch={branch}&status=completed&per_page=10"
                )
                # A run cancelled by a newer push says nothing: take the latest that finished.
                last = [
                    x for x in (r or {}).get("workflow_runs") or []
                    if x["conclusion"] != "cancelled"
                ]
                if not last:
                    runs[w["name"]] = {"latest": "no completed run on the default branch"}
                    continue
                run = last[0]
                entry = {
                    "conclusion": run["conclusion"],
                    "finished": run["updated_at"],
                    "url": run["html_url"],
                }
                if w["name"] == "CI":
                    jobs, _ = gh(f"{base}/actions/runs/{run['id']}/jobs?per_page=100")
                    entry["audit_jobs"] = sorted(
                        ({"name": j["name"], "conclusion": j["conclusion"]}
                         for j in (jobs or {}).get("jobs", [])
                         if "audit" in j["name"].lower()),
                        key=lambda j: j["name"],
                    )
                runs[w["name"]] = entry
    out["workflows_on_default_branch"] = section(runs if wf is not None else None, why)
    return out


def _by_severity(alerts, key):
    counts = {}
    for a in alerts:
        sev = (a.get(key) or {}).get("severity") or "unknown"
        counts[sev] = counts.get(sev, 0) + 1
    counts["total_listed"] = len(alerts)
    return counts


def org_evidence():
    org, why = gh(f"orgs/{ORG}")
    out = {}
    out["plan_and_two_factor"] = section(
        org
        and {
            "plan": (org.get("plan") or {}).get("name"),
            "two_factor_required": org.get("two_factor_requirement_enabled"),
        },
        why,
    )
    out["two_factor_flag_note"] = (
        "two_factor_required is null when the login is not an org owner"
        if org and org.get("two_factor_requirement_enabled") is None
        else None
    )
    mem, why = gh(f"orgs/{ORG}/members?per_page=100")
    adm, why2 = gh(f"orgs/{ORG}/members?role=admin&per_page=100")
    out["members"] = section(
        None
        if mem is None or adm is None
        else {
            "count": len(mem),
            "owners": sorted(m["login"] for m in adm),
        },
        why or why2,
    )
    return out


def policy_reviews(today):
    """Read the README policy table; report each next-review date and if overdue."""
    text = (ROOT / "compliance" / "README.md").read_text()
    rows = []
    for line in text.splitlines():
        m = re.match(r"\|\s*(\d\d)\s*\|\s*\[([^\]]+)\].*\|\s*(\d{4}-\d\d-\d\d)\s*\|\s*$", line)
        if m:
            due = dt.date.fromisoformat(m.group(3))
            rows.append(
                {
                    "policy": m.group(1),
                    "title": m.group(2),
                    "next_review": m.group(3),
                    "overdue": due < today,
                }
            )
    return rows


def render_summary(month, today, data):
    L = [
        f"# Evidence {month}",
        "",
        f"Collected {today.isoformat()} by `collect_evidence.py` (MIP-2276). Counts and",
        "settings only. A line that says **not collected** could not be read with the",
        "login the job ran under: that is a gap, not a pass.",
        "",
        "## Organisation",
        "",
        "```json",
        json.dumps(data["org"], indent=2, sort_keys=True),
        "```",
        "",
        "## Repositories",
        "",
        "| Repo | Visibility | Ruleset | CI on main | secret-scan on main | CodeQL | Open Dependabot | Collaborators |",
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
    ]

    def val(sec, fn=lambda v: v):
        return fn(sec["value"]) if sec["collected"] else NOT_COLLECTED

    for r in data["repos"]:
        wfs = val(r["workflows_on_default_branch"], lambda v: v) if "workflows_on_default_branch" in r else NOT_COLLECTED

        def wf(name):
            if not isinstance(wfs, dict) or name not in wfs:
                return "none" if isinstance(wfs, dict) else NOT_COLLECTED
            e = wfs[name]
            return e.get("conclusion") or e.get("latest")

        L.append(
            "| {repo} | {vis} | {rs} | {ci} | {ss} | {cq} | {dep} | {col} |".format(
                repo=r["repo"],
                vis=val(r["repository"], lambda v: v["visibility"]) if "repository" in r else NOT_COLLECTED,
                rs=val(r["rulesets"], lambda v: ", ".join(f"{x['name']} ({x['enforcement']})" for x in v) or "none")
                if "rulesets" in r else NOT_COLLECTED,
                ci=wf("CI"),
                ss=wf("secret-scan"),
                cq=val(r["codeql_default_setup"]) if "codeql_default_setup" in r else NOT_COLLECTED,
                dep=val(r["dependabot_open_alerts"], lambda v: v["total_listed"])
                if "dependabot_open_alerts" in r else NOT_COLLECTED,
                col=val(r["collaborators"], len) if "collaborators" in r else NOT_COLLECTED,
            )
        )
    L += [
        "",
        "Full detail per repository: `repos.json`.",
        "",
        "## Policy review dates (from `compliance/README.md`)",
        "",
    ]
    overdue = [p for p in data["policy_reviews"] if p["overdue"]]
    L.append(
        f"{len(data['policy_reviews'])} policies listed, **{len(overdue)} overdue**."
        + ("" if not overdue else " Overdue: " + ", ".join(p["policy"] for p in overdue) + ".")
    )
    L += [
        "",
        "## Sections this job cannot collect (no production access, no new token)",
        "",
    ]
    for k, why in data["not_collected"].items():
        L.append(f"- **{k}**: {NOT_COLLECTED}. {why}")
    L.append("")
    return "\n".join(L)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--month", help="YYYY-MM (default: current UTC month)")
    ap.add_argument("--out", help="output folder (default: compliance/evidence/<month>)")
    a = ap.parse_args()
    today = dt.datetime.now(dt.timezone.utc).date()
    month = a.month or today.strftime("%Y-%m")
    if not re.fullmatch(r"\d{4}-\d\d", month):
        sys.exit("--month must look like 2026-12")
    out = pathlib.Path(a.out) if a.out else ROOT / "compliance" / "evidence" / month
    out.mkdir(parents=True, exist_ok=True)

    data = {
        "month": month,
        "collected_on": today.isoformat(),
        "org": org_evidence(),
        "repos": [repo_evidence(r) for r in REPOS],
        "policy_reviews": policy_reviews(today),
        "not_collected": {
            "cron heartbeat health": "Needs a read of production data. See compliance/evidence/README.md.",
            "counts of security events": "Needs a read of production data. See compliance/evidence/README.md.",
            "backup status": "Needs the Railway console or API. See compliance/evidence/README.md.",
        },
    }
    (out / "repos.json").write_text(
        json.dumps({"org": data["org"], "repos": data["repos"]}, indent=2, sort_keys=True) + "\n"
    )
    (out / "policy-reviews.json").write_text(
        json.dumps(data["policy_reviews"], indent=2) + "\n"
    )
    (out / "SUMMARY.md").write_text(render_summary(month, today, data))
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
