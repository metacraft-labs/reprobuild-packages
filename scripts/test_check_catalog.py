"""Portable regression tests for the catalog's structural checks."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from check_catalog import check_catalog, unwrapped_entry_scripts


FIXTURES = Path(__file__).resolve().parents[1] / "tests" / "fixtures" / "python-launchers"
ENTRY_FIXTURES = FIXTURES.with_name("python-entry-scripts")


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


def entry_recipe(*steps, runtime='"python3 >=3.11"', native='"sh"'):
    """A recipe whose build runs `steps`, each a shell command, or Nim code
    when it starts with `=`."""
    lines = "".join(
        f"      shell {step[1:]}\n" if step.startswith("=") else f"      shell {nim_string(step)}\n"
        for step in steps)
    return (
        "import repro_project_dsl\n"
        "import ../python_entry_launcher\n\n"
        "package demoSource:\n"
        f"  nativeBuildDeps:\n    {native}\n"
        "  executable demo:\n"
        "    build:\n"
        f"{lines}"
        "  runtimeDeps:\n"
        f"    {runtime}\n"
    )


class PythonEntryScriptTests(unittest.TestCase):
    """Upstream entry scripts that start with `#!/usr/bin/env python3` (or
    `python`), such as ddgr's and tremc's, run without -P, without
    PYTHONSAFEPATH and with the caller's whole PYTHONPATH, where an empty or
    relative entry names the working directory or one below it. A recipe
    installs them with the standard launcher, `installPythonEntry`."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="entry checks ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def failures(self, source, name="demo", files=()):
        directory = self.root / name
        directory.mkdir(exist_ok=True)
        (directory / "repro.nim").write_text(source, encoding="utf-8")
        for relative, content in files:
            (directory / relative).parent.mkdir(parents=True, exist_ok=True)
            (directory / relative).write_text(content, encoding="utf-8")
        return check_catalog(self.root)[1]

    def test_fixture_entry_scripts(self):
        count, failures = check_catalog(ENTRY_FIXTURES)
        self.assertEqual(count, 3)
        self.assertEqual(len(failures), 2, failures)
        unwrapped, written = failures
        self.assertTrue(unwrapped.startswith(
            "unwrapped-entry: repro.nim:24: `cp $extracted/demo $out/bin/demo`"), unwrapped)
        self.assertTrue(written.startswith("written-entry: repro.nim:22: "), written)
        self.assertIn("#!/usr/bin/env python3", written)
        for failure in failures:
            self.assertIn("installPythonEntry", failure)

    def test_cli_rejects_the_entry_fixtures(self):
        script = Path(__file__).with_name("check_catalog.py")
        result = subprocess.run(
            [sys.executable, str(script), "--root", str(ENTRY_FIXTURES)],
            capture_output=True, text=True)
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertIn("unwrapped-entry: repro.nim:24:", result.stderr)
        self.assertIn("written-entry: repro.nim:22:", result.stderr)
        self.assertNotIn("wrapped-entry:", result.stderr.replace("unwrapped-entry:", ""))

    def test_upstream_scripts_installed_as_is_are_rejected(self):
        for step in [
            "cp $extracted/ddgr $out/bin/ddgr && chmod 755 $out/bin/ddgr",
            "cp $extracted/tremc $out/bin/tremc",
            "cp $extracted/tremc $out/bin/",
            "cp -p $extracted/tremc $out/bin/tremc",
            "cp -t $out/bin $extracted/tremc",
            "cp --target-directory=$out/bin $extracted/tremc",
            "install -m 755 $extracted/tremc $out/bin/tremc",
            "install -Dm755 $extracted/tremc $out/bin/tremc",
            "install -D -m 0755 $extracted/tremc $out/sbin/tremc",
            "ln -s ../share/tremc/tremc.py $out/bin/tremc",
            "ln -sf ../share/tremc/tremc.py ${out}/bin/tremc",
            "mv $out/share/tremc/tremc $out/bin/tremc",
            "cp $extracted/helper $out/libexec/helper",
            "mkdir -p $out/bin; cp $extracted/tremc $out/bin/tremc; chmod +x $out/bin/tremc",
        ]:
            with self.subTest(step=step):
                failures = self.failures(entry_recipe(step, runtime='"python3"'))
                self.assertEqual(len(failures), 1, failures)
                self.assertIn("installs an entry point in a recipe that runs Python", failures[0])
                self.assertIn("installPythonEntry", failures[0])

    def test_any_python_runtime_dependency_counts(self):
        step = "cp $extracted/demo $out/bin/demo"
        for runtime in ['"python3"', '"python3 >=3.8"', '"python"', '"python3.12"',
                        '"python3-with-modules"']:
            with self.subTest(runtime=runtime):
                self.assertEqual(len(self.failures(entry_recipe(step, runtime=runtime))), 1)

    def test_other_installs_are_not_entry_scripts(self):
        for step, runtime in [
            # No Python at run time: whatever it installs does not start it.
            ("cp $extracted/demo $out/bin/demo", '"sh"'),
            ("cp $extracted/demo $out/bin/demo", "discard"),
            # Not an entry directory.
            ("cp -a $extracted/demo $out/share/demo/", '"python3"'),
            ("cp $extracted/demo.py $out/lib/python3.13/site-packages/", '"python3"'),
            # Directories and modes, not files.
            ("mkdir -p $out/bin $out/libexec", '"python3"'),
            ("install -d $out/bin", '"python3"'),
            ("install -d -m 755 $out/bin", '"python3"'),
            ("chmod 755 $out/bin/demo", '"python3"'),
            # The standard launcher.
            ("=installPythonEntry(\"$extracted/demo\", \"demo\")", '"python3 >=3.11"'),
        ]:
            with self.subTest(step=step, runtime=runtime):
                self.assertEqual(self.failures(entry_recipe(step, runtime=runtime)), [])

    def test_standard_launcher_needs_python_3_11(self):
        step = "=installPythonEntry(\"$extracted/demo\", \"demo\")"
        for runtime, native, expected in [
            ('"python3 >=3.11"', '"sh"', None),
            ('"python3 >=3.13"', '"python3 >=3.11"', None),
            ('"python3 >=3.8"', '"sh"', 'repro.nim:11: "python3 >=3.8"'),
            ('"python3"', '"sh"', 'repro.nim:11: "python3"'),
            ('"python3 >=3.11"', '"python3 >=3.8"', 'repro.nim:6: "python3 >=3.8"'),
            ("discard", '"sh"', 'runtimeDeps "python3 >=3.11"'),
        ]:
            with self.subTest(runtime=runtime, native=native):
                failures = self.failures(entry_recipe(step, runtime=runtime, native=native))
                if expected is None:
                    self.assertEqual(failures, [])
                else:
                    self.assertEqual(len(failures), 1, failures)
                    self.assertIn(expected, failures[0])
                    self.assertIn("-P", failures[0])

    def test_standard_launcher_interpreters(self):
        with_modules = ('=installPythonEntry("$extracted/demo", "demo", '
                        'interpreter = "python3-with-modules")')
        self.assertEqual(self.failures(
            entry_recipe(with_modules, runtime='"python3-with-modules"')), [])
        for interpreter, shown in [('"python3.10"', "`python3.10`"),
                                   ("someInterpreter", "cannot read")]:
            with self.subTest(interpreter=interpreter):
                step = ('=installPythonEntry("$extracted/demo", "demo", '
                        f"interpreter = {interpreter})")
                failures = self.failures(entry_recipe(step, runtime='"python3 >=3.11"'))
                self.assertEqual(len(failures), 1, failures)
                self.assertIn(shown, failures[0])

    def test_python_lines_written_by_the_recipe(self):
        for step in [
            "printf '#!/usr/bin/env python3\\nimport demo\\n' > $out/bin/demo",
            "printf '#!/usr/bin/env python\\nimport demo\\n' > $out/bin/demo",
            "printf '#!/usr/bin/python3\\nimport demo\\n' > $out/bin/demo",
            "printf '#!/usr/bin/env -S python3 -u\\nimport demo\\n' > $out/bin/demo",
            "sed -i '1s|.*|#!/usr/bin/env python3-with-modules|' tools/demo.in",
        ]:
            with self.subTest(step=step):
                failures = self.failures(entry_recipe(step, runtime='"sh"'))
                self.assertEqual(len(failures), 1, failures)
                self.assertIn("writes the Python entry script line `#!", failures[0])
        # A launcher that starts Python itself is the launcher rule's.
        self.assertEqual(self.failures(entry_recipe(
            "printf '#!/bin/sh\\nexec python3 -P -m demo \"$@\"\\n' > $out/bin/demo")), [])

    def test_a_recipe_with_the_standard_launcher_may_keep_the_line(self):
        # gobject-introspection's build runs its tools from the build tree
        # through their `#!` line; the installed copies run behind launchers.
        source = entry_recipe(
            "sed -i '1s|.*|#!/usr/bin/env python3-with-modules|' tools/demo.in",
            '=installPythonEntry("$extracted/demo", "demo", '
            'interpreter = "python3-with-modules")',
            runtime='"python3-with-modules"')
        self.assertEqual(self.failures(source), [])

    def test_shipped_python_scripts(self):
        script = ("demo.py", "#!/usr/bin/env python3\nprint('demo')\n")
        installed = entry_recipe(
            '="cp " & sourcePackagePath("demo", "demo.py") & " $out/bin/demo"',
            runtime='"sh"')
        failures = self.failures(installed, files=[script])
        self.assertEqual(len(failures), 1, failures)
        self.assertTrue(failures[0].startswith(
            "demo: repro.nim:9: `cp ...demo...demo.py... $out/bin/demo` installs demo.py, "
            "a Python entry script (`#!/usr/bin/env python3`)"), failures[0])
        # Run at build time, it is not installed.
        build_step = entry_recipe(
            '="python3 " & sourcePackagePath("other", "demo.py")', runtime='"sh"')
        failures = self.failures(build_step, name="other", files=[script])
        self.assertEqual([f for f in failures if f.startswith("other:")], [])


class InstalledPrefixTests(unittest.TestCase):
    """`check_catalog.py --installed PREFIX` reads what a build installed:
    an executable in bin, sbin or libexec whose first line starts Python is
    an entry script without the standard launcher."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="installed prefix ")
        self.addCleanup(self.temp.cleanup)
        self.prefix = Path(self.temp.name)

    def write(self, relative, content, mode):
        path = self.prefix / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
        path.chmod(mode)

    def run_check(self):
        script = Path(__file__).with_name("check_catalog.py")
        return subprocess.run(
            [sys.executable, str(script), "--installed", str(self.prefix)],
            capture_output=True, text=True)

    def test_unwrapped_entry_scripts_are_rejected(self):
        for relative, line in [
            ("bin/ddgr", "#!/usr/bin/env python3"),
            ("bin/tremc", "#!/usr/bin/env python"),
            ("sbin/demo", "#!/usr/bin/python3.13"),
            ("libexec/demo/helper", "#!/usr/bin/env python3-with-modules"),
        ]:
            with self.subTest(relative=relative):
                self.write(relative, line + "\nimport demo\n", 0o755)
                found = unwrapped_entry_scripts(self.prefix)
                self.assertEqual(len(found), 1, found)
                self.assertTrue(found[0].startswith(relative + ": "), found[0])
                self.assertIn(line, found[0])
                result = self.run_check()
                self.assertEqual(result.returncode, 1, result.stdout)
                self.assertIn(relative, result.stderr)
                (self.prefix / relative).unlink()

    def test_wrapped_entry_scripts_are_accepted(self):
        self.write("bin/ddgr", "#!/bin/sh\nexec python3 -P \"$prefix/libexec/ddgr\" \"$@\"\n", 0o755)
        self.write("libexec/ddgr", "#!/usr/bin/env python3\nimport demo\n", 0o644)
        self.write("bin/tool", "\x7fELF\x02\x01\x01", 0o755)
        self.write("share/demo/demo.py", "#!/usr/bin/env python3\n", 0o755)
        self.assertEqual(unwrapped_entry_scripts(self.prefix), [])
        result = self.run_check()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("no Python entry script runs without the standard launcher", result.stdout)

    def test_a_link_to_an_entry_script_is_one(self):
        self.write("share/demo/demo.py", "#!/usr/bin/env python3\nimport demo\n", 0o755)
        (self.prefix / "bin").mkdir()
        (self.prefix / "bin" / "demo").symlink_to("../share/demo/demo.py")
        found = unwrapped_entry_scripts(self.prefix)
        self.assertEqual(len(found), 1, found)
        self.assertTrue(found[0].startswith("bin/demo: "), found[0])

    def test_missing_prefix_fails(self):
        self.prefix = self.prefix / "absent"
        result = self.run_check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("not a directory", result.stderr)


if __name__ == "__main__":
    unittest.main()
