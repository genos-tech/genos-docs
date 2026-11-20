#!/usr/bin/env python3
"""Warn-only: is the core-rules block of the `genos-workflow` skill the one the Genos connector sends? (MIP-1619)

The block between `genos-core-rules:begin` and `genos-core-rules:end` in skills/genos-workflow/SKILL.md is
the source. genos-api keeps a copy (`origin/views/public/mcp/core_rules.py`) with its sha256 pinned as
`WORKING_RULES_SHA256`; a test over there fails when the copy and the pin disagree. This script closes the
gap between the two repos: it hashes the block here and compares it with the pin on genos-api `main`.

Never blocks. Every outcome exits 0 and prints a GitHub Actions annotation:

  ::warning::  the block and the pin differ (a genos-api PR is owed, or this block was edited by mistake),
               or the block is missing from the skill;
  ::notice::   genos-api could not be read, or has no pin yet (expected between the merge of the docs PR and
               the api PR): then only the checklist line in skills/README.md carries the rule;
  (plain line) they match.

Same hash rule as the api (`core_rules.canonical`): whitespace collapsed to single spaces, UTF-8, sha256, so
re-wrapping a line in the markdown is not a change.

Usage: check_core_rules.py [--skill PATH] [--api-file PATH | --api-url URL]
`--api-file` reads a local copy of core_rules.py instead of fetching (used for testing). genos-api is public,
so the fetch needs no token.
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILL = ROOT / "skills" / "genos-workflow" / "SKILL.md"
API_URL = (
    "https://raw.githubusercontent.com/genos-tech/genos-api/main/origin/views/public/mcp/core_rules.py"
)
BLOCK = re.compile(
    r"<!-- genos-core-rules:begin[^>]*-->\n(?P<text>.*?)\n<!-- genos-core-rules:end -->", re.S
)
PIN = re.compile(r'^WORKING_RULES_SHA256 = "(?P<sha>[0-9a-f]{64})"', re.M)
WHERE = "skills/genos-workflow/SKILL.md"


def canonical(text: str) -> str:
    return " ".join(text.split())


def digest(text: str) -> str:
    return hashlib.sha256(canonical(text).encode("utf-8")).hexdigest()


def block_hash(skill: Path) -> str | None:
    found = BLOCK.search(skill.read_text(encoding="utf-8"))
    return digest(found.group("text")) if found else None


def read_api(file: Path | None, url: str) -> tuple[str | None, str]:
    """(source text or None, why it is None)."""
    if file is not None:
        return file.read_text(encoding="utf-8"), ""
    try:
        with urllib.request.urlopen(url, timeout=20) as res:  # noqa: S310 (a fixed https URL)
            return res.read().decode("utf-8"), ""
    except urllib.error.HTTPError as err:
        if err.code == 404:
            return None, "genos-api main has no core_rules.py yet (expected until the genos-api PR that adds it is merged)"
        return None, f"genos-api answered HTTP {err.code}"
    except (urllib.error.URLError, TimeoutError, OSError) as err:
        return None, f"genos-api could not be reached ({err})"


def check(skill: Path, api_file: Path | None, api_url: str) -> tuple[str, str]:
    """(level, message): level is 'ok', 'notice' or 'warning'."""
    mine = block_hash(skill)
    if mine is None:
        return "warning", (
            f"{WHERE} has no genos-core-rules block (the markers were removed or damaged). "
            "The Genos connector sends a copy of it; restore the block."
        )
    source, why = read_api(api_file, api_url)
    if source is None:
        return "notice", (
            f"Could not compare the core rules with genos-api: {why}. Until it can be compared, the "
            "checklist line in skills/README.md ('Improving a skill') is what keeps the two in step. "
            f"This block hashes to {mine}."
        )
    pin = PIN.search(source)
    if pin is None:
        return "notice", (
            "genos-api core_rules.py has no WORKING_RULES_SHA256 line this check can read; "
            f"compare by hand. This block hashes to {mine}."
        )
    if pin.group("sha") != mine:
        return "warning", (
            f"The core-rules block in {WHERE} hashes to {mine}, but genos-api main pins "
            f"{pin.group('sha')}. If you changed the block on purpose, a genos-api PR must copy the "
            "paragraph into origin/views/public/mcp/core_rules.py and update the pin (docs PR first). "
            "If not, undo the edit to the block. Nothing is blocked by this."
        )
    return "ok", f"The core-rules block matches the pin on genos-api main ({mine})."


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--skill", type=Path, default=SKILL)
    ap.add_argument("--api-file", type=Path, default=None)
    ap.add_argument("--api-url", default=API_URL)
    args = ap.parse_args(argv)
    level, message = check(args.skill, args.api_file, args.api_url)
    if level == "ok":
        print(message)
    else:
        title = "core rules differ from genos-api" if level == "warning" else "core rules not compared"
        print(f"::{level} file={WHERE},title={title}::{message}")
    return 0  # warn-only, always


if __name__ == "__main__":
    sys.exit(main())
