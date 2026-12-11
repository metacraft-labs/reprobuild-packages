"""Portable regression tests for the catalog's structural checks."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

from check_catalog import check_catalog


class CatalogTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="catalog checks ")
        self.addCleanup(self.temp.cleanup)
        workspace = Path(self.temp.name)
        # A catalog checkout (`packages/source`, `packages/interfaces`,
        # `packages/contributions`) beside the engine checkout whose standard
        # library resolves the names the catalog does not provide.
        self.catalog = workspace / "packages"
        self.root = self.catalog / "source"
        self.root.mkdir(parents=True)
        self.engine = workspace / "reprobuild"
        self.stdlib_package("pkg_config", "package `pkg-config`:\n  discard\n")
        self.stdlib_package("gcc", "package gcc:\n  discard\n")
        engine = mock.patch.dict(os.environ, {"REPROBUILD_SRC": str(self.engine)})
        engine.start()
        self.addCleanup(engine.stop)

    def recipe(self, name, source):
        directory = self.root / name
        directory.mkdir()
        (directory / "repro.nim").write_text(source, encoding="utf-8")

    def interface(self, name, source):
        directory = self.catalog / "interfaces" / name
        directory.mkdir(parents=True)
        (directory / "repro.nim").write_text(source, encoding="utf-8")

    def contribution(self, name, source):
        directory = self.catalog / "contributions" / name
        directory.mkdir(parents=True)
        (directory / "repro.nim").write_text(source, encoding="utf-8")

    def stdlib_package(self, module, source):
        directory = (self.engine / "libs" / "repro_dsl_stdlib" / "src" /
                     "repro_dsl_stdlib" / "packages")
        directory.mkdir(parents=True, exist_ok=True)
        (directory / f"{module}.nim").write_text(source, encoding="utf-8")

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

    def test_dependency_no_package_provides_fails(self):
        self.recipe("player", 'package playerSource:\n  buildDeps:\n    "sdl2 >=2.0"\n')
        self.assertEqual(check_catalog(self.root)[1], [
            "player: repro.nim:3: buildDeps names 'sdl2', which no catalog "
            "recipe, interface or contribution and no reprobuild stdlib "
            "package provides",
        ])

    def test_dependencies_resolve_against_catalog_and_stdlib(self):
        # Every kind of provider, every dependency block, a version
        # constraint and a platform-conditional entry: nothing to report.
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.interface("lua", "package lua:\n  discard\n")
        self.contribution("rustup", 'provisioningFor "rustup":\n  discard\n')
        self.stdlib_package("pkg_7zip", 'package "7zip":\n  discard\n')
        self.recipe("app", "\n".join([
            "package appSource:",
            "  nativeBuildDeps:",
            '    ## The host compiler.',
            '    "gcc >=11"',
            "    when not defined(windows):",
            '      "pkg-config"',
            "  buildDeps:",
            '    "zlib >=1.2"  # a sibling source recipe',
            '    "lua"',
            "  runtimeDeps:",
            '    "rustup"',
            '    "7zip"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root), (2, []))

    def test_every_dependency_block_is_resolved(self):
        blocks = ("nativeBuildDeps", "buildDeps", "runtimeDeps", "testDeps", "uses")
        self.recipe("app", "package appSource:\n" + "".join(
            f'  {block}:\n    "missing-{block}"\n' for block in blocks))
        failures = check_catalog(self.root)[1]
        self.assertEqual(len(failures), len(blocks), failures)
        for block, failure in zip(blocks, failures):
            self.assertIn(f"{block} names 'missing-{block}'", failure)

    def test_interface_dependencies_are_resolved(self):
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.interface("viewer", '\n'.join([
            "package viewer:",
            "  runtimeDeps:",
            '    "zlib"',
            '    "sdl2"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root)[1], [
            "interfaces/viewer: repro.nim:4: runtimeDeps names 'sdl2', which no "
            "catalog recipe, interface or contribution and no reprobuild stdlib "
            "package provides",
        ])

    def test_private_recipe_identity_is_not_a_package_name(self):
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.recipe("app", 'package appSource:\n  buildDeps:\n    "zlibSource"\n')
        failures = check_catalog(self.root)[1]
        self.assertEqual(len(failures), 1, failures)
        self.assertIn("app: repro.nim:3: buildDeps names 'zlibSource'", failures[0])

    def test_unreadable_dependency_entry_fails(self):
        self.recipe("app", "\n".join([
            "package appSource:",
            "  buildDeps:",
            "    SdlSelector",
            '    ""',
            "",
        ]))
        failures = check_catalog(self.root)[1]
        self.assertEqual(len(failures), 2, failures)
        self.assertIn("app: repro.nim:3: buildDeps entry", failures[0])
        self.assertIn("app: repro.nim:4: buildDeps entry", failures[1])

    def test_missing_engine_fails_only_for_names_outside_the_catalog(self):
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.recipe("app", 'package appSource:\n  buildDeps:\n    "zlib"\n')
        absent = Path(self.temp.name) / "no-reprobuild"
        with mock.patch.dict(os.environ, {"REPROBUILD_SRC": str(absent)}):
            self.assertEqual(check_catalog(self.root), (2, []))
            self.recipe("tool", 'package toolSource:\n  nativeBuildDeps:\n    "gcc"\n')
            failures = check_catalog(self.root)[1]
        self.assertEqual(len(failures), 1, failures)
        self.assertIn(str(absent), failures[0])
        self.assertIn("REPROBUILD_SRC", failures[0])

    def test_cli_exit_status_and_diagnostics(self):
        script = Path(__file__).with_name("check_catalog.py")
        command = [sys.executable, str(script), "--root", str(self.root)]
        failed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(failed.returncode, 1)
        self.assertIn("no source recipes", failed.stderr)
        self.recipe("bash", "package bashSource:\n")
        passed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(passed.returncode, 0, passed.stderr)
        self.assertIn("Validated 1 source recipes", passed.stdout)
        self.recipe("player", 'package playerSource:\n  runtimeDeps:\n    "sdl2"\n')
        unresolved = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(unresolved.returncode, 1, unresolved.stdout)
        self.assertIn("player: repro.nim:3: runtimeDeps names 'sdl2'", unresolved.stderr)


if __name__ == "__main__":
    unittest.main()
