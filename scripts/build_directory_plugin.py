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
# And nothing that names a Genos address the plugin does not declare: the directory refused that on 2026-12-14.
BAD_TEXT = ("claude mcp", "mcp add", "/mcp/", "ApiKey", "API key", "Connect your AI", "GENOS_HOOKS", "genos-tech/genos-claude-plugin`", "/plugin install", "/plugin marketplace", "@genos`", "auto-update")

# (from, to) in skills/setup/SKILL.md; each `from` must be there exactly once.
SETUP = [
    (" Any other app: the address is under Settings > Developer > Connect your AI in Genos.", ""),
    (
        "; any other Genos server (for example one added by hand as `genos` with an `Authorization: ApiKey` header) is a"
        " separate connection.",
        "; any other Genos connection was made separately.",
    ),
    (
        "Genos is connected here with an API key. This plugin adds a second Genos connection that signs in with your"
        " account, so every Genos tool would appear twice. Keep one: to use the plugin, remove the key connection with"
        " `claude mcp remove genos`; to keep the key, turn off the plugin's server in `/mcp`. A key connection does not"
        " include the `/genos:` skills.\" Ask which they want and wait for the answer; run `claude mcp remove` only after"
        " a yes.",
        "Genos is already connected here in another way, so every Genos tool would appear twice. Keep one and turn the"
        " other off in `/mcp`.\" Ask which they want to keep and wait for the answer.",
    ),
    (
        " If their work needs more tools (software: pull request tools on the `/mcp/github` address, one more connected"
        " app), say so and run `claude mcp add` only after a yes.",
        "",
    ),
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
# The same for other skills: file -> (from, to).
OTHER = {
    "weekly-review": (" If the tool is not on this address (it is on `/mcp/analytics`), skip it and say so.", " If the tool is missing, skip it and say so."),
    "html-page": ("`save_html_note` is on the `core`, `/mcp/notes` and full addresses and needs the HTML notes setting on.", "`save_html_note` needs the HTML notes setting on."),
}


def fail(msg: str) -> None:
    sys.exit(f"ERROR: {msg}")


def swap(text: str, old: str, new: str, skill: str = "setup") -> str:
    if text.count(old) != 1:
        fail(f"skills/{skill}/SKILL.md: expected once, found {text.count(old)}: {old[:70]!r}")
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
    for name, (old, new) in OTHER.items():
        path = out / f"skills/{name}/SKILL.md"
        path.write_text(swap(path.read_text(), old, new, name))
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
