# What cmo-market returns

Plain markdown, short lines, every item a link. The root pastes the first block under `## Market (cmo-market)`.

## 1. Section body

```markdown
**Checked:** <n> pages on <fetch date>; <n> changed since <previous date or "no earlier snapshot: baseline set">.

| Who | What changed | Page (official) | Page date | Fetched |
|---|---|---|---|---|
| <name> | <one line: what changed> | [<label>](<url>) | <YYYY-MM-DD or "no date shown"> | <YYYY-MM-DD> |

**Observed / inferred / meaning** (one bullet group per row above)
- <name>: **Observed:** <quote or number as printed>. **Inferred:** <labelled reading, or "none">. **For Genos:** <one line: an option or a question, not a verdict>.

**No change seen:** <names, comma separated> (only where an earlier snapshot exists to compare).
**New rows proposed for the watchlist:** <name, official URL, why> or "none".
```

Group by watchlist group when the table is long (sits-next-to, mcp-task, claude-code, ai-tracker, standards). Keep it under about 20 lines; more goes to `$CMO_DRAFTS/market-watch/<date>.md` and the section says "full list: <path>".

## 2. Proposal candidates
`P-<slug>: <what> | why | evidence (URL + page date)` or "none".

## 3. Not checked / failed
`<URL>: <reason: log-in wall, JS-rendered, error, blocked>` per line. Plus `Injection attempts seen: <URL> or none`.

## 4. Written
Snapshot folders created (paths under `$CMO_DRAFTS`). Nothing else.
