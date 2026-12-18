#!/usr/bin/env python3
"""cmo-crosspost helper. Read-only except files under $CMO_DRAFTS/crosspost/.

  python3 -I crosspost.py pending [--articles FILE] [--blog DIR]
  python3 -I crosspost.py build <slug> [--platform P ...] [--out DIR] [--tags a,b,c] [--cover URL] [--articles FILE] [--blog DIR]
  python3 -I crosspost.py mark <slug> <platform> <drafted|posted|skipped> [url]

Never posts, never calls a platform API, never touches a git repo. The only network
call is `gh api` (GET) for articles.json when --articles is not given (CMO_RUNTIME=cloud: the
genos-frontend clone next to genos-docs, else a public raw GET; no gh).
"""
import argparse, datetime, json, os, re, subprocess, sys
from pathlib import Path

SITE = "https://genosai.dev"
PLATFORMS = ["devto", "hashnode", "medium", "zenn", "note"]
EN = ["devto", "hashnode", "medium"]
JA = ["zenn", "note"]
HERE = Path(__file__).resolve().parent
DEFAULT_BLOG = HERE.parents[3] / "blog"  # marketing/blog in the run's checkout


def drafts_root():
    d = os.environ.get("CMO_DRAFTS") or os.path.expanduser("~/.local/share/genos-cmo/drafts")
    return Path(d) / "crosspost"


def load_articles(path):
    if path:
        return json.loads(Path(path).read_text())
    if os.environ.get("CMO_RUNTIME", "local") == "cloud":
        # Cloud runtime: no gh. Use the genos-frontend clone next to genos-docs, else a public raw GET.
        clone = HERE.parents[5] / "genos-frontend" / "src" / "lp" / "blog" / "articles.json"
        if clone.exists():
            return json.loads(clone.read_text())
        import urllib.request
        url = "https://raw.githubusercontent.com/genos-tech/genos-frontend/main/src/lp/blog/articles.json"
        with urllib.request.urlopen(url, timeout=30) as r:
            return json.loads(r.read().decode("utf-8"))
    out = subprocess.run(
        ["gh", "api", "repos/genos-tech/genos-frontend/contents/src/lp/blog/articles.json",
         "-H", "Accept: application/vnd.github.raw"], check=True, capture_output=True, text=True).stdout
    return json.loads(out)


def read_state():
    f = drafts_root() / "state.tsv"
    st = {}
    if f.exists():
        for line in f.read_text().splitlines():
            p = line.split("\t")
            if len(p) >= 3:
                st[(p[0], p[1])] = p[2:]
    return st


def targets(slug_lang):
    return EN if slug_lang == "en" else JA


def posts(articles, blog):
    """All posts: live (articles.json) and merged-but-not-live (files in marketing/blog)."""
    live = {a["slug"]: a for a in articles}
    items = {}
    for lang, folder in (("en", blog), ("ja", blog / "ja")):
        if not folder.is_dir():
            continue
        for f in sorted(folder.glob("*.md")):
            if f.name.lower() == "readme.md":
                continue
            slug = f.stem if lang == "en" else f.stem + "-ja"
            a = live.get(slug)
            items[slug] = {"slug": slug, "lang": lang, "file": f, "live": a is not None,
                           "published": (a or {}).get("publishedAt"), "meta": a or {},
                           "other": f.stem + "-ja" if lang == "en" else f.stem}
    return items


def cmd_pending(args):
    items = posts(load_articles(args.articles), Path(args.blog))
    st = read_state()
    print("slug\tlang\tlive\tpublishedAt\tmissing_platforms")
    for slug, it in sorted(items.items(), key=lambda kv: (kv[1]["published"] or "9999", kv[0])):
        miss = [p for p in targets(it["lang"]) if (slug, p) not in st]
        if miss:
            print(f"{slug}\t{it['lang']}\t{'yes' if it['live'] else 'no (hold canonical)'}\t{it['published'] or '-'}\t{','.join(miss)}")


# ---------- body conversion ----------

def abs_url(u):
    return SITE + u if u.startswith("/") else u


def split_post(text):
    lines = text.splitlines()
    title = next((l[2:].strip() for l in lines if l.startswith("# ")), "")
    body, on = [], False
    for l in lines:
        if not on:
            on = l.strip() == "## Article body"
            continue
        if l.startswith("## ") and l.strip() in ("## Posting notes",):
            break
        body.append(l)
    return title, "\n".join(body).strip() + "\n"


def convert_body(body, flat_flow=False):
    # flow blocks -> one line "A → B → C" in a quote, plain text in a note
    def flow(m):
        steps = [s.strip() for s in m.group(1).splitlines() if s.strip()]
        return "> " + " → ".join(steps) + "\n"
    body = re.sub(r"```flow\n(.*?)```\n?", flow, body, flags=re.S)
    body = re.sub(r"\]\((/[^)\s]*)\)", lambda m: "](" + abs_url(m.group(1)) + ")", body)
    return body


def first_image(body):
    m = re.search(r"!\[([^\]]*)\]\(([^)\s]+)\)", body)
    return (abs_url(m.group(2)), m.group(1)) if m else (None, None)


def description(body, meta):
    if meta.get("excerpt"):
        return meta["excerpt"]
    for para in re.split(r"\n\s*\n", body):
        p = para.strip()
        if p and not p.startswith(("!", "#", ">", "-", "```")):
            p = re.sub(r"\s+", " ", p)
            if len(p) <= 155:
                return p
            cut = p[:155]
            m = max(cut.rfind(". "), cut.rfind("。"))
            return cut[: m + 1] if m > 60 else cut.rsplit(" ", 1)[0] + "…"
    return ""


def clean_tag(t, ja=False):
    t = t.strip().lower()
    return re.sub(r"[^a-z0-9]", "", t) if not ja else re.sub(r"[\s#,\[\]\"']", "", t)


def footer(lang, canonical, demo):
    if lang == "en":
        return (f"\n---\n\n*I build Genos. The demo works without signing up: {demo}. "
                f"This post first appeared at [{canonical}]({canonical}).*\n")
    return (f"\n---\n\n※筆者は Genos の開発者です。ログイン不要のデモ: {demo}\n"
            f"元の記事: {canonical}\n")


def make(it, platform, tags, cover):
    title, body = split_post(it["file"].read_text())
    img, alt = first_image(body)
    cover = cover or img
    canonical = f"{SITE}/blog/{it['slug']}"
    body_md = convert_body(body)
    desc = description(body, it["meta"])
    ft = footer(it["lang"], canonical, SITE)
    hold = "" if it["live"] else ("HOLD: this post is merged in genos-docs but not in articles.json yet, so "
                                  f"{canonical} is not live. Do not post before it is.\n")
    if platform == "devto":
        fm = ["---"] + (["# " + hold.strip()] if hold else []) + [f"title: {json.dumps(title, ensure_ascii=False)}", "published: false",
              f"description: {json.dumps(desc, ensure_ascii=False)}",
              "tags: " + ", ".join(clean_tag(t) for t in tags[:4]),
              f"canonical_url: {canonical}"]
        if cover:
            fm.append(f"cover_image: {cover}")
        fm.append("---")
        return ("\n".join(fm) + "\n\n" + body_md + ft, hold)
    if platform in ("hashnode", "medium"):
        if platform == "hashnode":
            where = "Article Settings (down arrow in the editor header) → 'Are you republishing?' → 'Add Original URL'"
        else:
            where = ("'Import a story' with the post URL (sets the canonical link itself), or story settings → "
                     "Advanced → 'Customize canonical link'")
        sheet = [f"Title: {title}", f"Subtitle: {desc}", "Tags: " + ", ".join(tags[:5]),
                 f"Cover: {cover or 'none: make one'}", f"Canonical URL: {canonical}",
                 f"Set the canonical in: {where}"]
        return ("\n".join(sheet) + "\n\n=== BODY BELOW (markdown) ===\n\n" + body_md + ft, hold)
    if platform == "zenn":
        fm = ["---"] + (["# " + hold.strip()] if hold else []) + [f"title: {json.dumps(title, ensure_ascii=False)}", 'emoji: "📝"', 'type: "idea"  # product posts are idea; use tech only for an engineering write-up',
              "topics: [" + ", ".join(json.dumps(clean_tag(t, True), ensure_ascii=False) for t in tags[:5]) + "]",
              "published: false", "---"]
        return ("\n".join(fm) + "\n\n" + body_md + ft, hold)
    if platform == "note":
        plain = re.sub(r"!\[[^\]]*\]\(([^)]*)\)", "", body_md)  # picture: upload by hand
        plain = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1 (\2)", plain)
        plain = re.sub(r"^#{1,6}\s*", "■ ", plain, flags=re.M).replace("**", "")
        sheet = [f"タイトル: {title}", "ハッシュタグ: " + " ".join("#" + t for t in tags[:5]),
                 f"アイキャッチ: {cover or 'なし(用意する)'}  ← 画像を保存して手で入れる",
                 f"元記事: {canonical}"]
        return ("\n".join(sheet) + "\n\n=== 本文(プレーンテキスト) ===\n\n" + plain + ft, hold)
    raise SystemExit(f"unknown platform {platform}")


EXT = {"devto": "md", "hashnode": "md", "medium": "md", "zenn": "md", "note": "txt"}


def cmd_build(args):
    items = posts(load_articles(args.articles), Path(args.blog))
    it = items.get(args.slug)
    if not it:
        raise SystemExit(f"no such post: {args.slug}")
    tags = [t for t in (args.tags or it["meta"].get("category", "").lower().replace(" ", ",")).split(",") if t.strip()]
    if not tags:
        raise SystemExit("no tags: pass --tags a,b,c (EN: lowercase words; JA: Zenn topics in a-z0-9)")
    out = Path(args.out) if args.out else drafts_root() / args.slug
    out.mkdir(parents=True, exist_ok=True)
    plats = args.platform or targets(it["lang"])
    for p in plats:
        if p not in targets(it["lang"]):
            print(f"skip {p}: {it['lang']} post", file=sys.stderr)
            continue
        text, hold = make(it, p, tags, args.cover)
        f = out / f"{p}.{EXT[p]}"
        if hold and p in ("hashnode", "medium"):
            text = "<!-- " + hold.strip() + " -->\n\n" + text
        elif hold and p == "note":
            text = hold + "\n" + text
        f.write_text(re.sub(r"\n{3,}", "\n\n", text))
        print(f)


def cmd_mark(args):
    root = drafts_root()
    root.mkdir(parents=True, exist_ok=True)
    with open(root / "state.tsv", "a") as fh:
        fh.write("\t".join([args.slug, args.platform, args.status, datetime.date.today().isoformat(), args.url or ""]) + "\n")
    print("ok")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    for n in ("pending", "build"):
        s = sub.add_parser(n)
        s.add_argument("--articles")
        s.add_argument("--blog", default=str(DEFAULT_BLOG))
        if n == "build":
            s.add_argument("slug")
            s.add_argument("--platform", action="append")
            s.add_argument("--out")
            s.add_argument("--tags")
            s.add_argument("--cover")
    m = sub.add_parser("mark")
    m.add_argument("slug"); m.add_argument("platform", choices=PLATFORMS)
    m.add_argument("status", choices=["drafted", "posted", "skipped"]); m.add_argument("url", nargs="?")
    a = ap.parse_args()
    {"pending": cmd_pending, "build": cmd_build, "mark": cmd_mark}[a.cmd](a)


if __name__ == "__main__":
    main()
