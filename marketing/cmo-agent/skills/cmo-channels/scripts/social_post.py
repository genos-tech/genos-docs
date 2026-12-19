#!/usr/bin/env python3
"""Length and lint helper for the paste-ready X and LinkedIn posts of cmo-channels. Offline, writes nothing.

  social_post.py count x|linkedin [file|-]    print "<n> of <limit>" for the text (default: stdin). Given a draft file that has a
                                              "## Post" section with code blocks, print one line per block instead
  social_post.py lint <key> <draft file>      key is x-en, x-ja or linkedin; print one "FAIL ..." line per problem

How the length is counted:
  x         the open-source twitter-text rules (config v3, read 2026-12-19): the text is normalised (NFC), every
            link counts 23 (with or without https://, for the common endings in BARE_TLD), a character from U+0000-U+10FF, U+2000-U+200D, U+2010-U+201F or U+2032-U+2037 counts 1,
            any other character (Japanese, emoji) counts 2, the limit is 280. An emoji sequence is counted per code
            point, so it can count high but never low.
  linkedin  one per character, links in full, the limit is 3,000 (general platform help, not re-read).
Run with `python3 -I` (the callers do). Python 3.9 syntax only (the macOS system python).
"""
import re
import sys
import unicodedata

LIMITS = {"x": 280, "linkedin": 3000}
X_LINK = 23
# twitter-text config v3: these ranges weigh 1 (weight 100 of scale 100); everything else weighs 2
X_LIGHT = ((0, 4351), (8192, 8205), (8208, 8223), (8242, 8247))
# a link ends on a character that is not sentence punctuation, so "https://genosai.dev/blog/x." counts the dot
LINK = re.compile(r"https?://[^\s]*[^\s.,;:!?)\]}\"'\u2019\u201d>]", re.I)

BARE_TLD = "com|org|net|io|dev|ai|app|co|jp|me|sh|so|tech|xyz|info"
# a domain written without https:// ("github.com/x", "docs.genosai.dev"); X counts it as a link too, so a draft must not hold one
BARE = r"(?<![\w@/.-])(?:[a-z0-9-]+\.)+(?:" + BARE_TLD + r")(?![\w-])(?:/[^\s]*)?"
LINKS = re.compile("(?:" + LINK.pattern + ")|(?:" + BARE + ")", re.I)

ACCOUNT = {"x-en": ("x", "@genosaidev"), "x-ja": ("x", "@genosaidev"), "linkedin": ("linkedin", "Genos Company Page")}
FENCE = re.compile(r"^```[^\n]*\n(.*?)^```[ \t]*$", re.S | re.M)


def count(platform, text):
    text = unicodedata.normalize("NFC", text).rstrip("\n")
    if platform == "linkedin":
        return len(text)
    total = 0
    pos = 0
    for m in LINKS.finditer(text):
        total += weigh(text[pos:m.start()]) + X_LINK * 100
        pos = m.end()
    total += weigh(text[pos:])
    return -(-total // 100)  # round up


def weigh(chunk):
    w = 0
    for ch in chunk:
        cp = ord(ch)
        w += 100 if any(a <= cp <= b for a, b in X_LIGHT) else 200
    return w


def section(text, name):
    """The body of the first '## <name>...' heading up to the next '## ' heading, or None."""
    m = re.search(r"^## " + name + r"[^\n]*\n(.*?)(?=^## |\Z)", text, re.S | re.M)
    return m.group(1) if m else None


def lint(key, path):
    problems = []
    if key not in ACCOUNT:
        return ["not an X or LinkedIn channel key: " + key]
    platform, account = ACCOUNT[key]
    text = open(path, encoding="utf-8").read()
    post = section(text, "Post")
    if post is None:
        return []  # the generic lint already reports the missing section
    blocks = [b.rstrip("\n") for b in FENCE.findall(post)]
    outside = FENCE.sub("", post)
    most = 4 if platform == "x" else 1
    if not blocks:
        problems.append("the post text is not in a fenced code block under '## Post' (see draft-format.md, X and LinkedIn)")
    elif len(blocks) > most:
        problems.append("%d code blocks under '## Post', at most %d allowed (%s)" % (len(blocks), most, "an X thread is up to four posts" if platform == "x" else "one LinkedIn post, put the first comment under its own heading"))
    for i, b in enumerate(blocks, 1):
        tag = "post %d: " % i if len(blocks) > 1 else ""
        if "**" in b or "](" in b or "`" in b or re.search(r"^#{1,6}[ \t]", b, re.M):
            problems.append(tag + "Markdown in the post text (** or [text](url) or a # heading or a backtick): X and LinkedIn print it as typed")
        if re.search(r"^Title:", b, re.M):
            problems.append(tag + "a 'Title:' line in the post text: only Show HN has a title")
        if re.search(BARE, b.replace("Genos (genosai.dev)", "Genos"), re.I):  # the voice rule's first mention may stay bare
            problems.append(tag + "a link without https:// (only 'Genos (genosai.dev)' may be bare; write every other link with https://, so the length count is exact)")
        n = count(platform, b)
        if n > LIMITS[platform]:
            problems.append("%sthe text is %d long, over the limit of %d" % (tag, n, LIMITS[platform]))
    post_as = re.search(r"^Post as:[ \t]*(.+)$", outside, re.M)
    if not post_as or account not in post_as.group(1):
        problems.append("no line 'Post as: %s' under the post text" % account)
    length = re.search(r"^Length:[ \t]*(.+)$", outside, re.M)
    if not length:
        problems.append("no line 'Length: <n> of <limit>' under the post text (run channels.sh count)")
    elif blocks:
        parts = re.split(r"\bof\b", length.group(1))
        stated = [int(x) for x in re.findall(r"\d+", parts[0])]
        real = [count(platform, b) for b in blocks]
        said_limit = re.findall(r"\d+", parts[1]) if len(parts) > 1 else []
        if said_limit != [str(LIMITS[platform])]:
            problems.append("the Length line must end 'of %d' (the %s limit), it says %r" % (LIMITS[platform], platform, length.group(1)))
        if stated != real:
            problems.append("the Length line says %s, the text is %s (copy the number from channels.sh count)" % (stated, real))
    if not re.search(r"^Image:[ \t]*\S", outside, re.M):
        problems.append("no line 'Image: <path>, alt: <text>' or 'Image: none' under the post text")
    ken = section(text, "Ken does")
    if ken is not None:
        if account not in ken:
            problems.append("'## Ken does' does not name the account to post as (%s)" % account)
        if re.search(r"own account", ken, re.I):
            problems.append("'## Ken does' says 'own account': X and LinkedIn go out as the Genos accounts")
    return ["FAIL (%s): %s" % (key, p) for p in problems]


def main(argv):
    if len(argv) >= 3 and argv[1] == "count" and argv[2] in LIMITS:
        src = argv[3] if len(argv) > 3 else "-"
        text = sys.stdin.read() if src == "-" else open(src, encoding="utf-8").read()
        post = section(text, "Post")
        blocks = FENCE.findall(post) if post is not None else []
        for chunk in (blocks or [text]):
            print("%d of %d" % (count(argv[2], chunk), LIMITS[argv[2]]))
        return 0
    if len(argv) == 4 and argv[1] == "lint":
        out = lint(argv[2], argv[3])
        if out:
            print("\n".join(out))
        return 0
    sys.stderr.write(__doc__.split("How the length")[0])
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
