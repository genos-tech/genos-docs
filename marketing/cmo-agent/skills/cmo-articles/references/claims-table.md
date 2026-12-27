# Claims checked against the code

Every product claim in a post gets a row. A claim without evidence is removed from the post.

## How to check
1. Find the code that does it: the UI component and its i18n string in `genos-frontend` (`src/i18n/locales/en|ja/`), the endpoint or job in `genos-api`, the manual page in `genos-frontend/src/manual/<lang>/`. Read it; do not rely on a PR title, a Genos note or an earlier post (reviewers and old notes exaggerate).
2. Check it is on `origin/release` (merged is not live; for genos-docs and genos-platform: `origin/main`) and merged (`gh pr view <n> --json state,mergedAt`), and not behind a switch that is off by default (search for the flag name; read its default and its production value only through a variable read that names no secret, or leave the claim out).
3. Check numbers (limits, windows, counts) in the code. Check plan names against the app's wording.
4. If the claim is about a screen, read the component and, when a picture is reused, look at the picture file.
5. Doubt left? Leave the claim out and list it under "Left out, and why". Never soften a doubtful claim into vague wording; remove it.

## Pull request body template

```
Blog post for "<topic>" (<task link as a URL if one exists>). EN `marketing/blog/<slug>.md` (about N words), JA `marketing/blog/ja/<slug>.md` (about N characters). Part of <task id, plain text>.

**merge now: no.** Draft: Ken must read the public wording first. Picture first (<screenshot name | flow block>).

## Claims and evidence
| Claim | Evidence |
| --- | --- |
| <one claim, as the post says it> | <file path or manual page, PR link> |

## Left out, and why
- <claim or feature> : <what could not be confirmed, or why it blurs the post>
- Not checked in the running app (code and manual only), unless you did.

## Proposed `articles.json` entries (leave `publishedAt` to the publish step)
- EN: slug, source, bodyHeading, language, translation, category, title, excerpt, cover/coverFlow
- JA: the same, with the JA title, excerpt and labels

Links used: <internal /blog links>

Skills and sources used: <list>

🤖 Generated with [Claude Code](https://claude.com/claude-code)
```

Rules for the body: link PRs as full URLs; the JA labels each get a row in the table with their source (`src/i18n/locales/ja/...` or manual). Keep security-sensitive detail out (public repo): describe what a user sees, never how a hole could be used.
