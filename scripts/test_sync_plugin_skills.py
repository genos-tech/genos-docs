"""Tests for scripts/sync_plugin_skills.py. Run: python3 -m unittest scripts/test_sync_plugin_skills.py"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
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


class LinkFormOrderTest(unittest.TestCase):
    """MIP-3229: a skill names the answer's web address before the chip, so a terminal link opens."""

    def validate_with(self, line: str) -> subprocess.CompletedProcess[str]:
        with tempfile.TemporaryDirectory() as tmp:
            repo = copy_repo(Path(tmp) / "repo")
            skill = repo / "skills/genos/catchup/SKILL.md"
            skill.write_text(skill.read_text(encoding="utf-8").rstrip("\n") + "\n" + line + "\n", encoding="utf-8")
            return run(repo, "--validate")

    def test_the_skills_as_they_are_pass(self) -> None:
        result = run(REPO, "--validate")
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_a_chip_before_the_web_address_fails(self) -> None:
        result = self.validate_with("- Link a task as `[#<title>](task:<numeric id>)`; outside Genos use `url_md`.")
        self.assertEqual(result.returncode, 1)
        self.assertIn("shows a chip before `url_md`", result.stdout)

    def test_a_chip_with_a_real_id_counts_too(self) -> None:
        result = self.validate_with("- Name it as `[#Plan](note:task:12)`.")
        self.assertEqual(result.returncode, 1)
        self.assertIn("shows a chip before `url_md`", result.stdout)

    def test_a_chip_for_the_answer_fails(self) -> None:
        for line in ("Say the link as `[#Update](note:task:<id>)`.", "Start with what you saved, with the `link_md`."):
            result = self.validate_with(line)
            self.assertEqual(result.returncode, 1, line)
            self.assertIn("use `url_md`", result.stdout)


class RulesHistoryTest(unittest.TestCase):
    """MIP-3272: `/genos:sync` tells the plugin's old lines from the member's own by this history."""

    TEMPLATE = "skills/genos/setup/references/rules-template.md"
    HISTORY = "skills/genos/setup/references/rules-history.md"

    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.repo = Path(tmp.name) / "repo"
        copy_repo(self.repo)

    def test_a_changed_rule_fails_until_recorded_and_the_old_line_stays(self) -> None:
        template = self.repo / self.TEMPLATE
        old = "- Absolute dates (2026-03-04), not \"tomorrow\". Say what you checked and what you assume."
        new = "- Absolute dates only. Say what you checked and what you assume."
        text = template.read_text(encoding="utf-8")
        self.assertIn(old, text)
        template.write_text(text.replace(old, new), encoding="utf-8")

        refused = run(self.repo, "--validate")
        self.assertNotEqual(refused.returncode, 0)
        self.assertIn("are not recorded", refused.stdout + refused.stderr)

        built = run(self.repo)
        self.assertEqual(built.returncode, 0, built.stdout + built.stderr)
        history = (self.repo / self.HISTORY).read_text(encoding="utf-8").splitlines()
        self.assertIn(old, history)
        self.assertIn(new, history)
        self.assertEqual(run(self.repo, "--validate").returncode, 0)

    def test_a_refused_build_records_nothing(self) -> None:
        template = self.repo / self.TEMPLATE
        template.write_text(
            template.read_text(encoding="utf-8").replace("Say what you checked", "Say all you checked"),
            encoding="utf-8",
        )
        make_skill(self.repo, "genos", "broken", never=False)
        before = (self.repo / self.HISTORY).read_bytes()
        self.assertNotEqual(run(self.repo).returncode, 0)
        self.assertEqual((self.repo / self.HISTORY).read_bytes(), before)

    def test_a_lost_history_is_not_rebuilt_from_todays_template(self) -> None:
        (self.repo / self.HISTORY).unlink()
        refused = run(self.repo)
        self.assertNotEqual(refused.returncode, 0)
        self.assertIn("restore it from git", refused.stdout + refused.stderr)
        self.assertFalse((self.repo / self.HISTORY).exists())

    def test_the_standalone_zip_paths_follow_the_renamed_setup_folder(self) -> None:
        out = self.repo.parent / "standalone.zip"
        built = run(self.repo, "--standalone", str(out))
        self.assertEqual(built.returncode, 0, built.stdout + built.stderr)
        with zipfile.ZipFile(out) as z:
            sync = z.read("genos-sync/SKILL.md").decode("utf-8")
            self.assertIn("../genos-setup/references/rules-history.md", sync)
            self.assertNotIn("../setup/", sync)
            self.assertIn("genos-setup/references/rules-history.md", z.namelist())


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


def make_skill(
    repo: Path,
    pack: str,
    name: str,
    *,
    frontmatter: str | None = None,
    body_lines: int = 10,
    never: bool = True,
    description: str = "Does a job. Use when asked.",
) -> Path:
    folder = repo / "skills" / pack / name
    folder.mkdir(parents=True)
    fm = frontmatter if frontmatter is not None else f"name: {name}\ndescription: {description}"
    body = [f"line {i}" for i in range(body_lines - (2 if never else 0))]
    if never:
        body += ["## Never", "- invent an id"]
    (folder / "SKILL.md").write_text(f"---\n{fm}\n---\n\n" + "\n".join(body) + "\n", encoding="utf-8")
    return folder


def clear_skills(repo: Path) -> None:
    """Remove the real skills (and their generated copies) so a test starts from an empty tree."""
    for pack_dir in sorted((repo / "skills").iterdir()):
        if not pack_dir.is_dir() or pack_dir.name in ("_shared", "rules"):
            continue
        pack = pack_dir.name
        plugin = "genos-claude-plugin" if pack == "genos" else pack
        for folder in (repo / "skills" / pack).iterdir():
            if folder.is_dir():
                shutil.rmtree(folder)
                generated = repo / "plugins" / plugin / "skills" / folder.name
                if generated.exists():
                    shutil.rmtree(generated)


class V2LayoutTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.repo = copy_repo(Path(self._tmp.name) / "repo")
        clear_skills(self.repo)

    def plugin_skill(self, plugin: str, rel: str) -> Path:
        return self.repo / "plugins" / plugin / "skills" / rel

    def assert_refused(self, *args: str, text: str) -> None:
        before = len(plugin_files(self.repo))
        result = run(self.repo, *args)
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn(text, result.stdout + result.stderr)
        if not args:
            self.assertEqual(len(plugin_files(self.repo)), before, "a refused build must write nothing")

    # --- layout and shared templates ---------------------------------------------------------------

    def test_packs_build_into_their_plugins_with_shared_references(self) -> None:
        make_skill(self.repo, "genos", "catchup")
        make_skill(self.repo, "genos-engineering", "start-task")
        make_skill(self.repo, "genos-product", "write-spec")
        self.assertEqual(run(self.repo).returncode, 0)
        shared = sorted(p.name for p in (self.repo / "skills/_shared").glob("*.md"))
        self.assertEqual(
            shared,
            [
                "completion-comment.md",
                "decision-record.md",
                "findings-note.md",
                "task-body.md",
                "task-relations.md",
            ],
        )
        for plugin, skill in (
            ("genos-claude-plugin", "catchup"),
            ("genos-engineering", "start-task"),
            ("genos-product", "write-spec"),
        ):
            self.assertTrue(self.plugin_skill(plugin, f"{skill}/SKILL.md").is_file(), plugin)
            for name in shared:
                copy = self.plugin_skill(plugin, f"{skill}/references/{name}")
                self.assertEqual(copy.read_text(), (self.repo / "skills/_shared" / name).read_text())

    def test_a_changed_shared_file_reaches_every_skill_and_check_warns_first(self) -> None:
        make_skill(self.repo, "genos", "catchup")
        make_skill(self.repo, "genos-product", "write-spec")
        run(self.repo)
        (self.repo / "skills/_shared/task-body.md").write_text("# new text\n")
        checked = run(self.repo, "--check")
        self.assertEqual(checked.returncode, 0)  # drift is warn-only
        self.assertEqual(checked.stdout.count("out of step"), 2)
        run(self.repo)
        for plugin, skill in (("genos-claude-plugin", "catchup"), ("genos-product", "write-spec")):
            self.assertEqual(self.plugin_skill(plugin, f"{skill}/references/task-body.md").read_text(), "# new text\n")

    def test_removing_a_skill_prunes_its_generated_copy(self) -> None:
        make_skill(self.repo, "genos", "catchup")  # keeps the source set non-empty: the build refuses an empty one
        make_skill(self.repo, "genos-engineering", "start-task")
        run(self.repo)
        shutil.rmtree(self.repo / "skills/genos-engineering/start-task")
        result = run(self.repo)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("removed plugins/genos-engineering/skills/start-task/SKILL.md", result.stdout)
        self.assertFalse((self.repo / "plugins/genos-engineering/skills").exists())

    def test_the_retired_rule_book_skills_are_gone_from_source_and_plugin(self) -> None:
        for name in ("genos-workflow", "genos-product-team", "genos-setup"):
            self.assertFalse((self.repo / "skills" / name).exists(), name)
            self.assertFalse(self.plugin_skill("genos-claude-plugin", name).exists(), name)

    def test_a_skill_folder_directly_under_skills_is_refused(self) -> None:
        folder = self.repo / "skills" / "genos-workflow"
        folder.mkdir()
        (folder / "SKILL.md").write_text("---\nname: genos-workflow\ndescription: x\n---\n\n## Never\n")
        self.assert_refused(text="belongs in a pack folder")
        self.assert_refused("--validate", text="skills/genos-workflow/SKILL.md")

    def test_rules_folder_is_not_built(self) -> None:
        (self.repo / "skills/rules").mkdir(exist_ok=True)
        (self.repo / "skills/rules/genos.md").write_text("# rules\n")
        run(self.repo)
        self.assertFalse(list((self.repo / "plugins").rglob("genos.md")))

    # --- frontmatter -------------------------------------------------------------------------------

    def test_extra_frontmatter_key_is_refused(self) -> None:
        make_skill(self.repo, "genos", "catchup", frontmatter="name: catchup\ndescription: x\nargument-hint: foo")
        self.assert_refused(text="argument-hint")
        self.assert_refused("--validate", text="not allowed")

    def test_each_claude_code_only_key_is_refused(self) -> None:
        for key in ("disable-model-invocation", "when_to_use", "allowed-tools"):
            with self.subTest(key=key):
                folder = make_skill(self.repo, "genos", "k", frontmatter=f"name: k\ndescription: x\n{key}: true")
                result = run(self.repo, "--validate")
                self.assertEqual(result.returncode, 1)
                self.assertIn(key, result.stdout)
                shutil.rmtree(folder)

    def test_missing_description_and_name_are_refused(self) -> None:
        make_skill(self.repo, "genos", "a", frontmatter="name: a")
        make_skill(self.repo, "genos", "b", frontmatter="description: only a description")
        result = run(self.repo, "--validate")
        self.assertEqual(result.returncode, 1)
        self.assertIn("no `description`", result.stdout)
        self.assertIn("no `name`", result.stdout)

    def test_empty_description_is_refused(self) -> None:
        make_skill(self.repo, "genos", "a", frontmatter="name: a\ndescription:")
        self.assert_refused("--validate", text="description is empty")

    def test_broken_frontmatter_is_refused(self) -> None:
        folder = make_skill(self.repo, "genos", "a")
        (folder / "SKILL.md").write_text("no frontmatter here\n## Never\n")
        self.assert_refused("--validate", text="does not start with")
        (folder / "SKILL.md").write_text("---\nname: a\ndescription: x\n\n## Never\n")
        self.assert_refused("--validate", text="not closed")

    def test_an_empty_skill_tree_is_refused_and_prunes_nothing(self) -> None:
        make_skill(self.repo, "genos", "catchup")
        run(self.repo)
        shutil.rmtree(self.repo / "skills/genos/catchup")
        before = len(plugin_files(self.repo))
        self.assertGreater(before, 0)
        result = run(self.repo)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no shareable skill files", result.stdout + result.stderr)
        self.assertEqual(len(plugin_files(self.repo)), before)

    def test_name_must_match_the_folder(self) -> None:
        make_skill(self.repo, "genos", "catchup", frontmatter="name: other\ndescription: x")
        self.assert_refused("--validate", text="must equal the folder name")

    def test_name_must_be_lower_case_words(self) -> None:
        make_skill(self.repo, "genos", "Bad_Name", frontmatter="name: Bad_Name\ndescription: x")
        self.assert_refused("--validate", text="lower case")

    def test_a_name_used_in_two_packs_is_refused(self) -> None:
        make_skill(self.repo, "genos", "review")
        make_skill(self.repo, "genos-product", "review")
        self.assert_refused("--validate", text="unique across packs")

    # --- description length ------------------------------------------------------------------------

    def test_description_limit_is_under_1536_characters(self) -> None:
        make_skill(self.repo, "genos", "ok", description="x" * 1535)
        self.assertEqual(run(self.repo, "--validate").returncode, 0)
        make_skill(self.repo, "genos", "long", description="y" * 1536)
        result = run(self.repo, "--validate")
        self.assertEqual(result.returncode, 1)
        self.assertIn("description is 1536 characters", result.stdout)
        self.assertNotIn("skills/genos/ok", result.stdout)

    def test_a_folded_multiline_description_counts_all_its_lines(self) -> None:
        text = "name: a\ndescription: " + "\n  ".join(["z" * 700] * 3)
        make_skill(self.repo, "genos", "a", frontmatter=text)
        self.assert_refused("--validate", text="description is 2102 characters")

    # --- body length -------------------------------------------------------------------------------

    def test_body_limit_is_50_lines_and_80_for_setup(self) -> None:
        make_skill(self.repo, "genos", "fits", body_lines=50)
        make_skill(self.repo, "genos", "setup", body_lines=80)
        self.assertEqual(run(self.repo, "--validate").returncode, 0)

    def test_a_51_line_body_is_refused(self) -> None:
        make_skill(self.repo, "genos-product", "long", body_lines=51)
        self.assert_refused("--validate", text="body is 51 lines; the limit is 50")

    def test_an_81_line_setup_is_refused(self) -> None:
        make_skill(self.repo, "genos", "setup", body_lines=81)
        self.assert_refused("--validate", text="body is 81 lines; the limit is 80")

    def test_blank_lines_around_the_body_do_not_count(self) -> None:
        folder = make_skill(self.repo, "genos", "padded", body_lines=50)
        path = folder / "SKILL.md"
        path.write_text(path.read_text() + "\n\n\n")
        self.assertEqual(run(self.repo, "--validate").returncode, 0)

    def test_references_do_not_count_toward_the_body(self) -> None:
        folder = make_skill(self.repo, "genos", "detail", body_lines=10)
        (folder / "references").mkdir()
        (folder / "references/long.md").write_text("line\n" * 500)
        self.assertEqual(run(self.repo, "--validate").returncode, 0)
        run(self.repo)
        self.assertTrue(self.plugin_skill("genos-claude-plugin", "detail/references/long.md").is_file())

    def test_a_skill_without_a_never_section_is_refused(self) -> None:
        make_skill(self.repo, "genos", "loose", never=False)
        self.assert_refused("--validate", text="no `## Never` section")

    def test_an_own_reference_may_not_shadow_a_shared_one(self) -> None:
        folder = make_skill(self.repo, "genos", "shadow")
        (folder / "references").mkdir()
        (folder / "references/decision-record.md").write_text("mine\n")
        self.assert_refused("--validate", text="shadows the shared file")

    def test_a_pack_folder_cannot_hold_a_skill_md(self) -> None:
        (self.repo / "skills/genos/SKILL.md").write_text("---\nname: genos\ndescription: x\n---\n")
        self.assert_refused("--validate", text="sub-folders")

    # --- how a failure surfaces --------------------------------------------------------------------

    def test_check_fails_with_an_error_annotation_for_a_bad_skill(self) -> None:
        make_skill(self.repo, "genos", "catchup", body_lines=60)
        result = run(self.repo, "--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("::error file=skills/genos/catchup/SKILL.md", result.stdout)

    def test_a_good_tree_validates_and_check_is_clean_after_sync(self) -> None:
        make_skill(self.repo, "genos", "catchup")
        self.assertEqual(run(self.repo, "--validate").returncode, 0)
        run(self.repo)
        checked = run(self.repo, "--check")
        self.assertEqual(checked.returncode, 0)
        self.assertIn("matches skills/", checked.stdout)
        self.assertNotIn("::", checked.stdout)

    def test_a_bad_skill_blocks_the_sync_and_writes_nothing(self) -> None:
        make_skill(self.repo, "genos", "ok")
        make_skill(self.repo, "genos", "bad", frontmatter="name: bad\ndescription: x\nmodel: y")
        before = sorted(p.relative_to(self.repo).as_posix() for p in (self.repo / "plugins").rglob("*"))
        self.assertNotEqual(run(self.repo).returncode, 0)
        after = sorted(p.relative_to(self.repo).as_posix() for p in (self.repo / "plugins").rglob("*"))
        self.assertEqual(before, after)

    # --- plugin list and manifests -----------------------------------------------------------------

    def test_list_plugins_names_only_plugins_with_skills(self) -> None:
        self.assertEqual(run(self.repo, "--list-plugins").stdout.strip(), "")
        make_skill(self.repo, "genos-product", "write-spec")
        self.assertEqual(run(self.repo, "--list-plugins").stdout.split("\n")[:-1], ["genos-product genos-product"])
        make_skill(self.repo, "genos", "catchup")
        self.assertEqual(
            run(self.repo, "--list-plugins").stdout.split("\n")[:-1],
            ["genos-claude-plugin genos", "genos-product genos-product"],
        )

    def test_every_plugin_has_a_manifest(self) -> None:
        import json

        names = set()
        plugins = sorted(p.name for p in (self.repo / "plugins").iterdir() if p.is_dir())
        for plugin in plugins:
            manifest = json.loads((self.repo / "plugins" / plugin / ".claude-plugin/plugin.json").read_text())
            self.assertRegex(manifest["version"], r"^\d+\.\d+\.\d+$")
            self.assertTrue((self.repo / "plugins" / plugin / "README.md").is_file())
            names.add(manifest["name"])
        expected = {"genos" if p == "genos-claude-plugin" else p for p in plugins}
        self.assertEqual(names, expected)
        self.assertTrue({"genos", "genos-engineering", "genos-product"} <= names)

    # --- standalone zip ----------------------------------------------------------------------------

    def zip_of(self) -> tuple[Path, subprocess.CompletedProcess[str]]:
        out = Path(self._tmp.name) / "out" / "standalone.zip"
        return out, run(self.repo, "--standalone", str(out))

    def test_standalone_zip_uses_genos_names_for_folder_and_skill(self) -> None:
        make_skill(self.repo, "genos", "catchup")
        make_skill(self.repo, "genos-engineering", "start-task")
        out, result = self.zip_of()
        self.assertEqual(result.returncode, 0, result.stderr)
        with zipfile.ZipFile(out) as z:
            names = z.namelist()
            self.assertIn("genos-catchup/SKILL.md", names)
            self.assertIn("genos-start-task/SKILL.md", names)
            self.assertIn("genos-catchup/references/decision-record.md", names)
            self.assertFalse([n for n in names if n.startswith(("catchup/", "start-task/"))])
            skill = z.read("genos-catchup/SKILL.md").decode()
            self.assertTrue(skill.startswith("---\nname: genos-catchup\ndescription: Does a job."))
        # the source file is untouched
        self.assertIn("name: catchup", (self.repo / "skills/genos/catchup/SKILL.md").read_text())

    def test_standalone_zip_has_no_double_prefix(self) -> None:
        make_skill(self.repo, "genos", "genos-extra", frontmatter="name: genos-extra\ndescription: x")
        out, result = self.zip_of()
        self.assertEqual(result.returncode, 0, result.stderr)
        with zipfile.ZipFile(out) as z:
            top = {n.split("/")[0] for n in z.namelist()}
        self.assertEqual(top, {"genos-extra"})

    def test_standalone_zip_is_identical_on_every_build(self) -> None:
        make_skill(self.repo, "genos", "catchup")
        out, _ = self.zip_of()
        first = out.read_bytes()
        out.unlink()
        self.zip_of()
        self.assertEqual(first, out.read_bytes())

    def test_standalone_zip_refuses_when_there_is_no_skill(self) -> None:
        out, result = self.zip_of()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no skills", result.stderr)
        self.assertFalse(out.exists())

    def test_standalone_zip_refuses_a_bad_skill(self) -> None:
        make_skill(self.repo, "genos", "catchup", body_lines=99)
        out, result = self.zip_of()
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(out.exists())


if __name__ == "__main__":
    unittest.main()
