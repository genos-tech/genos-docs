#!/usr/bin/env python3
"""Build the edition of the `genos` plugin for Anthropic's plugin directory (MIP-3127).

The directory takes hooks, scripts and programs only from Verified organizations. This edition has the same skills
and connector as plugins/genos-claude-plugin, and nothing that runs: no hooks, and no text that sends people to our
own marketplace (its update and role pack commands do not work for a copy from the directory).

Usage: python3 scripts/build_directory_plugin.py <out-dir>     (from the genos-docs root; <out-dir> is replaced)
Fails, and leaves <out-dir> unfinished, when a skill text it must change has moved or a file is not allowed.
"""
import json
import re
import shutil
import sys
from pathlib import Path

SRC = Path("plugins/genos-claude-plugin")
README = Path("plugin-directory/README.md")
MAX_TEXT = 500 * 1024
# The directory refuses these names anywhere in a Community plugin.
BAD_NAMES = {"claude.md", "claude.local.md", "agents.md", "hooks.json", "settings.json"}
# Text that must not survive: hooks, and the commands for our own marketplace.
BAD_TEXT = ("GENOS_HOOKS", "genos-tech/genos-claude-plugin`", "/plugin install", "/plugin marketplace", "@genos`", "auto-update")

# (from, to) in skills/setup/SKILL.md; each `from` must be there exactly once.
SETUP = [
    (
        " Then, if no `/genos:` skills are present, give the commands `/plugin marketplace add"
        " genos-tech/genos-claude-plugin` and `/plugin install genos@genos`; the person runs them.",
        "",
    ),
    (
        " in step 8 skip the `/plugin` commands (they work only in Claude Code): on claude.ai or Claude Desktop the skills"
        " come from the plugin zip (Plugins, or Customize > Plugins);",
        " on claude.ai or Claude Desktop the skills come from this plugin;",
    ),
    (" offers the Genos plugin,", ""),
    (" personal facts to keep and the skill pack for their work,", " personal facts to keep,"),
]


def fail(msg: str) -> None:
    sys.exit(f"ERROR: {msg}")


def swap(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        fail(f"skills/setup/SKILL.md: expected once, found {text.count(old)}: {old[:70]!r}")
    return text.replace(old, new)


def setup_skill(text: str) -> str:
    for old, new in SETUP:
        text = swap(text, old, new)
    # Step 8 names the role packs and their install command: end the sentence after the general pack.
    text, n = re.subn(r"(`/genos:handoff`\)) and the role pack for their work.*", r"\1.", text)
    if n != 1:
        fail(f"skills/setup/SKILL.md: the role pack sentence of step 8 matched {n} times")
    # The last step turns on auto-update for our own marketplace.
    text, n = re.subn(r"^12\. Claude Code with the plugin installed: .*\n", "", text, flags=re.M)
    if n != 1:
        fail(f"skills/setup/SKILL.md: step 12 matched {n} times")
    return text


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


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: build_directory_plugin.py <out-dir>")
    out = Path(sys.argv[1])
    if out.name != "genos":
        fail("the output folder must be named genos")
    shutil.rmtree(out, ignore_errors=True)
    (out / ".claude-plugin").mkdir(parents=True)

    manifest = json.loads((SRC / ".claude-plugin/plugin.json").read_text())
    text, n = re.subn(r" and small suggestion-only hooks \([^)]*\)", "", manifest["description"])
    if n != 1:
        fail("plugin.json: the hooks part of the description was not found")
    manifest["description"] = text
    (out / ".claude-plugin/plugin.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
    shutil.copy(SRC / ".claude-plugin/icon.png", out / ".claude-plugin/icon.png")
    shutil.copy(SRC / ".mcp.json", out / ".mcp.json")
    shutil.copy(README, out / "README.md")
    shutil.copytree(SRC / "skills", out / "skills", ignore=shutil.ignore_patterns(".DS_Store"))

    setup = out / "skills/setup/SKILL.md"
    setup.write_text(setup_skill(setup.read_text()))
    for skill in sorted(out.glob("skills/*/SKILL.md")):
        skill.write_text(quote_description(skill.read_text(), str(skill)))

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
        if rel.parts[0] == "skills":
            for bad in BAD_TEXT:
                if bad in body:
                    fail(f"{rel}: still says {bad!r}")
    if total > MAX_TEXT:
        fail(f"{total} bytes of text; the directory allows {MAX_TEXT}")
    print(f"directory edition {manifest['version']}: {len(list(out.glob('skills/*/SKILL.md')))} skills, {total} bytes of text")


if __name__ == "__main__":
    main()
