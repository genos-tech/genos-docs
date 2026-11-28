# What my agent did: `GET /api/v2/agent/work/`

**Status:** MIP-1613, part 1 (genos-api). The Agent Activity tab in the Tasks dashboard is part 2
(genos-frontend), built against this contract. The design choice and the spec live in the
Genos notes "Design options: What my agent did (MIP-1613)" and "Spec: Agent Activity tab".

This is an **internal** read endpoint for the web app (session or JWT, not the public API in
[`PUBLIC_API.md`](./PUBLIC_API.md)). It answers "who uses which AI app for what" in one team:
the work the AI apps (Claude, ChatGPT, an API key, another connected app) wrote in Genos, and
the work people did in the app itself, for the viewer's team, filtered and paged.

## Request

`GET /api/v2/agent/work/?team_id=<uuid>&days=7&project_id=&agent=&user_id=&kind=&limit=50&cursor=`

| Query | Meaning |
| --- | --- |
| `team_id` | Required. The team, as in every team endpoint. A viewer outside it gets the same 404 as a missing team. |
| `days` | 1 to 31, default 7. The window ends now. |
| `project_id` | Optional. Only work on tasks of this project (and task notes in it). |
| `agent` | Optional. `claude`, `chatgpt`, `api_key`, `other_app` or `person`. Narrows the items, the decisions and `by_user_agent`; the summary keeps every agent. |
| `user_id` | Optional. Only work done by this person (or by their key or app). |
| `kind` | Optional. `task_created`, `task_status`, `task_updated`, `task_comment`, `note` or `decision`. |
| `limit` | 1 to 200, default 50; a larger value is clamped. Bounds `groups[].items`. |
| `cursor` | The `next_cursor` of the previous page. Opaque; a made-up value is refused (400). |

A bad value is a 400 with `{"error": ...}`.

## Response

```json
{
  "window": {"days": 7, "since": "...", "until": "..."},
  "filters": {"project_id": null, "agent": null, "user_id": null, "kind": null},
  "totals": {
    "by_agent": {"claude": 0, "chatgpt": 0, "api_key": 0, "other_app": 0, "person": 0},
    "decisions": 0,
    "changes": 0
  },
  "by_user_agent": [
    {"user": {"id": "...", "name": "..."}, "agent": "claude", "count": 3,
     "projects": [{"id": 1, "name": "Launch", "code": "LAU"}]}
  ],
  "groups": [
    {"project": {"id": 1, "name": "Launch", "code": "LAU"} | null,
     "counts": {"claude": 0, "chatgpt": 0, "api_key": 0, "other_app": 0, "person": 0, "total": 0},
     "items": [
       {"id": "activity:123", "at": "...", "user": {"id": "...", "name": "..."} | null,
        "agent": {"kind": "claude", "app": "claude"} | {"kind": "api_key"} | null,
        "action": "task_status",
        "target": {"type": "task", "id": 42, "title": "Spec"},
        "text": "Open → WIP"}
     ]}
  ],
  "decisions": [
    {"note_id": 7, "note_type": 2, "title": "Decision: ...", "at": "...",
     "user": {"id": "...", "name": "..."} | null, "agent": {"kind": "claude", "app": "claude"} | null}
  ],
  "connections": [{"family": "claude", "last_used_at": "..." | null}],
  "next_cursor": "50" | null
}
```

- `agent` on an item is `null` for work done by people in the app (the web app and the in-app
  Genos AI carry no mark). `app` appears only for `claude` and `chatgpt`.
- `by_user_agent` is capped at 50 rows, `decisions` at 50 newest, `connections` lists the viewer's
  own live connections for this team.
- `text` is plain text, one line, at most 280 characters (a longer one ends with `…`). It is a
  comment's words or an old and new value of a short field; the web app renders it as text, never
  as HTML or Markdown. A deleted comment has no text. No id reaches it (MIP-2551): an assignee or
  reporter is a name (by the `get_team_members` rule), a milestone, sprint, project or parent is the
  row's saved name when the reader may see it, a tag or member custom field is the option or person
  names; otherwise `text` is `null`. The briefing's lines follow the same rule and say "changed the
  reporter" (milestone, sprint) with no values.
- A group is listed when it has work of the filtered kind; `counts` in a group and `totals` keep
  every agent, so a filter by agent can leave a group out.

## Who is who

An AI app's write is labelled through the same rule as everywhere else
(`via_for_viewer`, [`operations/MCP_SERVER.md`](./MCP_SERVER.md)): an API key is `api_key` for
everyone, and its name stays with its owner; a connected Claude or ChatGPT is its family for
everyone; any other connected app is `other_app` and its name stays with its owner. A write with
no `via` (the web app), or from the in-app Genos AI, is `person`. A system write with no person
(a GitHub link, a timer) is not work by anyone and is left out.

## Who sees what

- Task work: only the tasks the viewer may open, by the same rule as `can_access_task`, in one query.
- Note work and decisions: only the notes the viewer may open (the batch rule of the timeline).
- Connections: the viewer's own only.
- AI-app notices (the "Claude created 3 tasks" inbox rows) are not listed. Every MCP task write
  already leaves a `via`-stamped activity row, and a notice would count the same change again.
- Not listed yet: note comments (their source is not readable over REST, MIP-1739), projects,
  sprints, members, labels, calendar, schedules.

## Limits

Every query is bounded by the window and the team. Note versions are read newest first, up to 1,000
per request, and a `cursor` past offset 2,000 is refused. The query count does not grow with the
size of the team (a test pins it).

Tests: `origin/tests/test_agent_work.py` (genos-api).
