"""Portable regression tests for the catalog's structural checks."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from check_catalog import check_catalog


FIXTURES = Path(__file__).resolve().parents[1] / "tests" / "fixtures" / "python-launchers"


def nim_string(text):
    """`text` as a Nim string literal."""
    escaped = text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return '"' + escaped + '"'


def launcher_recipe(script, runtime='"python3 >=3.11"', native=""):
    """A recipe whose build writes `script` as its launcher: once as a Nim
    function, one string per line joined with `&`, and once as printf's
    format string, the two ways the catalog writes launchers."""
    lines = script.splitlines(keepends=True)
    body = " &\n    ".join(nim_string(line) for line in lines)
    printf_format = "printf '" + script.replace("\n", "\\n") + "' > $out/bin/demo-printf"
    return (
        "import std/os\n"
        "import repro_project_dsl\n\n"
        "func demoLauncher(): string =\n"
        "  ## The launcher.\n"
        f"  {body}\n\n"
        "package demoSource:\n"
        + (f"  nativeBuildDeps:\n    {native}\n" if native else "")
        + "  executable demo:\n"
        "    build:\n"
        "      shell \"printf '%s' \" & quoteShell(demoLauncher()) & \" > $out/bin/demo\"\n"
        f"      shell {nim_string(printf_format)}\n"
        "  runtimeDeps:\n"
        f"    {runtime}\n"
    )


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
        command = [sys.executable, str(script), "--root", str(self.root)]
        failed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(failed.returncode, 1)
        self.assertIn("no source recipes", failed.stderr)
        self.recipe("bash", "package bashSource:\n")
        passed = subprocess.run(command, capture_output=True, text=True)
        self.assertEqual(passed.returncode, 0, passed.stderr)
        self.assertIn("Validated 1 source recipes", passed.stdout)



class PythonLauncherTests(unittest.TestCase):
    """`python3 -c`, `-m` and `-` put the working directory first on
    sys.path, so a `random.py` planted where a launcher is started from runs
    in its place. Launchers must run `python3 -P` (or set PYTHONSAFEPATH)
    and require python3 >=3.11, the first version with either."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="launcher checks ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def failures(self, source, name="demo"):
        directory = self.root / name
        directory.mkdir(exist_ok=True)
        (directory / "repro.nim").write_text(source, encoding="utf-8")
        return check_catalog(self.root)[1]

    def test_fixture_launchers_without_safe_path_are_rejected(self):
        count, failures = check_catalog(FIXTURES)
        self.assertEqual(count, 3)
        self.assertEqual(len(failures), 2, failures)
        command, module = failures
        self.assertTrue(command.startswith("unsafe-command: repro.nim:26: "), command)
        self.assertIn("python3 -s -c", command)
        self.assertTrue(module.startswith("unsafe-module: repro.nim:19: "), module)
        self.assertIn("python3 -m", module)
        for failure in failures:
            self.assertIn("working directory", failure)
            self.assertIn("-P", failure)
        self.assertFalse([f for f in failures if f.startswith("safe-launchers")])

    def test_cli_rejects_the_fixture_catalog(self):
        script = Path(__file__).with_name("check_catalog.py")
        result = subprocess.run(
            [sys.executable, str(script), "--root", str(FIXTURES)],
            capture_output=True, text=True)
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("unsafe-command: repro.nim:26:", result.stderr)
        self.assertIn("unsafe-module: repro.nim:19:", result.stderr)
        self.assertNotIn("safe-launchers", result.stderr)

    def test_unsafe_launchers_are_rejected(self):
        for script in [
            'exec python3 -c "import demo" "$@"\n',
            "exec python3 -m demo \"$@\"\n",
            'exec python3 -sc "import demo" "$@"\n',
            "exec python3 -Es -m demo \"$@\"\n",
            "exec python3 -X utf8 -W ignore -m demo \"$@\"\n",
            "exec python3 -Wignore -m demo \"$@\"\n",
            # After the module name, -P is the program's argument.
            "exec python3 -m demo -P \"$@\"\n",
            "exec python3.13 -m demo \"$@\"\n",
            "exec /usr/bin/env python3 -m demo \"$@\"\n",
            'exec "$PYTHON" -m demo "$@"\n',
            'exec python3 - "$@" <<EOF\nimport demo\nEOF\n',
            "python3 -m demo \"$@\"\n",
            # Empty, or assigned but not exported: Python never sees it.
            "PYTHONSAFEPATH= exec python3 -m demo \"$@\"\n",
            "PYTHONSAFEPATH=1\nexec python3 -m demo \"$@\"\n",
        ]:
            with self.subTest(script=script):
                failures = self.failures(launcher_recipe("#!/bin/sh\n" + script))
                self.assertEqual(len(failures), 2, failures)
                for failure in failures:
                    self.assertIn("working directory", failure)

    def test_safe_launchers_are_accepted(self):
        for script in [
            'exec python3 -P -c "import demo" "$@"\n',
            "exec python3 -P -m demo \"$@\"\n",
            "exec python3 -sP -m demo \"$@\"\n",
            'exec python3 -Ps -c "import demo" "$@"\n',
            "exec python3 -X utf8 -P -m demo \"$@\"\n",
            "exec python3 -I -m demo \"$@\"\n",
            'exec python3 -EsI -c "import demo" "$@"\n',
            "PYTHONSAFEPATH=1 exec python3 -m demo \"$@\"\n",
            'PYTHONPATH="$root" PYTHONSAFEPATH=1 exec python3 -m demo "$@"\n',
            "exec env PYTHONSAFEPATH=1 python3 -m demo \"$@\"\n",
            "export PYTHONSAFEPATH=1\nexec python3 -m demo \"$@\"\n",
            "PYTHONSAFEPATH=1\nexport PYTHONSAFEPATH\nexec python3 -m demo \"$@\"\n",
            # A script's own directory goes first, not the working directory.
            'exec python3 "$root/share/demo/main.py" "$@"\n',
            # An interpreter wrapper: the caller chooses the mode.
            'exec python3 "$@"\n',
        ]:
            with self.subTest(script=script):
                self.assertEqual(
                    self.failures(launcher_recipe("#!/bin/sh\n" + script)), [])

    def test_build_steps_and_comments_are_not_launchers(self):
        source = (
            "## Runs `exec python3 -m demo \"$@\"` once installed.\n"
            "package demoSource:\n"
            "  executable demo:\n"
            "    build:\n"
            "      # exec python3 -m demo \"$@\"\n"
            "      shell \"cd $extracted && python3 -c 'import demo'\"\n"
            "      shell \"python3 -m zipfile -e $extracted/demo.zip $out/share\"\n"
            "      shell \"PYTHONPATH=$out/share python3 -s -c \\\"import demo\\\"\"\n"
            "  runtimeDeps:\n"
            "    \"python3\"\n"
        )
        self.assertEqual(self.failures(source), [])

    def test_runtime_python3_floor(self):
        for runtime, native, expected in [
            ('"python3 >=3.11"', "", None),
            ('"python3 >=3.13 <4"', "", None),
            ('"python3 >=3.11"', '"python3 >=3.11"', None),
            ('"python3 >=3.10"', "", 'repro.nim:15: "python3 >=3.10"'),
            ('"python3"', "", 'repro.nim:15: "python3"'),
            ('"python3 >=3.11"', '"python3 >=3.8"', 'repro.nim:11: "python3 >=3.8"'),
            ("discard", "", 'runtimeDeps "python3 >=3.11"'),
            ('"sh"', "", 'runtimeDeps "python3 >=3.11"'),
        ]:
            with self.subTest(runtime=runtime, native=native):
                failures = self.failures(launcher_recipe(
                    "#!/bin/sh\nexec python3 -P -m demo \"$@\"\n",
                    runtime=runtime, native=native))
                if expected is None:
                    self.assertEqual(failures, [])
                else:
                    self.assertEqual(len(failures), 1, failures)
                    self.assertIn(expected, failures[0])
                    self.assertIn("3.11", failures[0])

    def test_isolated_launchers_need_no_floor(self):
        # -I has kept the working directory off sys.path since Python 3.4.
        isolated = "#!/bin/sh\nexec python3 -I -c \"import demo\" \"$@\"\n"
        self.assertEqual(self.failures(launcher_recipe(
            isolated, runtime='"python3 >=3.8"')), [])

    def test_host_interpreter_needs_the_flag(self):
        # Nothing in the recipe can hold the host's interpreter to 3.11, and
        # an older one ignores PYTHONSAFEPATH but refuses -P.
        host = "#!/bin/sh\nPYTHONSAFEPATH=1 exec /usr/bin/python3 -m demo \"$@\"\n"
        failures = self.failures(launcher_recipe(host, runtime="discard"))
        self.assertEqual(len(failures), 2, failures)
        for failure in failures:
            self.assertIn("/usr/bin/python3 -m demo", failure)
            self.assertIn("-P", failure)
        flagged = "#!/bin/sh\nexec /usr/bin/python3 -P -m demo \"$@\"\n"
        self.assertEqual(self.failures(launcher_recipe(flagged, runtime="discard")), [])

    def test_launcher_shipped_as_a_file(self):
        directory = self.root / "demo"
        directory.mkdir()
        (directory / "repro.nim").write_text(
            "package demoSource:\n  runtimeDeps:\n    \"python3 >=3.11\"\n",
            encoding="utf-8")
        (directory / "demo.sh").write_text(
            "#!/bin/sh\nexec python3 -m demo \"$@\"\n", encoding="utf-8")
        failures = check_catalog(self.root)[1]
        self.assertEqual(len(failures), 1, failures)
        self.assertTrue(failures[0].startswith("demo: demo.sh:2: "), failures[0])

    def test_flags_the_lint_cannot_read_are_rejected(self):
        # The flags come from an argument, so nothing shows -P is among them.
        source = (
            "func demoLauncher(flags: string): string =\n"
            "  \"#!/bin/sh\\n\" &\n"
            "    \"exec python3 \" & flags & \" \\\"$@\\\"\\n\"\n"
            "package demoSource:\n"
            "  runtimeDeps:\n"
            "    \"python3 >=3.11\"\n"
        )
        failures = self.failures(source)
        self.assertEqual(len(failures), 1, failures)
        self.assertTrue(failures[0].startswith("demo: repro.nim:3: "), failures[0])
        self.assertIn("literally", failures[0])


if __name__ == "__main__":
    unittest.main()
