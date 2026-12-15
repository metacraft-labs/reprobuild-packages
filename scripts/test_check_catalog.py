"""Portable regression tests for the catalog's structural checks."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import datetime

from check_catalog import (
    NIX_ARM_HEADER, check_catalog, check_nix_arm_versions, compare_versions,
    source_versions,
)

PIN = "a" * 40
OTHER_REV = "b" * 40
TODAY = datetime.date(2026, 12, 15)
DECLARED = "advisories checked 2026-12-14: no security fix between 3.4.1 and 3.4.4"
ISSUE = "2026-12-15-stdlib-rsync-nix-arm-behind-source-recipe.md"
TRACKED = "tracked: reprobuild-pm issue " + ISSUE


def row(package, attribute, version, accepted="-", skew="-", rev=PIN):
    return "\t".join([package, attribute, rev, version, accepted, skew])


class CatalogTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="catalog checks ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def recipe(self, name, source):
        directory = self.root / name
        directory.mkdir()
        (directory / "repro.nim").write_text(source, encoding="utf-8")

    def test_valid_recipes_and_support_directory(self):
        self.recipe("bash", 'package bashSource:\n  buildDeps:\n    "pkg-config"\n')
        self.recipe("create-dmg", "package `create-dmg`:\n  discard\n")
        (self.root / "scripts").mkdir()
        self.assertEqual(check_catalog(self.root), (2, []))

    def test_missing_or_empty_root_fails(self):
        self.assertTrue(check_catalog(self.root / "absent")[1])
        self.assertTrue(check_catalog(self.root)[1])

    def test_missing_recipe_file_fails(self):
        (self.root / "bash").mkdir()
        self.assertEqual(check_catalog(self.root)[1], ["bash: missing repro.nim"])

    def test_missing_package_declaration_fails(self):
        self.recipe("bash", "# package bashSource:\n")
        self.assertEqual(
            check_catalog(self.root)[1], ["bash: missing package declaration"]
        )

    def test_provider_dependency_rejected_but_capability_accepted(self):
        for selector in ('"pkgconf"', '"pkgconf >=1.0"'):
            with self.subTest(selector=selector):
                path = self.root / "pkg"
                path.mkdir(exist_ok=True)
                (path / "repro.nim").write_text(
                    f"package pkgSource:\n  buildDeps:\n    {selector}\n",
                    encoding="utf-8",
                )
                self.assertIn("pkg-config capability", check_catalog(self.root)[1][0])

    def test_identity_rules_fail_independently(self):
        self.recipe("bash", "package bash:\n")
        self.recipe("create-dmg", "package createDmgSource:\n")
        failures = check_catalog(self.root)[1]
        self.assertEqual(len(failures), 2)
        self.assertIn("must end in Source", failures[0])
        self.assertIn("expected package identity create-dmg", failures[1])

    def test_cli_exit_status_and_diagnostics(self):
        script = Path(__file__).with_name("check_catalog.py")
        arms_directory = tempfile.TemporaryDirectory(prefix="catalog arms ")
        self.addCleanup(arms_directory.cleanup)
        arms = NixArmFixture(Path(arms_directory.name))
        command = [sys.executable, str(script), "--root", str(self.root),
                   "--interfaces", str(arms.interfaces), "--stdlib", str(arms.stdlib),
                   "--nix-arm-versions", str(arms.table)]
        failed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(failed.returncode, 1)
        self.assertIn("no source recipes", failed.stderr)
        self.recipe("bash", "package bashSource:\n")
        passed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(passed.returncode, 0, passed.stderr)
        self.assertIn("Validated 1 source recipes", passed.stdout)
        self.assertIn("Validated 0 Nix arms", passed.stdout)
        arms.interface("bash", 'package bash:\n  provisioning:\n'
                       '    nixPackage "nixpkgs#bash", executablePath = "bin/bash",\n'
                       '      nixpkgsRev = CanonicalNixpkgsRev\n')
        (self.root / "bash" / "repro.nim").write_text(
            'package bashSource:\n  versions:\n    "5.3":\n      discard\n',
            encoding="utf-8")
        arms.rows(row("bash", "bash", "5.2.37"))
        skewed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(skewed.returncode, 1)
        self.assertIn("provides 5.2.37, older than the 5.3", skewed.stderr)


class TrackedRowCliTests(unittest.TestCase):
    """The command line: no checkout prints the notice and passes; a checkout
    without the issue fails."""

    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="catalog tracked ")
        self.addCleanup(temp.cleanup)
        self.fixture = NixArmFixture(Path(temp.name))
        self.fixture.recipe("rsync", "3.4.4")
        self.fixture.interface("rsync", "package rsync:\n  provisioning:\n" + nix_arm("rsync"))
        self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", TRACKED))
        self.pm = self.fixture.base / "reprobuild-pm"

    def run_cli(self, *extra, env=None):
        script = Path(__file__).with_name("check_catalog.py")
        command = [sys.executable, str(script), "--root", str(self.fixture.source),
                   "--interfaces", str(self.fixture.interfaces),
                   "--stdlib", str(self.fixture.stdlib),
                   "--nix-arm-versions", str(self.fixture.table), *extra]
        return subprocess.run(command, capture_output=True, text=True, env=env)

    def test_no_checkout_prints_unverified_and_passes(self):
        environment = dict(os.environ, REPROBUILD_PM_DIR=str(self.pm))
        result = self.run_cli(env=environment)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("tracked rows UNVERIFIED (no reprobuild-pm checkout): rsync",
                      result.stderr)

    def test_checkout_without_the_issue_fails(self):
        (self.pm / "issues").mkdir(parents=True)
        environment = dict(os.environ, REPROBUILD_PM_DIR=str(self.pm))
        result = self.run_cli(env=environment)
        self.assertEqual(result.returncode, 1)
        self.assertIn(f"issue {ISSUE} is not under", result.stderr)
        self.assertNotIn("UNVERIFIED", result.stderr)
        (self.pm / "issues" / ISSUE).write_text("# issue\n", encoding="utf-8")
        result = self.run_cli("--reprobuild-pm", str(self.pm))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("UNVERIFIED", result.stderr)


class NixArmFixture:
    """A source tree, an interface tree, a stdlib with a pin, and a table."""

    def __init__(self, base: Path):
        self.base = base
        self.source = base / "source"
        self.interfaces = base / "packages"
        self.stdlib = base / "repro_dsl_stdlib"
        self.table = base / "nix-arm-versions.tsv"
        for directory in (self.source, self.interfaces, self.stdlib / "packages"):
            directory.mkdir(parents=True, exist_ok=True)
        (self.stdlib / "nixpkgs_pin.nim").write_text(
            "const\n"
            f'  CanonicalNixpkgsRev* = "{PIN}"\n'
            '  CanonicalNixpkgsNarHash* = "sha256-AAAA="\n',
            encoding="utf-8")
        self.rows()

    def recipe(self, name, *versions):
        directory = self.source / name
        directory.mkdir(exist_ok=True)
        keys = "".join(f'    "{version}":\n      discard\n' for version in versions)
        (directory / "repro.nim").write_text(
            f"package {name}Source:\n  versions:\n    ## the pinned tag\n{keys}\n"
            "  fetch:\n    discard\n",
            encoding="utf-8")

    def interface(self, name, text):
        directory = self.interfaces / "interfaces" / name
        directory.mkdir(parents=True, exist_ok=True)
        (directory / "repro.nim").write_text(text, encoding="utf-8")

    def stdlib_module(self, name, text):
        (self.stdlib / "packages" / f"{name}.nim").write_text(text, encoding="utf-8")

    def rows(self, *rows, header=NIX_ARM_HEADER):
        lines = ["# comment", header, *rows] if header else ["# comment", *rows]
        self.table.write_text("\n".join(lines) + "\n", encoding="utf-8")

    def check(self, reprobuild_pm=None, notices=None):
        """Without a reprobuild-pm checkout unless one is passed."""
        return check_nix_arm_versions(
            self.source, self.interfaces, self.stdlib, self.table, TODAY,
            reprobuild_pm or self.base / "no-reprobuild-pm", notices)


def nix_arm(attribute, rev="CanonicalNixpkgsRev", indent="    "):
    rev_text = rev if rev == "CanonicalNixpkgsRev" else f'"{rev}"'
    return (f'{indent}nixPackage "nixpkgs#{attribute}", executablePath = "bin/x",\n'
            f"{indent}  nixpkgsRev = {rev_text},\n"
            f"{indent}  nixpkgsNarHash = CanonicalNixpkgsNarHash\n")


class NixArmVersionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="nix arm checks ")
        self.addCleanup(self.temp.cleanup)
        self.fixture = NixArmFixture(Path(self.temp.name))
        self.fixture.recipe("rsync", "3.4.4")
        self.fixture.interface("rsync", "package rsync:\n  provisioning:\n" + nix_arm("rsync"))

    def failures(self):
        return self.fixture.check()[1]

    def assert_one_failure(self, text):
        failures = self.failures()
        self.assertEqual(len(failures), 1, failures)
        self.assertIn(text, failures[0])

    def test_skewed_arm_fails(self):
        self.fixture.rows(row("rsync", "rsync", "3.4.1"))
        self.assert_one_failure("rsync: its Nix arm nixpkgs#rsync provides 3.4.1, older "
                                "than the 3.4.4 packages/source/rsync builds")

    def test_declared_skew_passes(self):
        self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", DECLARED))
        self.assertEqual(self.fixture.check(), (1, []))

    def test_equal_or_newer_arm_passes(self):
        for version in ("3.4.4", "3.4.10", "3.5", "3.4.4-unstable-2026-01-01"):
            with self.subTest(version=version):
                self.fixture.rows(row("rsync", "rsync", version))
                self.assertEqual(self.fixture.check(), (1, []))

    def test_declared_skew_that_no_longer_exists_fails(self):
        self.fixture.rows(row("rsync", "rsync", "3.4.4", "3.4.4..3.4.4", DECLARED))
        self.assert_one_failure("declares a skew, but its Nix arm provides 3.4.4")

    def test_declaration_holds_only_for_the_source_version_it_accepted(self):
        # The recipe moved on to 3.4.5: the advisories checked up to 3.4.4 do
        # not cover it, so the declaration no longer waives the skew.
        self.fixture.recipe("rsync", "3.4.5")
        for skew in (DECLARED, TRACKED):
            with self.subTest(skew=skew):
                self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", skew))
                self.assert_one_failure(
                    "declared skew accepted 3.4.1..3.4.4, but the Nix arm provides 3.4.1 "
                    "and the recipe builds 3.4.5")

    def test_declaration_holds_only_for_the_nix_version_it_accepted(self):
        # The pin moved and the arm now provides 3.4.2, still older: the
        # declaration was made for 3.4.1 and has to be revisited.
        for skew in (DECLARED, TRACKED):
            with self.subTest(skew=skew):
                self.fixture.rows(row("rsync", "rsync", "3.4.2", "3.4.1..3.4.4", skew))
                self.assert_one_failure(
                    "declared skew accepted 3.4.1..3.4.4, but the Nix arm provides 3.4.2")

    def reprobuild_pm(self, *issues):
        pm = self.fixture.base / "reprobuild-pm"
        (pm / "issues" / "closed").mkdir(parents=True, exist_ok=True)
        for issue in issues:
            (pm / "issues" / issue).write_text("# issue\n", encoding="utf-8")
        return pm

    def test_tracked_issue_that_exists_passes(self):
        self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", TRACKED))
        notices = []
        self.assertEqual(self.fixture.check(self.reprobuild_pm(ISSUE), notices), (1, []))
        self.assertEqual(notices, [])

    def test_tracked_issue_that_is_gone_fails(self):
        # Deleting the issue file closes it: the waiver must not outlive it.
        self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", TRACKED))
        pm = self.reprobuild_pm("2026-12-15-some-other-issue.md")
        failures = self.fixture.check(pm)[1]
        self.assertEqual(len(failures), 1, failures)
        self.assertIn(f"issue {ISSUE} is not under {pm / 'issues'}", failures[0])

    def test_without_reprobuild_pm_the_name_is_checked_with_a_notice(self):
        self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", TRACKED))
        notices = []
        self.assertEqual(self.fixture.check(notices=notices), (1, []))
        self.assertEqual(len(notices), 1, notices)
        self.assertEqual(notices,
                         ["tracked rows UNVERIFIED (no reprobuild-pm checkout): rsync"])
        self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4",
                              "tracked: reprobuild-pm issue rsync.md"))
        self.assert_one_failure("must read 'advisories checked")

    def test_tracked_issue_name_must_be_well_formed(self):
        malformed = {
            "no .md": TRACKED[:-3],
            "no date": "tracked: reprobuild-pm issue stdlib-rsync.md",
            "path, not a name": "tracked: reprobuild-pm issue issues/" + ISSUE,
            "upper case slug": "tracked: reprobuild-pm issue 2026-12-15-Rsync.md",
            "empty slug": "tracked: reprobuild-pm issue 2026-12-15-.md",
            "an id, not a file": "tracked: SEC-830",
            "trailing text": TRACKED + " (open)",
        }
        pm = self.reprobuild_pm(ISSUE)
        for name, skew in malformed.items():
            with self.subTest(name):
                self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", skew))
                failures = self.fixture.check(pm)[1]
                self.assertEqual(len(failures), 1, failures)
                self.assertIn("must read 'advisories checked", failures[0])
        for skew, message in (
                ("tracked: reprobuild-pm issue 2026-02-30-rsync.md", "not a date"),
                ("tracked: reprobuild-pm issue 2026-12-16-rsync.md", "in the future")):
            with self.subTest(skew):
                self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", skew))
                self.assert_one_failure(message)

    def test_only_the_listed_packages_may_declare_a_tracked_issue(self):
        self.fixture.recipe("grep", "3.12")
        self.fixture.interface("grep", "package grep:\n  provisioning:\n" + nix_arm("gnugrep"))
        issue = "2026-12-15-grep.md"
        self.fixture.rows(
            row("grep", "gnugrep", "3.11", "3.11..3.12", "tracked: reprobuild-pm issue " + issue),
            row("rsync", "rsync", "3.4.4"))
        failures = self.fixture.check(self.reprobuild_pm(issue))[1]
        self.assertEqual(len(failures), 1, failures)
        self.assertIn("only python3, rsync may declare a tracked issue", failures[0])

    def test_declared_skew_requires_an_advisory_note(self):
        cases = {
            "no note": ("The Nix arm follows the canonical pin.", "must read 'advisories"),
            "held": ("held for a decision", "must read 'advisories"),
            "note without findings": ("advisories checked 2026-12-14:", "must read"),
            "no date": ("advisories checked: none", "must read"),
            "not a date": ("advisories checked 2026-13-40: none", "is not a date"),
            "future date": ("advisories checked 2026-12-16: none", "in the future"),
            "date not ISO": ("advisories checked 14/12/2026: none", "must read"),
        }
        for name, (skew, message) in cases.items():
            with self.subTest(name):
                self.fixture.rows(row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", skew))
                self.assert_one_failure(message)

    def test_malformed_declarations_fail(self):
        cases = {
            "empty reason":
                (row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", ""), "empty field"),
            "reason without accepted versions":
                (row("rsync", "rsync", "3.4.1", "-", DECLARED), "go together"),
            "accepted versions without reason":
                (row("rsync", "rsync", "3.4.1", "3.4.1..3.4.4", "-"), "go together"),
            "accepted only the source version":
                (row("rsync", "rsync", "3.4.1", "3.4.4", DECLARED), "is not '<nix version>"),
            "accepted versions malformed":
                (row("rsync", "rsync", "3.4.1", "3.4.1..3 4", DECLARED),
                 "is not '<nix version>"),
            "missing column": (row("rsync", "rsync", "3.4.1").rsplit("\t", 1)[0], "expected 6"),
            "extra column": (row("rsync", "rsync", "3.4.1") + "\tx", "expected 6"),
            "spaces for tabs": (row("rsync", "rsync", "3.4.1").replace("\t", " "), "expected 6"),
            "padded field": (row("rsync", "rsync ", "3.4.1"), "surrounding whitespace"),
            "short revision": (row("rsync", "rsync", "3.4.1", rev="addf7cf5"), "not a 40-hex"),
            "bad version": (row("rsync", "rsync", "v 3"), "not a version"),
        }
        for name, (text, message) in cases.items():
            with self.subTest(name):
                self.fixture.rows(text)
                failures = self.failures()
                self.assertTrue(any(message in failure for failure in failures), failures)
                # The malformed row is not taken as a record of the arm.
                self.assertTrue(any("has no row" in failure for failure in failures),
                                failures)

    def test_duplicate_row_and_missing_header_fail(self):
        text = row("rsync", "rsync", "3.4.4")
        self.fixture.rows(text, text)
        self.assertIn("duplicate row", self.failures()[0])
        self.fixture.rows(text, header=None)
        failures = self.failures()
        self.assertTrue(any("row before the header" in f for f in failures), failures)
        self.assertTrue(any("header line" in f and "required" in f for f in failures),
                        failures)
        self.fixture.rows(text, header=NIX_ARM_HEADER.replace("\t", " "))
        self.assertTrue(any("required verbatim" in f for f in self.failures()))

    def test_missing_row_and_row_without_arm_fail(self):
        self.fixture.rows()
        self.assert_one_failure("rsync: nixpkgs#rsync (packages/interfaces/rsync/repro.nim:3) "
                                "has no row")
        self.fixture.rows(row("rsync", "rsync", "3.4.4"), row("zlib", "zlib", "1.3.1"))
        self.assert_one_failure("zlib zlib matches no nixpkgs# arm")

    def test_row_read_at_another_revision_fails(self):
        # The canonical pin moved, or the sibling is not at the locked revision:
        # the message names the checkout and the lock.
        self.fixture.rows(row("rsync", "rsync", "3.4.4", rev=OTHER_REV))
        failure = self.failures()[0]
        self.assertIn(f"was read at nixpkgs {OTHER_REV}, the arm pins {PIN}", failure)
        self.assertIn(f"reprobuild checkout at {self.fixture.stdlib}", failure)
        self.assertIn("revision repro.lock pins", failure)

    def test_arm_with_its_own_revision(self):
        self.fixture.interface(
            "rsync", "package rsync:\n  provisioning:\n" + nix_arm("rsync", OTHER_REV))
        self.fixture.rows(row("rsync", "rsync", "3.4.4", rev=OTHER_REV))
        self.assertEqual(self.fixture.check(), (1, []))
        self.fixture.rows(row("rsync", "rsync", "3.4.4"))
        self.assertIn("the arm pins " + OTHER_REV, self.failures()[0])

    def test_unpinned_arm_fails(self):
        self.fixture.interface(
            "rsync", 'package rsync:\n  provisioning:\n'
            '    nixPackage "nixpkgs#rsync", executablePath = "bin/rsync"\n')
        self.fixture.rows(row("rsync", "rsync", "3.4.4"))
        self.assertIn("pins no nixpkgsRev", self.failures()[0])

    def test_stdlib_arms_are_attributed_to_their_own_package_block(self):
        # A stdlib module may declare several packages; each arm belongs to
        # the package block it sits in, whatever form the name takes.
        self.fixture.recipe("grep", "3.12")
        self.fixture.recipe("find", "4.10.0")
        self.fixture.recipe("mkfs.ext4", "1.47.2")
        self.fixture.recipe("7zip", "25.01")
        self.fixture.stdlib_module(
            "host_tools",
            "import repro_dsl_stdlib/nixpkgs_pin\n\n"
            "package `grep`:\n  provisioning:\n" + nix_arm("gnugrep") +
            "\nconst Unused = 1\n\n"
            "package find:\n  provisioning:\n" + nix_arm("findutils") +
            "\npackage `mkfs.ext4`:  # a dotted name\n  provisioning:\n" +
            nix_arm("e2fsprogs") +
            '\npackage "7zip":\n  provisioning:\n' + nix_arm("_7zz"))
        self.fixture.rows(
            row("7zip", "_7zz", "25.01"),
            row("find", "findutils", "4.10.0"),
            row("grep", "gnugrep", "3.11"),
            row("mkfs.ext4", "e2fsprogs", "1.47.2"),
            row("rsync", "rsync", "3.4.4"))
        count, failures = self.fixture.check()
        self.assertEqual(count, 5)
        self.assertEqual(len(failures), 1, failures)
        self.assertIn("grep: its Nix arm nixpkgs#gnugrep provides 3.11, older than "
                      "the 3.12", failures[0])

    def test_unreadable_package_header_fails(self):
        self.fixture.stdlib_module(
            "odd", "package rsync of Thing:\n  provisioning:\n" + nix_arm("other"))
        self.fixture.rows(row("rsync", "rsync", "3.4.4"))
        failures = self.failures()
        self.assertTrue(any("odd.nim:1: cannot read the package header" in f
                            for f in failures), failures)

    def test_selector_the_arm_pattern_does_not_read_fails(self):
        forms = {
            "call syntax": 'package rsync:\n  provisioning:\n'
                           '    nixPackage("nixpkgs#rsync", executablePath = "bin/rsync",\n'
                           '      nixpkgsRev = CanonicalNixpkgsRev)\n',
            "const selector": 'const Sel = "nixpkgs#rsync"\npackage rsync:\n'
                              '  provisioning:\n    nixPackage Sel,\n'
                              '      nixpkgsRev = CanonicalNixpkgsRev\n',
            "named selector": 'package rsync:\n  provisioning:\n'
                              '    nixPackage selector = "nixpkgs#rsync",\n'
                              '      nixpkgsRev = CanonicalNixpkgsRev\n',
        }
        for name, text in forms.items():
            with self.subTest(name):
                self.fixture.stdlib_module("form", text)
                self.fixture.rows(row("rsync", "rsync", "3.4.4"))
                failures = self.failures()
                self.assertTrue(any("form.nim" in f and "outside the one form" in f
                                    for f in failures), failures)

    def test_selector_in_a_comment_is_not_an_arm(self):
        self.fixture.stdlib_module(
            "doc", '## realizes ``nixPackage "nixpkgs#rsync"`` on Linux\n'
                   '# nixPackage "nixpkgs#rsync"\npackage other:\n  discard\n')
        self.fixture.rows(row("rsync", "rsync", "3.4.4"))
        self.assertEqual(self.fixture.check(), (1, []))

    def test_newest_declared_release_is_compared_and_arms_without_recipes_ignored(self):
        self.fixture.recipe("rsync", "3.4.1", "3.4.4")
        self.fixture.interface(
            "shellcheck", "package shellcheck:\n  provisioning:\n" + nix_arm("shellcheck"))
        self.fixture.rows(row("rsync", "rsync", "3.4.1"))
        self.assertIn("older than the 3.4.4", self.failures()[0])

    def test_recipe_without_versions_fails(self):
        (self.fixture.source / "rsync" / "repro.nim").write_text(
            "package rsyncSource:\n  fetch:\n    discard\n", encoding="utf-8")
        self.fixture.rows(row("rsync", "rsync", "3.4.1"))
        self.assertIn("declares no release in versions:", self.failures()[0])

    def test_unreadable_version_block_fails(self):
        cases = {
            "leading v": ('    "v3.4.4":\n      discard\n', "'v3.4.4' is not a bare release"),
            "const key": ("    RsyncVersion:\n      discard\n", "cannot read 'RsyncVersion:'"),
            "field before any key": ('      sourceUrl = "x"\n    "3.4.4":\n      discard\n',
                                     "cannot read 'sourceUrl"),
        }
        for name, (block, message) in cases.items():
            with self.subTest(name):
                (self.fixture.source / "rsync" / "repro.nim").write_text(
                    f"package rsyncSource:\n  versions:\n{block}\n  fetch:\n    discard\n",
                    encoding="utf-8")
                self.fixture.rows(row("rsync", "rsync", "3.4.4"))
                self.assert_one_failure(message)

    def test_version_block_reader(self):
        source = ('package xSource:\n  versions:\n    ## the tag\n\n'
                  '    "1.0":\n      sourceRevision = "v1.0"\n'
                  '    # an older one\n    "0.9":\n      discard\n  fetch:\n'
                  '    "2.0":\n')
        self.assertEqual(source_versions(source), (["1.0", "0.9"], []))

    def test_missing_pin_fails(self):
        (self.fixture.stdlib / "nixpkgs_pin.nim").unlink()
        self.assertIn("canonical nixpkgs pin", self.failures()[0])

    def test_versions_order_as_nix_compares_them(self):
        # Each pair was checked against `builtins.compareVersions` (Nix 2.34).
        cases = [
            ("0.18", "0.18-20240915", -1), ("5.3p3", "5.2.37", 1),
            ("4.1.2-unstable-2025-09-06", "4.1.0", 1), ("1.0", "0.25.1", 1),
            ("2.3a", "2.3.1", -1), ("1.0pre1", "1.0", -1), ("2024.1", "2024.1", 0),
            ("1.2", "1.2.0", -1), ("6.10.0", "6.2.5", 1), ("1.0", "1.0a", -1),
            ("1.2.3", "1.2.3-unstable", -1),
            # A digit run above 2^31-1 is a string to Nix, not a number.
            ("1.2147483647", "1.3", 1), ("1.2147483648", "1.3", -1),
            ("1.99999999999", "1.3", -1), ("1.2147483648", "1.abc", -1),
        ]
        for left, right, expected in cases:
            with self.subTest(left=left, right=right):
                self.assertEqual(compare_versions(left, right), expected)
                self.assertEqual(compare_versions(right, left), -expected)


if __name__ == "__main__":
    unittest.main()
