#!/usr/bin/env python3
"""Copy the shareable skills into the Claude plugin, so the plugin never drifts from skills/ (MIP-1648).

Source of truth: every folder under skills/ that holds a SKILL.md (genos-workflow, genos-product-team,
genos-setup, ...). Target: plugins/genos-claude-plugin/skills/<same name>/, which is what the plugin ships.
The target is generated: edit the skill under skills/, then run this script and commit both.

Modes:
  sync_plugin_skills.py           copy skills/ into the plugin and remove any generated file that no longer
                                  has a source (a skill that was renamed or deleted).
  sync_plugin_skills.py --check   change nothing; print a GitHub Actions annotation for every difference.
                                  It always exits 0 (warn-only, like scripts/check_core_rules.py), so it can
                                  run in CI without blocking a merge.

Only skills/<name>/ folders with a SKILL.md are copied. skills/README.md and skills/CHANGELOG.md are not
plugin content. Hidden files and __pycache__ are skipped.
"""

from __future__ import annotations

import argparse
import filecmp
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
PLUGIN_SKILLS = ROOT / "plugins" / "genos-claude-plugin" / "skills"
SKIP_NAMES = {"__pycache__", ".DS_Store"}


def skill_dirs() -> list[Path]:
    return sorted(p for p in SKILLS.iterdir() if p.is_dir() and (p / "SKILL.md").is_file())


def source_files() -> dict[str, Path]:
    """Relative path under plugin skills/ -> source file, for every shareable skill."""
    out: dict[str, Path] = {}
    for skill in skill_dirs():
        for path in sorted(skill.rglob("*")):
            # Test the path relative to skills/, never the absolute one: a checkout under a dot
            # folder (~/.claude/worktrees/..., ~/.cache/...) must not look empty (MIP-1929).
            rel_parts = path.relative_to(SKILLS).parts
            if not path.is_file() or any(part in SKIP_NAMES or part.startswith(".") for part in rel_parts):
                continue
            out[path.relative_to(SKILLS).as_posix()] = path
    return out


def target_files() -> dict[str, Path]:
    if not PLUGIN_SKILLS.exists():
        return {}
    return {
        p.relative_to(PLUGIN_SKILLS).as_posix(): p
        for p in sorted(PLUGIN_SKILLS.rglob("*"))
        if p.is_file() and not any(part in SKIP_NAMES or part.startswith(".") for part in p.relative_to(PLUGIN_SKILLS).parts)
    }


def differences() -> tuple[list[str], list[str], list[str]]:
    """(missing in plugin, changed in plugin, extra in plugin)."""
    src, dst = source_files(), target_files()
    missing = sorted(k for k in src if k not in dst)
    extra = sorted(k for k in dst if k not in src)
    changed = sorted(k for k in src if k in dst and not filecmp.cmp(src[k], dst[k], shallow=False))
    return missing, changed, extra


def sync() -> list[str]:
    """Copy and prune. Returns a human line per action taken."""
    actions: list[str] = []
    src = source_files()
    if not src:
        # An empty source set is never a real state: refuse to prune the plugin against it.
        raise SystemExit("error: no shareable skill files found under skills/; refusing to remove anything")
    missing, changed, extra = differences()
    for rel in missing + changed:
        dest = PLUGIN_SKILLS / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src[rel], dest)
        actions.append(f"{'copied' if rel in missing else 'updated'} skills/{rel}")
    for rel in extra:
        (PLUGIN_SKILLS / rel).unlink()
        actions.append(f"removed skills/{rel} (no source under skills/ any more)")
    # Drop folders left empty by the removals.
    if PLUGIN_SKILLS.exists():
        for d in sorted(PLUGIN_SKILLS.rglob("*"), reverse=True):
            if d.is_dir() and not any(d.iterdir()):
                d.rmdir()
    if not actions:
        actions.append("plugin skills already match skills/")
    return actions


def check() -> int:
    missing, changed, extra = differences()
    if not (missing or changed or extra):
        print("plugins/genos-claude-plugin/skills matches skills/ (every shareable file)")
        return 0
    where = "plugins/genos-claude-plugin/skills"
    for rel in missing:
        print(f"::warning file={where}/{rel},title=plugin skill missing::skills/{rel} is not in the plugin. "
              "Run scripts/sync_plugin_skills.py and commit the result.")
    for rel in changed:
        print(f"::warning file={where}/{rel},title=plugin skill out of step::skills/{rel} differs from the "
              "plugin copy. Run scripts/sync_plugin_skills.py and commit the result.")
    for rel in extra:
        print(f"::warning file={where}/{rel},title=plugin file has no source::{where}/{rel} has no source "
              "under skills/. Run scripts/sync_plugin_skills.py to remove it.")
    return 0  # warn-only, always


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="report differences only; never write")
    args = ap.parse_args(argv)
    if args.check:
        return check()
    for line in sync():
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
