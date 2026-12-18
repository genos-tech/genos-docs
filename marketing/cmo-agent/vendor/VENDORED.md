# Vendored marketing skills

Copied on 2026-12-18 for the Genos CMO agent (`marketing/cmo-agent/`). Only the skills marked "use" in the vetting of MIP-3321 are here. Each file was read in full before it was copied. We never run "update skills", `git pull` or anything from these packs' `tools/`, and nothing here is installed as a plugin.

## Sources

| Pack | Repository | Pinned commit | Licence | Folder here |
|---|---|---|---|---|
| marketingskills (Corey Haines) | https://github.com/coreyhaines31/marketingskills | `90606af73c0848bc7d86e011a2e305c83961e0b3` (2026-12-17, plugin 2.14.64) | MIT, `marketingskills/LICENSE` | `marketingskills/` |
| Anthropic knowledge-work-plugins, `marketing/` | https://github.com/anthropics/knowledge-work-plugins | `8c4d3998a134409430a7596fff7167de6260ed16` (2026-12-17, marketing 1.2.0) | Apache-2.0, `anthropic-marketing/LICENSE` | `anthropic-marketing/` |

Skill names carry a prefix (`mkt-`, `akw-`) so they do not collide with each other (both packs have a `seo-audit`) or with other skills. Every copied `SKILL.md` has a one-line notice under its front matter saying it was vendored and edited.

## Files

| Here | Upstream path | Our edits |
|---|---|---|
| `marketingskills/mkt-content-strategy/` (SKILL.md, references/content-distribution.md) | `skills/content-strategy/` | name prefix; context file path; removed the `headless-cms` reference (CMS publishing APIs), not copied |
| `marketingskills/mkt-copywriting/` (SKILL.md, references/ai-tells.md, copy-frameworks.md, natural-transitions.md) | `skills/copywriting/` | name prefix; context path; removed the maintainer-book conversion statistics (SKILL.md "Clarity Over Cleverness", copy-frameworks "the metrics"); removed the hand-off to a third-party design-skills library |
| `marketingskills/mkt-copy-editing/` (SKILL.md, references/checklist.md, content-refresh.md, plain-english-alternatives.md) | `skills/copy-editing/` | name prefix; context path |
| `marketingskills/mkt-competitor-profiling/` (SKILL.md, references/templates.md, tool-reference.md) | `skills/competitor-profiling/` | name prefix; context path; **WebFetch only**: removed the paid scraping and SEO data stack (Firecrawl, DataForSEO, Ubersuggest, Ahrefs/Semrush MCP) and its SEO metric fields; raw snapshots go under `$CMO_DRAFTS`; `tool-reference.md` rewritten down to its WebFetch part; no log-ins or forms on review sites |
| `marketingskills/mkt-seo-audit/` (SKILL.md, references/technical-seo.md, on-page-and-content.md, title-tags.md, international-seo.md, rankings-push.md, ai-writing-detection.md) | `skills/seo-audit/` | name prefix; context path; removed local SEO (three `local-seo*.md` references not copied; we are not a local business); removed tool rows for Firecrawl, SEOmator, Ahrefs/Semrush and Magister (maintainer's product); removed the unpinned `npx -y lighthouse` line; "request indexing" is a step for Ken; `marketing-loops` pointers replaced by `/cmo-weekly` |
| `marketingskills/mkt-schema/` (SKILL.md, references/schema-examples.md) | `skills/schema/` | name prefix; context path |
| `marketingskills/mkt-product-marketing/` (SKILL.md, references/brand-voice.md) | `skills/product-marketing/` | name prefix; the context file is `$CMO_CONTEXT`, outside every repo, changed only with Ken's yes; removed the multi-client layout; `marketing-loops` pointer replaced |
| `anthropic-marketing/akw-draft-content/SKILL.md` | `marketing/skills/draft-content/SKILL.md` | name prefix; removed the `CONNECTORS.md` line; modification notice (Apache-2.0 §4(b)) |
| `anthropic-marketing/akw-content-creation/SKILL.md` | `marketing/skills/content-creation/SKILL.md` | name prefix; modification notice |
| `anthropic-marketing/akw-brand-review/SKILL.md` | `marketing/skills/brand-review/SKILL.md` | name prefix; removed the `CONNECTORS.md` line and the `~~knowledge base` connector input; modification notice |

Not copied from any skill: `evals/`, `scripts/`, `tools/`, `.mcp.json`, `CONNECTORS.md`, `AGENTS.md`, `CLAUDE.md`, `partners.json`.

## Not vendored (on purpose)

- Skills the vetting marked **adapt** (performance-report, competitive-brief, Anthropic seo-audit, marketing-loops, competitors, ai-seo, customer-research, launch's shipped-changes): their ideas go into our own `/cmo-weekly` and its children, written by us.
- Skills marked **skip**, and both packs' `tools/` (CLIs that can send, post, spend or change ad budgets).
- Some copied files still name skills that are not here (for example `link-building`, `cro`, `ai-seo`). Those are pointers only; the CMO run has no such skill and does not fetch one.

## What the run must still respect

Several copied files say "ask the user". In the unattended weekly run that becomes "write the question into the weekly note" (`skills/cmo-weekly/references/guards.md`). Figures quoted in these files (studies, vendor reports) are never repeated in our public copy without their linked source.

## Updating

1. Clone the upstream repo into a temp folder (never into this repo) and check out the new commit.
2. `git diff <pinned>..<new> -- <the upstream paths above>`, read every changed line.
3. Copy the changed files, re-apply the edits in the table, re-run the grep for partner and tool names (`magister|omnia|ploy|truelist|supermetrics|firecrawl|dataforseo|npx|tools/|~~|\.agents/`), bump the commit here.
4. One draft PR, read by Ken before merge.
