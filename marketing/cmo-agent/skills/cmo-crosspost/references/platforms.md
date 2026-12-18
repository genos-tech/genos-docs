# Platform rules, with where each was read (2026-12-18)

"Not stated" means the platform's own page was read (or could not be read) and says nothing; it never means "not supported". Re-read a page before relying on it: these services change. Sources that could not be opened say so.

## dev.to (English)
Source: [dev.to editor guide](https://dev.to/p/editor_guide) and [Forem API v1](https://developers.forem.com/api/v1).
- Front matter fields: `title`, `published`, `description`, `tags`, `canonical_url`, `cover_image`, `series`.
- Canonical: "canonical_url: link for the canonical version of the content" (editor guide). API: "If this post was originally published elsewhere, specify the canonical URL to maintain SEO integrity."
- Tags: "max of four tags, needs to be comma-separated". Allowed characters: not stated (the script writes lowercase letters and digits only).
- Cover: "accepts a URL (best size is 1000 x 420)". Title length: not stated.
- Draft: `published: false` (the script always writes false).

## Hashnode (English)
Source: [How to Set a Canonical Link](https://docs.hashnode.com/help-center/hashnode-editor/how-to-set-a-canonical-link) and [support article](https://support.hashnode.com/en/articles/6556971-how-to-set-a-canonical-link), found by search; the page fetch failed on 2026-12-18 (DNS), so the wording below is from the search summary, not a verbatim read.
- Canonical is set in the editor: header down arrow → Article Settings (or Draft Settings) → "Are you republishing?" → "Add Original URL".
- Tag count, cover size, title and subtitle limits, markdown flavour: not read. The draft gives up to 5 tags; check them in the editor.

## Medium (English)
Source: [Set a canonical link](https://help.medium.com/hc/en-us/articles/360033930293-Set-a-canonical-link) and [Importing a post](https://help.medium.com/hc/en-us/articles/214550207-Import-post), from search results (the help centre refused the fetch, HTTP 403, on 2026-12-18); and the archived [Medium API docs](https://github.com/Medium/medium-api-docs), which say the API "is no longer supported" (read verbatim).
- Canonical: the import tool sets the source as the canonical link; otherwise story settings → Advanced → Customize canonical link, then Publish. Only the author can set it.
- The archived API's `canonicalUrl`: "The original home of this content, if it was originally published elsewhere." Not used by the skill (no API call is made).
- Tags: the archived API says "Only the first three will be used"; the editor's own limit was not read. The draft lists up to 5 with the strongest three first.
- Import needs the post to be live at its URL. Pasting markdown into the editor: not stated; paste the body as rich text from a rendered preview if the markdown shows raw.

## Zenn (Japanese)
Source: [Zenn CLI guide](https://zenn.dev/zenn/articles/zenn-cli-guide) and [Markdown guide](https://zenn.dev/zenn/articles/markdown-guide), read verbatim.
- Front matter: `title`, `emoji` ("1文字だけ"), `type` (`tech` or `idea`), `topics`, `published` (false = draft), `published_at`.
- Canonical / original-source field: not stated in either guide. The skill writes a plain "元の記事:" link at the end instead.
- Article topics limit and title limit: not stated (the 5-topic limit in the guide is for books). The script writes at most 5.
- Images: `![](https://URL)` works with an external URL; a caption is `*text*` under it. Slug (if a file is used): 12 to 50 characters of `a-z0-9`, `-`, `_`.
- Product posts are `type: "idea"`; use `tech` only for an engineering write-up.

## note (Japanese)
Source: note's help centre refused the fetch (HTTP 403) on 2026-12-18. Everything below is "not stated".
- Canonical URL, markdown input, hashtag limit, eyecatch size: not read. The draft is plain text with the title and hashtags on top; the picture is saved and added by hand; the link back is a plain line at the end.
- Open item for Ken: confirm in note's editor whether it takes pasted markdown, and how many hashtags it allows.
