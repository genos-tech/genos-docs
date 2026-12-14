#!/usr/bin/env python3
"""Build the Claude plugins from skills/, so the plugins never drift from the source (MIP-1648, MIP-2051).

Source layout under skills/:
  skills/<name>/SKILL.md           NOT ALLOWED any more: the rule-book skills (genos-workflow, genos-product-team,
                                   genos-setup) were retired in MIP-2035. Every skill lives in a pack folder.
  skills/genos/<skill>/SKILL.md              general pack     -> plugins/genos-claude-plugin  (plugin `genos`)
  skills/genos-engineering/<skill>/SKILL.md  engineer pack    -> plugins/genos-engineering
  skills/genos-product/<skill>/SKILL.md      product pack     -> plugins/genos-product
  skills/genos-<role>/<skill>/SKILL.md       role packs (wave 2, MIP-2034) -> plugins/genos-<role>:
                                             designer, sales, marketing, support, research, teaching, student, founder
  skills/_shared/*.md              templates (completion comment, decision record, findings note, task body).
                                   Copied into references/ of EVERY skill at build time: a skill uploaded
                                   on its own to claude.ai cannot reach a sibling folder.
  skills/rules/genos.md            the core-rules paragraph (MIP-2050); not built into a plugin.
The plugin skills/ folders are generated: edit the source, run this script, commit both.

Checks on every skill (an error stops the build; exit 1):
  - frontmatter holds only `name` and `description` (claude.ai refuses any other key)
  - description is present and under 1536 characters (the listing cuts it there)
  - name equals the folder name and is unique across packs; body is at most 50 lines
    (`setup`: 80); the body has a `## Never` section; no own references/ file shadows a _shared file.
  - no skill folder sits directly under skills/ (it must be in a pack folder).

Modes:
  sync_plugin_skills.py                 copy skills/ into the plugins, prune generated files with no source.
  sync_plugin_skills.py --check         change nothing; ::warning for every drift (exit 0, warn-only like
                                        scripts/check_core_rules.py) but ::error and exit 1 for a failed check.
  sync_plugin_skills.py --validate      run the checks only.
  sync_plugin_skills.py --standalone Z  write a zip of the skills for hand copies: every skill folder is
                                        named `genos-<name>` and its `name:` line is rewritten to match.
  sync_plugin_skills.py --list-plugins  print `<source dir> <public name>` for each plugin that has skills.
"""

from __future__ import annotations

import argparse
import filecmp
import re
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
PLUGINS = ROOT / "plugins"
SHARED = SKILLS / "_shared"
# The rules block `/genos:setup` writes into a member's memory file, and every line it has ever had.
# `/genos:sync` reads the second to tell the plugin's old text from the member's own (MIP-3272).
RULES_TEMPLATE = SKILLS / "genos" / "setup" / "references" / "rules-template.md"
RULES_HISTORY = RULES_TEMPLATE.with_name("rules-history.md")
RULES_HISTORY_HEAD = """# Every line the rules template has had

Generated: `python3 scripts/sync_plugin_skills.py` adds new lines and never removes one. Do not edit by hand.
A line in a person's rules block that is here is the plugin's text, current or old. Any other line is theirs.

```text
"""
SKIP_NAMES = {"__pycache__", ".DS_Store"}

GENERAL_PLUGIN = "genos-claude-plugin"  # the `genos` plugin: its folder keeps the old name
# pack folder under skills/ -> plugin folder under plugins/
PACKS = {
    "genos": GENERAL_PLUGIN,
    "genos-engineering": "genos-engineering",
    "genos-product": "genos-product",
    "genos-designer": "genos-designer",
    "genos-sales": "genos-sales",
    "genos-marketing": "genos-marketing",
    "genos-support": "genos-support",
    "genos-research": "genos-research",
    "genos-teaching": "genos-teaching",
    "genos-student": "genos-student",
    "genos-founder": "genos-founder",
}
# plugin folder -> name in the marketplace and in the public repo (plugins/<name>/)
PUBLIC_NAMES = {GENERAL_PLUGIN: "genos", **{p: p for p in PACKS.values() if p != GENERAL_PLUGIN}}
NOT_SKILL_DIRS = {"_shared", "rules"}

ALLOWED_KEYS = {"name", "description"}
MAX_DESCRIPTION = 1535  # "under 1,536 characters"
BODY_LIMIT = 50
BODY_LIMITS = {"setup": 80}
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
KEY_RE = re.compile(r"^([A-Za-z0-9_-]+):(.*)$")
# MIP-3229: a `task:` / `note:` chip opens only inside Genos, and a model follows the form it reads first.
# So a line that teaches a chip names the answer's web address (`url_md`) before it, and a line about the
# answer itself names no chip.
CHIP_PATTERN_RE = re.compile(r"\]\((?:task|note:task|note:personal|milestone):[<{\d]")
ANSWER_LINE_RE = re.compile(r"Say the link|what you saved|Answer in one line", re.IGNORECASE)


class Skill:
    def __init__(self, path: Path, plugin: str, pack: str) -> None:
        self.path = path  # the skill folder
        self.plugin = plugin  # plugin folder name
        self.pack = pack
        self.name = path.name

    @property
    def rel(self) -> str:
        return self.path.relative_to(SKILLS).as_posix()


def _visible(path: Path, base: Path) -> bool:
    # Test the path relative to base, never the absolute one: a checkout under a dot folder
    # (~/.claude/worktrees/..., ~/.cache/...) must not look empty (MIP-1929).
    return not any(part in SKIP_NAMES or part.startswith(".") for part in path.relative_to(base).parts)


def all_skills() -> list[Skill]:
    out: list[Skill] = []
    if not SKILLS.is_dir():
        return out
    for d in sorted(p for p in SKILLS.iterdir() if p.is_dir() and p.name not in NOT_SKILL_DIRS):
        if d.name in PACKS:
            for s in sorted(p for p in d.iterdir() if p.is_dir() and (p / "SKILL.md").is_file()):
                out.append(Skill(s, PACKS[d.name], d.name))
    return out


def stray_skill_folders() -> list[Path]:
    """Skill folders directly under skills/ (not in a pack). They are never built, so they are an error."""
    if not SKILLS.is_dir():
        return []
    return sorted(
        d for d in SKILLS.iterdir()
        if d.is_dir() and d.name not in NOT_SKILL_DIRS and d.name not in PACKS and (d / "SKILL.md").is_file()
    )


def shared_files() -> list[Path]:
    if not SHARED.is_dir():
        return []
    return sorted(p for p in SHARED.glob("*.md") if p.is_file())


def parse_skill_md(text: str) -> tuple[dict[str, str], list[str], list[str]]:
    """(frontmatter key -> value, body lines, problems). A small strict parser: no YAML library needed."""
    problems: list[str] = []
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}, lines, ["SKILL.md does not start with a --- frontmatter line"]
    end = next((i for i in range(1, len(lines)) if lines[i].strip() == "---"), None)
    if end is None:
        return {}, lines, ["frontmatter is not closed with a --- line"]
    fm: dict[str, str] = {}
    key: str | None = None
    for raw in lines[1:end]:
        if not raw.strip():
            continue
        m = KEY_RE.match(raw)
        if m:
            key = m.group(1)
            if key in fm:
                problems.append(f"frontmatter key `{key}` appears twice")
            fm[key] = m.group(2).strip()
        elif raw[0] in " \t" and key is not None:
            fm[key] = (fm[key] + " " + raw.strip()).strip()
        else:
            problems.append(f"frontmatter line is not `key: value`: {raw.strip()[:40]}")
    for k, v in list(fm.items()):
        if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'":
            fm[k] = v[1:-1]
    body = lines[end + 1 :]
    while body and not body[0].strip():
        body.pop(0)
    while body and not body[-1].strip():
        body.pop()
    return fm, body, problems


def link_order_errors(skill: Skill) -> list[str]:
    """MIP-3229: the answer's web address comes before the chip, in every skill file."""
    errors: list[str] = []
    for path in sorted(skill.path.rglob("*.md")):
        if path == RULES_HISTORY:  # old wording, kept so that sync can recognise it; no skill follows it
            continue
        where = f"skills/{path.relative_to(SKILLS).as_posix()}"
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            chip = CHIP_PATTERN_RE.search(line)
            if ANSWER_LINE_RE.search(line) and (chip or "link_md" in line):
                errors.append(f"{where}: line {number} tells the answer to use a chip; use `url_md`")
            elif chip and line.startswith("- ") and "url_md" not in line[: chip.start()]:
                errors.append(f"{where}: line {number} shows a chip before `url_md`; name the answer's "
                              "web address first")
    return errors


def validate_skill(skill: Skill, shared_names: set[str]) -> list[str]:
    where = f"skills/{skill.rel}/SKILL.md"
    fm, body, problems = parse_skill_md((skill.path / "SKILL.md").read_text(encoding="utf-8"))
    errors = [f"{where}: {e}" for e in problems]
    extra = sorted(set(fm) - ALLOWED_KEYS)
    if extra:
        errors.append(f"{where}: frontmatter key(s) {', '.join(extra)} not allowed; only name and description "
                      "(claude.ai refuses any other key)")
    for required in sorted(ALLOWED_KEYS - set(fm)):
        errors.append(f"{where}: frontmatter has no `{required}`")
    desc = fm.get("description", "")
    if "description" in fm and not desc.strip():
        errors.append(f"{where}: description is empty")
    if len(desc) > MAX_DESCRIPTION:
        errors.append(f"{where}: description is {len(desc)} characters; it must be under 1536")
    if "name" in fm and fm["name"] != skill.name:
        errors.append(f"{where}: name `{fm['name']}` must equal the folder name `{skill.name}`")
    if not NAME_RE.match(skill.name) or len(skill.name) > 64:
        errors.append(f"{where}: folder name `{skill.name}` must be lower case words joined by hyphens, "
                      "up to 64 characters")
    limit = BODY_LIMITS.get(skill.name, BODY_LIMIT)
    if len(body) > limit:
        errors.append(f"{where}: body is {len(body)} lines; the limit is {limit}. Move detail to references/")
    if not any(re.match(r"^##\s+Never\s*$", line) for line in body):
        errors.append(f"{where}: no `## Never` section (the four standard guardrails)")
    own = skill.path / "references"
    if own.is_dir():
        for p in own.iterdir():
            if p.name in shared_names:
                errors.append(f"{where}: references/{p.name} shadows the shared file skills/_shared/{p.name}")
    return errors + link_order_errors(skill)


def fenced_lines(path: Path) -> list[str]:
    """The non-blank lines inside the file's ```text fences, without surrounding spaces."""
    if not path.is_file():
        return []
    blocks = re.findall(r"^```text\n(.*?)^```", path.read_text(encoding="utf-8"), re.M | re.S)
    return [line.strip() for block in blocks for line in block.splitlines() if line.strip()]


def unrecorded_rule_lines() -> list[str]:
    known = set(fenced_lines(RULES_HISTORY))
    return [line for line in dict.fromkeys(fenced_lines(RULES_TEMPLATE)) if line not in known]


def record_rules() -> str | None:
    """Append the template's new lines to the history. Never removes one."""
    new = unrecorded_rule_lines()
    if not new or not fenced_lines(RULES_HISTORY):
        return None
    lines = fenced_lines(RULES_HISTORY) + new
    RULES_HISTORY.write_text(RULES_HISTORY_HEAD + "\n".join(lines) + "\n```\n", encoding="utf-8")
    return f"recorded {len(new)} new rules line(s) in {RULES_HISTORY.name}"


def validate(*, history_complete: bool = True) -> list[str]:
    errors: list[str] = []
    skills = all_skills()
    shared_names = {p.name for p in shared_files()}
    for s in skills:
        errors += validate_skill(s, shared_names)
    seen: dict[str, str] = {}
    for s in skills:
        if s.name in seen:
            errors.append(f"skills/{s.rel}: skill name `{s.name}` is also used by skills/{seen[s.name]} "
                          "(names must be unique across packs)")
        seen[s.name] = s.rel
    for d in stray_skill_folders():
        errors.append(f"skills/{d.name}/SKILL.md: a skill belongs in a pack folder (skills/<pack>/{d.name}/), "
                      f"one of: {', '.join(sorted(PACKS))}. Rule-book skills were retired (MIP-2035)")
    if RULES_TEMPLATE.is_file() and not fenced_lines(RULES_HISTORY):
        errors.append(f"{RULES_HISTORY.relative_to(ROOT).as_posix()}: missing or unreadable; restore it from git "
                      "(it holds old lines that today's template cannot give back)")
        return errors
    unrecorded = unrecorded_rule_lines() if history_complete else []
    if unrecorded:
        errors.append(f"{RULES_HISTORY.relative_to(ROOT).as_posix()}: {len(unrecorded)} line(s) of the rules template are not "
                      "recorded; run `python3 scripts/sync_plugin_skills.py`")
    for pack in PACKS:
        if (SKILLS / pack / "SKILL.md").is_file():
            errors.append(f"skills/{pack}/SKILL.md: a pack folder holds skills in sub-folders, not a SKILL.md")
    return errors


def source_files() -> dict[str, dict[str, Path]]:
    """plugin folder -> {path relative to plugin skills/ -> source file}, shared templates included."""
    out: dict[str, dict[str, Path]] = {}
    shared = shared_files()
    for skill in all_skills():
        files = out.setdefault(skill.plugin, {})
        for path in sorted(skill.path.rglob("*")):
            if not path.is_file() or not _visible(path, SKILLS):
                continue
            files[path.relative_to(skill.path.parent).as_posix()] = path
        for sp in shared:
            files.setdefault(f"{skill.name}/references/{sp.name}", sp)
    return out


def plugin_skills_dir(plugin: str) -> Path:
    return PLUGINS / plugin / "skills"


def target_files(plugin: str) -> dict[str, Path]:
    base = plugin_skills_dir(plugin)
    if not base.exists():
        return {}
    return {p.relative_to(base).as_posix(): p for p in sorted(base.rglob("*")) if p.is_file() and _visible(p, base)}


def plugin_names(src: dict[str, dict[str, Path]]) -> list[str]:
    return sorted(set(src) | {n for n in PACKS.values() if (PLUGINS / n).is_dir()})


def differences(plugin: str, src: dict[str, Path]) -> tuple[list[str], list[str], list[str]]:
    """(missing in plugin, changed in plugin, extra in plugin)."""
    dst = target_files(plugin)
    missing = sorted(k for k in src if k not in dst)
    extra = sorted(k for k in dst if k not in src)
    changed = sorted(k for k in src if k in dst and not filecmp.cmp(src[k], dst[k], shallow=False))
    return missing, changed, extra


def sync() -> list[str]:
    """Validate, copy and prune. Returns a human line per action taken."""
    errors = validate(history_complete=False)
    if errors:
        raise SystemExit("error: refusing to build, fix these first:\n  " + "\n  ".join(errors))
    recorded = record_rules()
    src_all = source_files()
    if not any(src_all.values()):
        # An empty source set is never a real state: refuse to prune the plugins against it.
        raise SystemExit("error: no shareable skill files found under skills/; refusing to remove anything")
    actions: list[str] = [recorded] if recorded else []
    for plugin in plugin_names(src_all):
        src = src_all.get(plugin, {})
        base = plugin_skills_dir(plugin)
        missing, changed, extra = differences(plugin, src)
        for rel in missing + changed:
            dest = base / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src[rel], dest)
            actions.append(f"{'copied' if rel in missing else 'updated'} plugins/{plugin}/skills/{rel}")
        for rel in extra:
            (base / rel).unlink()
            actions.append(f"removed plugins/{plugin}/skills/{rel} (no source under skills/ any more)")
        if base.exists():  # drop folders left empty by the removals
            for d in sorted(base.rglob("*"), reverse=True):
                if d.is_dir() and not any(d.iterdir()):
                    d.rmdir()
            if not any(base.iterdir()):
                base.rmdir()
    if not actions:
        actions.append("plugin skills already match skills/")
    return actions


def _annotate_errors(errors: list[str]) -> None:
    for e in errors:
        print(f"::error file={e.split(':', 1)[0]},title=skill check failed::{e}")


def check() -> int:
    errors = validate()
    _annotate_errors(errors)
    src_all = source_files()
    clean = True
    for plugin in plugin_names(src_all):
        missing, changed, extra = differences(plugin, src_all.get(plugin, {}))
        where = f"plugins/{plugin}/skills"
        if not (missing or changed or extra):
            continue
        clean = False
        for rel in missing:
            print(f"::warning file={where}/{rel},title=plugin skill missing::The plugin is missing {rel}. "
                  "Run scripts/sync_plugin_skills.py and commit the result.")
        for rel in changed:
            print(f"::warning file={where}/{rel},title=plugin skill out of step::The source of {rel} differs from "
                  "the plugin copy. Run scripts/sync_plugin_skills.py and commit the result.")
        for rel in extra:
            print(f"::warning file={where}/{rel},title=plugin file has no source::{where}/{rel} has no source "
                  "under skills/. Run scripts/sync_plugin_skills.py to remove it.")
    if clean:
        print("plugins/*/skills matches skills/ (every shareable file)")
    return 1 if errors else 0  # drift is warn-only; a failed skill check is a real error


def build_standalone(out: Path) -> list[str]:
    """Zip the skills with `genos-<name>` folder and skill names. Returns the folder names."""
    errors = validate()
    if errors:
        raise SystemExit("error: refusing to build, fix these first:\n  " + "\n  ".join(errors))
    src_all = source_files()
    entries: dict[str, Path] = {}
    names: list[str] = []
    for skill in all_skills():
        folder = skill.name if skill.name.startswith("genos-") else f"genos-{skill.name}"
        names.append(folder)
        for rel, path in src_all[skill.plugin].items():
            head, _, tail = rel.partition("/")
            if head == skill.name:
                entries[f"{folder}/{tail}"] = path
    if not names:
        raise SystemExit("error: no skills under skills/<pack>/; nothing to put in the standalone zip")
    out.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out, "w") as z:
        for arc in sorted(entries):
            data = entries[arc].read_bytes()
            if arc.endswith("/SKILL.md") and arc.count("/") == 1:
                folder = arc.split("/", 1)[0]
                data = re.sub(rb"(?m)^name:.*$", b"name: " + folder.encode(), data, count=1)
                data = re.sub(rb"\.\./(?!genos-)([a-z0-9-]+)/", rb"../genos-\1/", data)
            info = zipfile.ZipInfo(arc, date_time=(2020, 1, 1, 0, 0, 0))  # fixed time: same input, same zip
            info.external_attr = 0o644 << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data)
    return sorted(names)


def list_plugins() -> list[str]:
    src_all = source_files()
    return [f"{p} {PUBLIC_NAMES.get(p, p)}" for p in plugin_names(src_all) if src_all.get(p)]


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="report differences only; never write")
    mode.add_argument("--validate", action="store_true", help="run the skill checks only")
    mode.add_argument("--standalone", metavar="ZIP", help="write the standalone zip with genos-<name> skill names")
    mode.add_argument("--list-plugins", action="store_true", help="print the plugins that have skills")
    args = ap.parse_args(argv)
    if args.check:
        return check()
    if args.validate:
        errors = validate()
        _annotate_errors(errors)
        if not errors:
            print("all skills pass the checks")
        return 1 if errors else 0
    if args.standalone:
        for name in build_standalone(Path(args.standalone)):
            print(f"added {name}")
        return 0
    if args.list_plugins:
        print("\n".join(list_plugins()))
        return 0
    for line in sync():
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
