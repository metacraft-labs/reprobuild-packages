"""Tests for scripts/nix_arm_versions.py, which evaluates the recorded versions.

The evaluation runs the real `nix-instantiate` against a local nixpkgs
stand-in (`--nixpkgs REV=PATH`), so nothing is downloaded; it is skipped only
where no `nix-instantiate` is on PATH.
"""

import contextlib
import io
from pathlib import Path
import shutil
import tempfile
import unittest

from check_catalog import NIX_ARM_HEADER, NO_SKEW, ArmRow, read_nix_arm_versions
from nix_arm_versions import differences, main, render
from test_check_catalog import DECLARED, PIN, NixArmFixture, nix_arm, row


FAKE_NIXPKGS = """{ ... }: {
  rsync = { version = "3.4.1"; };
  xorg = { libX11 = { name = "libX11-1.8.12"; }; };
  broken = throw "no";
}
"""


class RenderTests(unittest.TestCase):
    arms = {("rsync", "rsync"): (PIN, "", "x"), ("zstd", "zstd"): (PIN, "", "y")}
    versions = {("rsync", "rsync"): "3.4.2", ("zstd", "zstd"): "1.5.7"}

    def test_write_keeps_declared_skews_and_drops_stale_rows(self):
        rows = {("rsync", "rsync"): ArmRow(PIN, "3.4.2", "3.4.2..3.4.4", DECLARED, 3),
                ("gone", "gone"): ArmRow(PIN, "1", NO_SKEW, NO_SKEW, 4)}
        text = render(["# note", NIX_ARM_HEADER], self.arms, self.versions, rows,
                      {"rsync": "3.4.4", "zstd": "1.5.7"})
        self.assertEqual(text.splitlines(), [
            "# note", NIX_ARM_HEADER,
            row("rsync", "rsync", "3.4.2", "3.4.2..3.4.4", DECLARED),
            row("zstd", "zstd", "1.5.7"),
        ])

    def test_write_drops_a_declaration_once_either_version_moves(self):
        cases = {"source moved": ("3.4.2..3.4.4", "3.4.5"),
                 "nix moved": ("3.4.1..3.4.4", "3.4.4")}
        for name, (accepted, newest) in cases.items():
            with self.subTest(name):
                rows = {("rsync", "rsync"): ArmRow(PIN, "3.4.1", accepted, DECLARED, 3)}
                text = render([NIX_ARM_HEADER], self.arms, self.versions, rows,
                              {"rsync": newest, "zstd": "1.5.7"})
                self.assertIn(row("rsync", "rsync", "3.4.2"), text.splitlines())

    def test_differences_name_each_disagreement(self):
        rows = {("rsync", "rsync"): ArmRow(PIN, "3.4.1", NO_SKEW, NO_SKEW, 3),
                ("gone", "gone"): ArmRow(PIN, "1", NO_SKEW, NO_SKEW, 4)}
        self.assertEqual(differences(self.arms, self.versions, rows), [
            f"rsync rsync: recorded 3.4.1 at {PIN}, nixpkgs gives 3.4.2 at {PIN}",
            "zstd zstd: no row; nixpkgs gives 1.5.7",
            "gone gone: row matches no arm",
        ])


def run_main(arguments):
    stdout, stderr = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
        status = main(arguments)
    return status, stdout.getvalue(), stderr.getvalue()


class TableTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="nix arm table ")
        self.addCleanup(temp.cleanup)
        self.fixture = NixArmFixture(Path(temp.name))

    def test_missing_table_is_reported_not_raised(self):
        self.fixture.table.unlink()
        status, _, stderr = run_main([
            "--root", str(self.fixture.source), "--interfaces", str(self.fixture.interfaces),
            "--stdlib", str(self.fixture.stdlib), "--table", str(self.fixture.table),
            "--write"])
        self.assertEqual(status, 1)
        self.assertIn("nix-arm-versions.tsv: missing", stderr)


@unittest.skipUnless(shutil.which("nix-instantiate"), "needs nix-instantiate")
class EvaluationTests(unittest.TestCase):
    def setUp(self):
        # The space in the prefix holds the paths handed to Nix to account.
        temp = tempfile.TemporaryDirectory(prefix="nix arm versions ")
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        self.fixture = NixArmFixture(base / "catalog")
        self.nixpkgs = base / "nix pkgs"
        self.nixpkgs.mkdir()
        (self.nixpkgs / "default.nix").write_text(FAKE_NIXPKGS, encoding="utf-8")
        self.fixture.recipe("rsync", "3.4.4")
        self.fixture.recipe("libx11", "1.8.12")
        self.fixture.interface("rsync", "package rsync:\n  provisioning:\n" + nix_arm("rsync"))
        self.fixture.stdlib_module(
            "libx11", "package libx11:\n  provisioning:\n" + nix_arm("xorg.libX11^*"))

    def run_script(self, *extra):
        return run_main([
            "--root", str(self.fixture.source),
            "--interfaces", str(self.fixture.interfaces),
            "--stdlib", str(self.fixture.stdlib),
            "--table", str(self.fixture.table),
            "--nixpkgs", f"{PIN}={self.nixpkgs}", *extra])

    def test_write_records_evaluated_versions_then_check_agrees(self):
        self.fixture.rows(row("rsync", "rsync", "3.4.0", "3.4.1..3.4.4", DECLARED))
        status, _, stderr = self.run_script()
        self.assertEqual(status, 1)
        self.assertIn("recorded 3.4.0", stderr)
        self.assertIn("libx11 xorg.libX11^*: no row; nixpkgs gives 1.8.12", stderr)
        self.assertEqual(self.run_script("--write")[0], 0)
        rows, failures = read_nix_arm_versions(self.fixture.table)
        self.assertEqual(failures, [])
        self.assertEqual(rows[("rsync", "rsync")][1:4], ("3.4.1", "3.4.1..3.4.4", DECLARED))
        self.assertEqual(rows[("libx11", "xorg.libX11^*")][1:4], ("1.8.12", NO_SKEW, NO_SKEW))
        status, stdout, _ = self.run_script()
        self.assertEqual(status, 0)
        self.assertIn("All 2 recorded Nix-arm versions match nixpkgs.", stdout)
        # And the offline check now holds the declared rsync skew as declared.
        self.assertEqual(self.fixture.check(), (2, []))

    def test_write_keeps_a_held_row_and_refuses_to_lose_an_unparsed_one(self):
        held = row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", "held: awaiting a decision")
        self.fixture.rows(held)
        self.assertEqual(self.run_script("--write")[0], 0)
        self.assertIn(held, self.fixture.table.read_text().splitlines())
        broken = row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", DECLARED) + "\textra"
        self.fixture.rows(broken)
        status, _, stderr = self.run_script("--write")
        self.assertEqual(status, 1)
        self.assertIn("Not rewriting", stderr)
        self.assertIn(broken, self.fixture.table.read_text().splitlines())

    def test_unreadable_attribute_fails(self):
        self.fixture.interface("rsync", "package rsync:\n  provisioning:\n" + nix_arm("broken"))
        status, _, stderr = self.run_script("--write")
        self.assertEqual(status, 1)
        self.assertIn("rsync: nixpkgs#broken has no readable version", stderr)


if __name__ == "__main__":
    unittest.main()
