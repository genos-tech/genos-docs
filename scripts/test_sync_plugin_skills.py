"""Tests for scripts/sync_plugin_skills.py. Run: python3 -m unittest scripts/test_sync_plugin_skills.py"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent


def copy_repo(dest: Path) -> Path:
    dest.mkdir(parents=True)
    for name in ("skills", "plugins", "scripts"):
        shutil.copytree(REPO / name, dest / name, ignore=shutil.ignore_patterns("__pycache__"))
    return dest


def run(repo: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(repo / "scripts" / "sync_plugin_skills.py"), *args],
        capture_output=True,
        text=True,
    )


def plugin_files(repo: Path) -> list[Path]:
    return [p for p in (repo / "plugins/genos-claude-plugin/skills").rglob("*") if p.is_file()]


class DotFolderCheckoutTest(unittest.TestCase):
    def test_check_and_sync_work_under_a_dot_folder(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = copy_repo(Path(tmp) / ".hidden" / "repo")
            before = len(plugin_files(repo))
            self.assertGreater(before, 0)

            checked = run(repo, "--check")
            self.assertEqual(checked.returncode, 0)
            self.assertIn("matches skills/", checked.stdout)
            self.assertNotIn("::warning", checked.stdout)

            synced = run(repo)
            self.assertEqual(synced.returncode, 0, synced.stderr)
            self.assertNotIn("removed", synced.stdout)
            self.assertEqual(len(plugin_files(repo)), before)

    def test_sync_refuses_to_prune_when_there_is_no_source(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = copy_repo(Path(tmp) / "repo")
            shutil.rmtree(repo / "skills")
            (repo / "skills").mkdir()
            before = len(plugin_files(repo))
            result = run(repo)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(len(plugin_files(repo)), before)


if __name__ == "__main__":
    unittest.main()
