"""Portable regression tests for the catalog's structural checks."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

from check_catalog import check_catalog


def unresolved(where, selector, name):
    return (f'{where}: "{selector}" names `{name}`, which no package provides: '
            f"no recipe or interface of this catalog and no package of "
            f"reprobuild's standard library declares it")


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

    def recipe_aliases(self, *aliases):
        directory = self.engine / "libs" / "repro_tool_profiles" / "src"
        directory.mkdir(parents=True)
        (directory / "repro_tool_profiles.nim").write_text(
            "const FromSourceRecipeAliases* = [\n" + "".join(
                f'  (dependency: "{dependency}", recipe: "{recipe}"),\n'
                for dependency, recipe in aliases) + "]\n",
            encoding="utf-8")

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
            unresolved("player: repro.nim:3: buildDeps", "sdl2 >=2.0", "sdl2"),
        ])

    def test_dependencies_resolve_against_catalog_and_stdlib(self):
        # Every kind of provider, every dependency block in block and inline
        # form, version ranges, string spellings, a Nimble package, `when`
        # branches, variant gates and a named block: nothing to report.
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.recipe("systemd", "package systemdSource:\n  discard\n")
        self.interface("lua", "package lua:\n  discard\n")
        self.stdlib_package("pkg_7zip", 'package "7zip":\n  discard\n')
        self.recipe_aliases(("libudev", "systemd"))
        self.recipe("app", "\n".join([
            "package appSource:",
            "  nativeBuildDeps:",
            "    ## The host compiler.",
            '    "gcc >=11"',
            "    when not defined(windows):",
            '      "pkg-config >=0.29"',
            "    else:",
            '      r"7zip"',
            "  buildDeps:",
            '    "zlib >=1.2 <2"  # a sibling source recipe',
            "    case scripting.value",
            '    of "lua":',
            '      "lua"',
            "    if udev.value:",
            '      "libudev"',
            "    else:",
            "      discard",
            '  runtimeDeps "zlib", """7zip"""',
            "  uses:",
            "    linux:",
            '      "nimble:jsony"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root), (3, []))

    def test_every_dependency_block_is_resolved(self):
        blocks = ("nativeBuildDeps", "buildDeps", "runtimeDeps", "uses")
        self.recipe("app", "package appSource:\n" + "".join(
            f'  {block}:\n    "missing-{block}"\n' for block in blocks))
        failures = check_catalog(self.root)[1]
        self.assertEqual(failures, [
            unresolved(f"app: repro.nim:{3 + 2 * index}: {block}",
                       f"missing-{block}", f"missing-{block}")
            for index, block in enumerate(blocks)])

    def test_block_heads_are_read_as_the_dsl_reads_them(self):
        # Heads compare ignoring case and underscores, and take inline
        # entries; `dslDeps:` names workspace projects, not packages.
        self.recipe("app", "\n".join([
            "package appSource:",
            "  native_build_deps:",
            '    "missing-a"',
            '  runtimeDeps "missing-b", "missing-c"',
            '  buildDeps: "missing-d"',
            "  dslDeps:",
            '    "reprobuild"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root)[1], [
            unresolved("app: repro.nim:3: native_build_deps", "missing-a", "missing-a"),
            unresolved("app: repro.nim:4: runtimeDeps", "missing-b", "missing-b"),
            unresolved("app: repro.nim:4: runtimeDeps", "missing-c", "missing-c"),
            unresolved("app: repro.nim:5: buildDeps", "missing-d", "missing-d"),
        ])

    def test_selector_is_the_first_word(self):
        # reprobuild reads `gcc>=11` as one name, which nothing declares.
        self.recipe("app", 'package appSource:\n  nativeBuildDeps:\n    "gcc>=11"\n')
        self.assertEqual(check_catalog(self.root)[1], [
            unresolved("app: repro.nim:3: nativeBuildDeps", "gcc>=11", "gcc>=11"),
        ])

    def test_names_under_every_arm_and_namespace_are_resolved(self):
        self.recipe("app", "\n".join([
            "package appSource:",
            "  buildDeps:",
            "    case display.value",
            '    of "x11":',
            '      "libx11"',
            '    of "wayland":',
            '      "wayland"',
            "  runtimeDeps:",
            '    "pypi:requests"',
            '    "nimble:"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root)[1], [
            "app: repro.nim:9: runtimeDeps: 'pypi:requests' names the namespace "
            "`pypi:`, which no ecosystem defines (known: nimble)",
            "app: repro.nim:10: runtimeDeps: 'nimble:' names no package after `nimble:`",
            unresolved("app: repro.nim:5: buildDeps", "libx11", "libx11"),
            unresolved("app: repro.nim:7: buildDeps", "wayland", "wayland"),
        ])

    def test_recipe_alias_resolves_only_to_a_catalog_recipe(self):
        self.recipe("systemd", "package systemdSource:\n  discard\n")
        self.recipe_aliases(("libudev", "systemd"), ("libfoo", "foo"))
        self.recipe("app", "\n".join([
            "package appSource:",
            "  buildDeps:",
            '    "LibUdev"',
            '    "libfoo"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root)[1], [
            unresolved("app: repro.nim:4: buildDeps", "libfoo", "libfoo"),
        ])

    def test_only_an_interface_named_after_its_package_defines_a_name(self):
        # A contribution adds realizations to a name defined elsewhere, and
        # the catalog finds an interface by its directory.
        self.contribution("viewer-archive", 'provisioningFor "viewer":\n  discard\n')
        self.interface("editor", "package writer:\n  discard\n")
        self.recipe("app", "\n".join([
            "package appSource:",
            "  runtimeDeps:",
            '    "viewer"',
            '    "editor"',
            '    "writer"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root)[1], [
            unresolved("app: repro.nim:3: runtimeDeps", "viewer", "viewer"),
            unresolved("app: repro.nim:4: runtimeDeps", "editor", "editor"),
            unresolved("app: repro.nim:5: runtimeDeps", "writer", "writer"),
        ])

    def test_interface_dependencies_are_resolved(self):
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.interface("viewer", "\n".join([
            "package viewer:",
            "  runtimeDeps:",
            '    "zlib"',
            '    "sdl2"',
            "",
        ]))
        self.assertEqual(check_catalog(self.root)[1], [
            unresolved("interfaces/viewer: repro.nim:4: runtimeDeps", "sdl2", "sdl2"),
        ])

    def test_private_recipe_identity_is_not_a_package_name(self):
        self.recipe("zlib", "package zlibSource:\n  discard\n")
        self.recipe("app", 'package appSource:\n  buildDeps:\n    "zlibSource"\n')
        self.assertEqual(check_catalog(self.root)[1], [
            unresolved("app: repro.nim:3: buildDeps", "zlibSource", "zlibSource"),
        ])

    def test_unreadable_dependency_entry_fails(self):
        self.recipe("app", "\n".join([
            "package appSource:",
            "  buildDeps:",
            "    SdlSelector",
            '    "nim >=2.2 <3.0" as nim2',
            '    ""',
            "",
        ]))
        not_literal = ("entry is not a string literal; this check reads "
                       "dependency names as text, so spell the selector out "
                       "(\"zlib >=1.2\")")
        self.assertEqual(check_catalog(self.root)[1], [
            f"app: repro.nim:3: buildDeps: {not_literal}",
            f"app: repro.nim:4: buildDeps: {not_literal}",
            'app: repro.nim:5: buildDeps: "" names no package',
        ])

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
        missing = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(missing.returncode, 1, missing.stdout)
        self.assertIn(unresolved("player: repro.nim:3: runtimeDeps", "sdl2", "sdl2"),
                      missing.stderr)


if __name__ == "__main__":
    unittest.main()
