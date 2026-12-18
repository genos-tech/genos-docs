# Ranking topics

A topic is one feature or workflow a reader can try today. Score each candidate on three tests, in this order of weight.

1. **Unique to Genos.** Could a reader get this from Slack, Notion, Jira or a plain Claude session? If yes, the post needs a sharper angle or it ranks low. High: two AI agents seeing each other on one task, AI asking you a question you answer anywhere, receipts for AI answers.
2. **Live and checkable.** The feature is merged, deployed, and you can confirm each claim in the code or manual. Behind an off switch, half merged, or only in a plan: "not yet", out of the ranking (list it separately). A screenshot or flow that matches what ships now is a plus; if the UI is still changing (open PRs that alter it), mark "wait for <PR>".
3. **Search interest.** Use `search_data` when given: match the topic to real queries (impressions first, then position 8 to 30 where a post could win). Without data write "no search data" and judge by the phrase a person would type (for example "migrate from Slack", "Claude Code forgets after compact"). Never state a search volume you did not read.

Tie-breakers: easier to prove with a demo screenshot; links naturally to a published post; not proposed in the last 4 weekly notes.

## Output format (short)

```
Ranked blog topics, <date>. Last post: <date>. Since: <date>. Search data: <yes: source | no search data>.
1. <Title phrase people search> - why now: <one line>. Unique: <yes/no, why>. Checkable: <PRs/files>. Search: <data or "no search data">. Picture: <existing screenshot or flow>. Status: <drafted in PR link | proposed recently | wait for X>
2. ...
Dropped: <topic> - has a post (<slug>) / open draft (<PR>) / extends <slug> / switch off / not checkable.
Not checked: <what you did not verify>.
```

At most 10 lines of candidates. Each line one sentence per field; no paragraphs.
