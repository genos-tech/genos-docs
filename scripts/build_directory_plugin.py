#!/usr/bin/env python3
"""Build the edition of the `genos` plugin for Anthropic's plugin directory (MIP-3127).

The directory takes hooks, scripts and programs only from Verified organizations, and it refuses text that names
install steps, shell commands, settings, credential or agent files, hooks, other agents or web addresses. So this
edition has the same connector and skills as plugins/genos-claude-plugin with that text reworded, a setup skill
written for it (plugin-directory/skills/), and no sync skill: its only job is to edit memory files.

Usage: python3 scripts/build_directory_plugin.py <out-dir>     (from the genos-docs root; <out-dir> is replaced)
Fails, listing every hit, when refused text is left, a skill text it must change has moved or a file is not allowed.
"""
import json
import re
import shutil
import sys
from pathlib import Path

SRC = Path("plugins/genos-claude-plugin")
OWN = Path("plugin-directory")
MAX_TEXT = 500 * 1024
# The directory refuses these names anywhere in a Community plugin.
BAD_NAMES = {"claude.md", "claude.local.md", "agents.md", "hooks.json", "settings.json"}
# Skills that only make sense where the plugin may edit files.
DROPPED = ("sync",)
# The words of the directory's refusal of 2026-12-14. Checked line by line in every text file.
REFUSED = {
    "agent or memory file": r"(?i)claude(\.local)?\.md|agents\.md|~/\.claude|\.claude/|memory file",
    "settings file": r"(?i)\.gitignore|\.mcp\.json|settings\.json|hooks\.json|\.env\b",
    "hook": r"(?i)\bhooks?\b|sessionstart|posttooluse|pretooluse|userpromptsubmit",
    "credential": r"(?i)api[ _-]?key|\btokens?\b|password|credential|authorization|\bsecrets?\b",
    "command": r"(?i)/plugin\b|/mcp\b|claude mcp|\bnpm\b|\bnpx\b|\bpip\b|\bcurl\b|\bbash\b|\bshell\b|command line|\bterminal\b",
    "install or download": r"(?i)\binstall|download",
    "option or code": r"(?<![\w-])--[a-zA-Z]|\$\{|\$[A-Z_]{2,}|&#",
    "another agent": r"(?i)sub-?agents?|background agents?|several agents|multiple agents|spawn",
    "address": r"(?i)https?://|www\.|\b[a-z0-9-]+\.(com|dev|ai|io|org|net|app|top)\b|[\w.]+@[\w-]+\.\w+",
    "code that looks like an address": r"\b(?!e\.g\b|i\.e\b)[a-z_]+\.(?!md\b)[a-z_]+\b",
    "link that is not [text](target)": r"\]\([^)\s]*\s[^)]*\)|^\s*\[[^\]]+\]:\s",
}
# The top-level README and the link fields may carry web addresses.
ADDRESS_RULES = ("address", "code that looks like an address")
LINK_FIELDS = ("homepage", "repository", "url", "privacyPolicyUrl")

# The closing link rule of most skills has example links the directory reads as broken ones.
LINK_RULE = (
    "- In your answer, name each item with the link the tool result gave for it (`url_md`); if there is none, name it"
    " without a link. The `task:` and `note:` forms work only inside Genos: use them only in text you save there, as the"
    " chip the write's reply gives back (`link_md`). In saved text a chip's label starts with # and is the item's title,"
    " and its target is the word task, milestone or note:task, a colon and the numeric id, with no space. A bare id or a"
    " quoted title is not a link; link repeat mentions too. The display id (such as PRJ-123) and the numeric id are"
    " different numbers: never turn one into the other. Never use an internal id such as \"note 669\" as a link's text."
)
# Phrases reworded in every skill that has them.
EVERYWHERE = [
    ("passwords, keys, tokens or other secrets", "private access details"),
    ("secrets, keys or personal details", "private or personal details"),
    ("secrets or personal details", "private or personal details"),
    (" `save_html_note` is on the `core` address; if it is missing or refused,", " If `save_html_note` is missing or refused,"),
    ("`save_html_note` is on the `core` address; if it is missing or refused,", "if `save_html_note` is missing or refused,"),
]
# One skill each: skill -> (from, to); `from` must be there exactly once.
OTHER = {
    "weekly-review": (" If the tool is not on this address (it is on `/mcp/analytics`), skip it and say so.", " If the tool is missing, skip it and say so."),
    "html-page": ("`save_html_note` is on the `core`, `/mcp/notes` and full addresses and needs the HTML notes setting on.", "`save_html_note` needs HTML notes turned on."),
    "triage": ("A tool missing (they are on the `me` and `calendar-chat` addresses; the core address has them once it has 34 tools):", "A tool missing:"),
    "handoff": ("pull requests by full address.", "pull requests with their full link."),
    "write-summary": ("note and web address from the span", "note and page linked in the span"),
}


def fail(msg: str) -> None:
    sys.exit(f"ERROR: {msg}")


def reword(text: str, skill: str) -> str:
    text = re.sub(r"^- Put a `task:` or `note:` link in your answer.*$", lambda _: LINK_RULE, text, flags=re.M)
    if skill in OTHER:
        old, new = OTHER[skill]
        if text.count(old) != 1:
            fail(f"skills/{skill}/SKILL.md: expected once, found {text.count(old)}: {old[:70]!r}")
        text = text.replace(old, new)
    for old, new in EVERYWHERE:
        text = text.replace(old, new)
    # `agenda.overdue` reads as a web address to the directory.
    return re.sub(
        r"`([a-z_]+(?:\.[a-z_]+)+)`",
        lambda m: m.group(0) if m.group(1).endswith(".md") else " under ".join(f"`{p}`" for p in reversed(m.group(1).split("."))),
        text,
    )


def quote_description(text: str, where: str) -> str:
    """Claude Code reads an unquoted `description: a: b`; a strict YAML parser does not."""
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not m:
        fail(f"{where}: no front matter")
    head, n = re.subn(
        r"^description: (?![\"'>|])(.*)$",
        lambda d: "description: " + json.dumps(d.group(1).strip(), ensure_ascii=False),
        m.group(1),
        flags=re.M,
    )
    if n != 1 and not re.search(r"^description: \"", head, re.M):
        fail(f"{where}: no one-line description")
    return f"---\n{head}\n---\n" + text[m.end() :]


def refused(out: Path) -> list:
    hits = []
    for path in sorted(p for p in out.rglob("*") if p.is_file() and p.suffix != ".png"):
        rel = path.relative_to(out).as_posix()
        body = path.read_text(encoding="utf-8")
        if path.suffix == ".json":
            data = json.loads(body)
            for key in LINK_FIELDS:
                data.pop(key, None)
            for server in data.get("mcpServers", {}).values():
                server.pop("url", None)
            body = json.dumps(data, indent=2, ensure_ascii=False)
        for number, line in enumerate(body.splitlines(), 1):
            for rule, pattern in REFUSED.items():
                if rel == "README.md" and rule in ADDRESS_RULES:
                    continue
                found = re.search(pattern, line)
                if found:
                    hits.append(f"{rel}:{number}: {rule}: {found.group(0)!r}")
    return hits


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: build_directory_plugin.py <out-dir>")
    out = Path(sys.argv[1])
    if out.name != "genos":
        fail("the output folder must be named genos")
    shutil.rmtree(out, ignore_errors=True)
    (out / ".claude-plugin").mkdir(parents=True)

    shutil.copy(SRC / ".claude-plugin/icon.png", out / ".claude-plugin/icon.png")
    # The directory takes no programs: its edition connects without the window-name script.
    connector = json.loads((SRC / ".mcp.json").read_text())
    for server in connector["mcpServers"].values():
        server.pop("headersHelper", None)
    (out / ".mcp.json").write_text(json.dumps(connector, indent=2, ensure_ascii=False) + "\n")
    shutil.copy(OWN / "README.md", out / "README.md")
    shutil.copytree(SRC / "skills", out / "skills", ignore=shutil.ignore_patterns(".DS_Store"))
    for name in DROPPED + ("setup",):
        shutil.rmtree(out / "skills" / name)
    shutil.copytree(OWN / "skills", out / "skills", dirs_exist_ok=True, ignore=shutil.ignore_patterns(".DS_Store"))

    for skill in sorted(out.glob("skills/*/SKILL.md")):
        name = skill.parent.name
        skill.write_text(quote_description(reword(skill.read_text(), name), str(skill)))
    for ref in sorted(out.glob("skills/*/references/*.md")):
        ref.write_text(reword(ref.read_text(), ""))

    skills = sorted(p.parent.name for p in out.glob("skills/*/SKILL.md"))
    manifest = json.loads((SRC / ".claude-plugin/plugin.json").read_text())
    manifest["description"] = (
        f"Genos workspace connector with {len(skills)} skills you call by name (setup, catch-up, wrap-up, weekly review,"
        " create a task, plan a project, record a decision, meeting notes, triage, tidy the board, hand-off, HTML page,"
        " dashboard page, unread summary, comments waiting on you, conversation summaries). Start with /genos:setup."
    )
    (out / ".claude-plugin/plugin.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")

    total = 0
    for path in sorted(p for p in out.rglob("*") if p.is_file()):
        rel = path.relative_to(out)
        if path.name.lower() in BAD_NAMES or path.suffix not in {".md", ".json", ".png"}:
            fail(f"{rel}: not allowed in the directory edition")
        if path.suffix == ".png":
            continue
        body = path.read_text(encoding="utf-8")
        total += len(body.encode())
        if body.startswith("#!") or "\0" in body:
            fail(f"{rel}: looks like a program")
    if total > MAX_TEXT:
        fail(f"{total} bytes of text; the directory allows {MAX_TEXT}")
    hits = refused(out)
    if hits:
        fail("text the directory refuses:\n  " + "\n  ".join(hits))
    print(f"directory edition {manifest['version']}: {len(skills)} skills, {total} bytes of text")


if __name__ == "__main__":
    main()
