"""Portable regression tests for the catalog's structural checks."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from check_catalog import check_catalog
from module_root_copies import check_module_roots, nim_strings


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


# A module-root recipe, as the catalog writes them: its command prints the
# tree, so `python-foo` and `python-bar` are dependency root printers.
PRINTER = """import repro_project_dsl
import ../python_module_root

package pythonFooSource:
  executable `python-foo`:
    build:
      for command in pythonModuleRootCommands("python-foo"):
        shell command
"""
BAR_PRINTER = PRINTER.replace("Foo", "Bar").replace("foo", "bar")

# The check the guard helper emits, spelled out in a recipe (as an
# unshared recipe may write it), for the loop variable `dep`.
GUARD = (
    'cmd=$(command -v \\"$dep\\") && real=$(readlink -f -- \\"$cmd\\") && '
    'prefix=${real%/*/*} && [ -n \\"$prefix\\" ] && '
    'root=$(\\"$dep\\") && [ -n \\"$root\\" ] && [ \\"$root\\" != / ] && '
    '[ -d \\"$root\\" ] && '
    'physical=$(CDPATH= cd -P -- \\"$root\\" && pwd -P) && '
    '[ \\"$physical\\" = \\"$prefix/share/python-modules\\" ] || '
    "{ printf '%s\\\\n' \\\"x: $dep printed no module root\\\" >&2; exit 1; }"
)


class ModuleRootCopyTests(unittest.TestCase):
    """The lint finds a copy from a printed module root in every spelling,
    and passes it only behind the complete guard."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="module roots ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        for name, source in (("python-foo", PRINTER),
                             ("python-bar", BAR_PRINTER)):
            (self.root / name).mkdir()
            (self.root / name / "repro.nim").write_text(source)

    def consumer(self, body, prelude=""):
        """Findings for a recipe whose build runs `body` (Nim lines)."""
        directory = self.root / "consumer"
        directory.mkdir(exist_ok=True)
        lines = "\n".join("      " + line for line in body.splitlines())
        (directory / "repro.nim").write_text(
            "import repro_project_dsl\n" + prelude +
            "\npackage consumerSource:\n  executable consumer:\n"
            "    build:\n" + lines + "\n")
        return [f for f in check_module_roots(self.root)
                if f.startswith("consumer/")]

    def assertCaught(self, body, form=None, prelude=""):
        findings = self.consumer(body, prelude)
        self.assertTrue(findings, f"not caught: {body}")
        for finding in findings:
            self.assertIn("(SEC-755)", finding)
        if form:
            self.assertTrue(any(form in f for f in findings), findings)
        return findings

    def assertPasses(self, body, prelude=""):
        self.assertEqual(self.consumer(body, prelude), [])

    # ---- every spelling of the copy is caught

    def test_loop_over_dependencies_as_searxng_wrote_it(self):
        findings = self.assertCaught(
            'shell "for dep in python-foo python-bar; do " &\n'
            '  "root=$($dep); cp -a \\"$root\\"/. $out/" & SitePackages & '
            '"/; done"',
            "`cp` from a module root held in a variable",
            prelude='const SitePackages = "lib/python3.13/site-packages"\n')
        # Reported on the line of the copy.
        self.assertTrue(findings[0].startswith("consumer/repro.nim:8:"),
                        findings)

    def test_variants(self):
        variants = {
            "inline substitution in cp":
                'shell "cp -a \\"$(python-foo)\\"/. $out/lib/"',
            "another variable name, cp -R of a subdirectory":
                'shell "MOD=$(python-foo); cp -R \\"$MOD/foo\\" \\"$out/\\""',
            "cp -r":
                'shell "src=$(python-foo)\\ncp -r $src/. $out"',
            "cp -t target first":
                'shell "cp -t \\"$out\\" -a \\"$(python-foo)/pkg\\""',
            "rsync":
                'shell "src=$(python-foo); rsync -a \\"$src\\"/ \\"$out/\\""',
            "tar pipe from a subshell cd":
                'shell "(cd \\"$(python-foo)\\" && tar cf - .) | '
                '(cd \\"$out\\" && tar xf -)"',
            "tar -C":
                'shell "tar -C \\"$(python-foo)\\" -cf - . | '
                'tar -xf - -C \\"$out\\""',
            "tar --directory= from a variable":
                'shell "r=$(python-foo); tar --directory=\\"$r\\" -c . | '
                'tar -x -C $out"',
            "cd then cp of .":
                'shell "cd \\"$(python-foo)\\" && cp -a . \\"$out/\\""',
            "cd into a variable, then cp of a relative path":
                'shell "r=$(python-foo); cd \\"$r\\"; cp -a foo \\"$out/\\""',
            "loop with backquotes":
                'shell "for d in python-foo python-bar; do r=`$d`; '
                'cp -a \\"$r/.\\" \\"$out\\"; done"',
            "loop with a quoted command word":
                'shell "for dep in python-foo; do root=$(\\"$dep\\"); '
                'cp -a \\"$root\\"/. \\"$out\\"; done"',
            "for over substitutions":
                'shell "for r in $(python-foo) $(python-bar); do '
                'cp -a \\"$r\\"/. \\"$out\\"; done"',
            "read from a pipe":
                'shell "python-foo | read -r root; cp -a \\"$root\\"/. $out"',
            "read from a here-string":
                'shell "read -r root <<< \\"$(python-foo)\\"; '
                'cp -a \\"$root\\"/. $out"',
            "find piped to cpio":
                'shell "cd \\"$(python-foo)\\" && find . | cpio -pdm \\"$out\\""',
            "find -exec cp":
                'shell "find \\"$(python-foo)\\" -name \'*.py\' '
                '-exec cp {} \\"$out\\" \\\\;"',
            "xargs cp":
                'shell "python-foo | xargs -I{} cp -a {}/. \\"$out\\""',
            "python shutil":
                'shell "python3 -c \'import shutil, sys; '
                'shutil.copytree(sys.argv[1], sys.argv[2])\' '
                '\\"$(python-foo)\\" \\"$out/x\\""',
            "nested sh -c":
                'shell "sh -c \'cp -a \\"$(python-foo)\\"/. \\"$out\\"\'"',
            "derived variable":
                'shell "root=$(python-foo); src=\\"$root/pkg\\"; '
                'cp -a \\"$src\\" \\"$out/\\""',
            "export and install":
                'shell "export ROOT=$(python-foo); '
                'install -m 644 \\"$ROOT/x.py\\" \\"$out/\\""',
            "ln -s":
                'shell "ln -s \\"$(python-foo)\\" \\"$out/foo\\""',
            "mv":
                'shell "r=$(python-foo); mv \\"$r\\"/* \\"$out/\\""',
            "ditto":
                'shell "ditto \\"$(python-foo)\\" \\"$out\\""',
            "command prefix":
                'shell "r=$(command python-foo); cp -a \\"$r\\"/. $out"',
            "triple-quoted string":
                'shell """r=$(python-foo); cp -a "$r"/. $out"""',
            "raw string":
                'shell r"r=$(python-foo); cp -a ""$r""/. $out"',
            "assignment split from the copy across lines":
                'shell "root=$(python-foo); " &\n'
                '  "mkdir -p $out; " &\n'
                '  "cp -a \\"$root\\"/. $out"',
        }
        for label, body in variants.items():
            with self.subTest(label):
                self.assertCaught(body)

    def test_a_root_held_in_a_nim_constant(self):
        self.assertCaught(
            'shell Fetch & "cp -a \\"$root\\"/. $out/"',
            prelude='const Fetch = "root=$(python-foo); "\n')

    def test_a_copy_in_a_helper_proc(self):
        self.assertCaught(
            'discard',
            prelude='proc copyRoots(): string =\n'
                    '  "for dep in " & Deps & "; do root=$($dep); '
                    'cp -a \\"$root\\"/. \\"$out\\"; done"\n')

    # ---- the guard

    def test_the_complete_guard_passes(self):
        self.assertPasses(
            'shell "for dep in " & Deps.join(" ") & "; do " &\n'
            '  "' + GUARD + '; " &\n'
            '  "cp -a \\"$root\\"/. \\"$out/tree/\\" || exit 1; done"')
        # The physical path may be the one copied from.
        self.assertPasses(
            'shell "for dep in a; do ' + GUARD +
            '; cp -a \\"$physical\\"/. \\"$out\\"; done"')
        # A literal command name works as well as a loop variable.
        self.assertPasses(
            'shell "' + GUARD.replace('\\"$dep\\"', "python-foo")
            .replace("$dep", "python-foo") +
            '; cp -a \\"$root/foo\\" \\"$out/\\""')

    def test_the_guard_helper_passes(self):
        self.assertPasses(
            'shell "for dep in a b; do " &\n'
            '  pythonModuleRootGuard("\\"$dep\\"", "root", "x") & "; " &\n'
            '  "cp -a \\"$root\\"/. \\"$out/\\"; done"')

    def test_incomplete_guards_are_caught(self):
        def copy(guard):
            return ('shell "for dep in a; do ' + guard +
                    '; cp -a \\"$root\\"/. \\"$out\\"; done"')
        controls = {
            "no check against /":
                GUARD.replace('[ \\"$root\\" != / ] && ', ""),
            "no check for an empty root":
                GUARD.replace('[ -n \\"$root\\" ] && ', ""),
            "no check against the command's own prefix":
                GUARD.replace(
                    '[ \\"$physical\\" = \\"$prefix/share/python-modules\\" ]',
                    '[ -d \\"$physical\\" ]'),
            "compared with another directory of the prefix":
                GUARD.replace("share/python-modules", "share"),
            "the prefix of another command":
                GUARD.replace('command -v \\"$dep\\"', "command -v python-bar"),
            "not physical":
                GUARD.replace("cd -P", "cd").replace("pwd -P", "pwd"),
            "a failed check does not stop the step":
                GUARD.replace("exit 1", "true"),
            "the checks are not one and-list":
                GUARD.replace("&& [ -n \\\"$root\\\" ]", "; [ -n \\\"$root\\\" ]"),
        }
        for label, guard in controls.items():
            with self.subTest(label):
                self.assertNotEqual(guard, GUARD)
                self.assertCaught(copy(guard))

    def test_a_root_reassigned_after_the_guard_is_caught(self):
        self.assertCaught(
            'shell "for dep in a; do ' + GUARD +
            '; root=$(python-foo); cp -a \\"$root\\"/. \\"$out\\"; done"')

    def test_another_unguarded_root_is_caught(self):
        self.assertCaught(
            'shell "for dep in a; do ' + GUARD +
            '; other=$(python-bar); cp -a \\"$other\\"/. \\"$out\\"; done"')

    # ---- copies that do not come from a printed root pass

    def test_unrelated_copies_pass(self):
        for body in (
                'shell "cp -a $extracted/src/foo $out/share/python-modules/"',
                'shell "cp -a \\"$(pwd)/x\\" $out"',
                'shell "cd $out && cp -a $extracted/. ."',
                'shell "tar -C \\"$out\\" -xf x.tar"',
                'shell "cp -a \\"$(dirname \\"$0\\")/x\\" $out"',
                'shell "r=$(git rev-parse --show-toplevel); cp -a \\"$r\\"/. $out"',
                'shell "r=$(python-foo); printf \'%s\\\\n\' \\"$r\\""',
                'shell "PYTHONPATH=$extracted python3 -c \'import shutil\' x"',
        ):
            with self.subTest(body):
                self.assertPasses(body)

    # ---- module-root commands

    def test_a_hand_written_module_root_command_is_caught(self):
        findings = self.consumer(
            'shell "printf \'#!/bin/sh\\\\nMODULE_ROOT=$(CDPATH= cd -- '
            '\\"$(dirname -- \\"$0\\")/../share/python-modules\\" && pwd)'
            '\\\\necho \\"$MODULE_ROOT\\"\\\\n\' > $out/bin/python-baz"')
        # The hand-written command is reported, and so is its unchecked
        # use of the directory it computes from `$0`.
        self.assertEqual(len(findings), 2, findings)
        self.assertIn("module-root command `python-baz` written by hand",
                      findings[1])
        self.assertIn("uses a root computed from $0", findings[0])

    def test_the_shared_module_root_command_passes(self):
        self.assertEqual(check_module_roots(self.root), [])

    def test_the_catalog_passes(self):
        catalog = Path(__file__).resolve().parents[1] / "packages" / "source"
        self.assertEqual(check_module_roots(catalog), [])

    def test_check_catalog_reports_module_root_findings(self):
        (self.root / "python-foo" / "repro.nim").write_text(
            PRINTER.replace("package", "package").replace(
                "pythonFooSource", "pythonFooSource"))
        self.consumer('shell "cp -a \\"$(python-foo)\\"/. $out"')
        count, failures = check_catalog(self.root)
        self.assertEqual(count, 3)
        self.assertTrue(any("consumer/repro.nim" in f for f in failures))

    def test_nim_strings_join_concatenations(self):
        fragments = nim_strings(
            'const A = "x"\nlet b = "p" & A & "q" &\n  "r" & foo(1) & "s"\n')
        texts = [f.text for f in fragments]
        self.assertIn("pxqr\x00s", texts)


def launcher(*lines):
    """Nim for a step that writes a launcher with `printf`."""
    return ('shell """mkdir -p $out/bin; printf \'#!/bin/sh\\n' +
            "\\n".join(lines) + '\\n\' > $out/bin/tool; '
            'chmod +x $out/bin/tool"""')


# The checked form launcher_root.nim emits.
CHECKED = (
    'launcher_self=$(readlink -f -- "$0") && [ -n "$launcher_self" ] && '
    'ROOT=$(CDPATH= cd -P -- "${launcher_self%/*}/.." 2>/dev/null && '
    'pwd -P) && [ -n "$ROOT" ] && [ "$ROOT" != / ] && '
    '[ -e "$ROOT/share/tool" ] || { printf "%s\\n" '
    '"tool: no installed tree beside $0" >&2; exit 127; }')


class ComputedRootTests(ModuleRootCopyTests):
    """SEC-763: roots computed from `$0`, and search paths that can get an
    empty element."""

    def assertCaught763(self, body, form=None):
        findings = [f for f in self.consumer(body) if "(SEC-763)" in f]
        self.assertTrue(findings, f"not caught: {body}")
        if form:
            self.assertTrue(any(form in f for f in findings), findings)

    def assertPasses763(self, body):
        self.assertEqual(
            [f for f in self.consumer(body) if "(SEC-763)" in f], [])

    def test_launcher_variants(self):
        variants = {
            "bin dir from ${0%/*}, root appended to PYTHONPATH": launcher(
                'BIN=${0%%/*}',
                '[ "$BIN" = "$0" ] && BIN=.',
                'ROOT=$(CDPATH= cd -- "$BIN/../share/tool" && pwd)',
                'PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}" '
                'exec python3 -m tool "$@"'),
            "prefix from dirname, as a PYTHONPATH directory": launcher(
                'PREFIX=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)',
                'PYTHONPATH="$PREFIX/lib/site-packages" exec python3 -m x'),
            "ROOT:X": launcher(
                'ROOT=$(cd "$(dirname "$0")/../share" && pwd)',
                'PYTHONPATH="$ROOT:$HOME/x" exec python3 -m x'),
            "exported library paths, then exec of the root": launcher(
                'prefix=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)',
                'export PERL5LIB="$prefix/lib/perl5${PERL5LIB:+:$PERL5LIB}"',
                'exec "$prefix/bin/perl.real" "$@"'),
            "a wrapper naming a sysroot": launcher(
                'self_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)',
                'sysroot=$(CDPATH= cd -- "$self_dir/../.." && pwd)',
                'exec gcc --sysroot="$sysroot" "$@"'),
            "printing the computed directory": launcher(
                'echo "$(CDPATH= cd -- "$(dirname -- "$0")/../include" '
                '&& pwd)"'),
            "readlink -f of $0 without a check": launcher(
                'self=$(readlink -f "$0")',
                'root=${self%%/*}/..',
                'exec "$root/bin/tool.real" "$@"'),
            "NODE_PATH": launcher(
                'R=$(cd "${0%%/*}/.." && pwd)',
                'NODE_PATH="$R/lib/node_modules" exec node "$R/lib/x.js"'),
            "a check that does not stop": launcher(
                'ROOT=$(cd "$(dirname "$0")/.." && pwd)',
                '[ -n "$ROOT" ] || echo warning >&2',
                'PYTHONPATH="$ROOT/lib" exec python3 -m x'),
            "a check of another variable": launcher(
                'ROOT=$(cd "$(dirname "$0")/.." && pwd)',
                '[ -n "$OTHER" ] || exit 127',
                'PYTHONPATH="$ROOT/lib" exec python3 -m x'),
        }
        for label, body in variants.items():
            with self.subTest(label):
                self.assertCaught763(body)

    def test_search_paths_with_an_empty_element(self):
        variants = {
            "a bare inherited PYTHONPATH":
                ('shell "PYTHONPATH=\\"$out/lib:$PYTHONPATH\\" python3 x"',
                 "bare $PYTHONPATH"),
            "commands' output":
                ('shell "PYTHONPATH=\\"$(python-foo):$(python-bar)\\" '
                 'python3 setup.py build"', "command's output"),
            "a leading colon":
                ('shell "export PYTHONPATH=\\":$out/lib\\""', "empty element"),
            "a doubled colon":
                ('shell "LD_LIBRARY_PATH=\\"$out/lib::/usr/lib\\" x"',
                 "empty element"),
            "a trailing colon":
                ('shell "PERL5LIB=\\"$out/lib:\\" perl x"', "empty element"),
        }
        for label, (body, form) in variants.items():
            with self.subTest(label):
                self.assertCaught763(body, form)

    def test_checked_forms_pass(self):
        passing = {
            "the launcher_root.nim form": launcher(
                CHECKED.replace("%", "%%"),
                'PYTHONPATH="$ROOT/share/tool${PYTHONPATH:+:$PYTHONPATH}" '
                'exec python3 -m tool "$@"'),
            "set -e": launcher(
                'set -eu',
                'ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)',
                'PYTHONPATH="$ROOT/lib" exec python3 -m x'),
            "|| exit on the computation": launcher(
                'ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 127',
                'exec "$ROOT/bin/x.real"'),
            "a non-empty check that exits": launcher(
                'ROOT=$(cd "$(dirname "$0")/.." && pwd)',
                '[ -n "$ROOT" ] || exit 127',
                'export LD_LIBRARY_PATH="$ROOT/lib${LD_LIBRARY_PATH:+:'
                '$LD_LIBRARY_PATH}"',
                'exec "$ROOT/bin/x.real"'),
            "a search path cleared":
                'shell "LD_LIBRARY_PATH=; export LD_LIBRARY_PATH; make"',
            "a search path of literal parts and an alternative":
                'shell "PYTHONPATH=\\"$out/lib${PYTHONPATH:+:$PYTHONPATH}\\" '
                'python3 x"',
        }
        for label, body in passing.items():
            with self.subTest(label):
                self.assertPasses763(body)

    def lines_recipe(self, *lines):
        """A recipe that writes `bin/tool` from a const array of lines."""
        nim = ", ".join('"' + l.replace("\\", "\\\\").replace('"', '\\"') + '"'
                        for l in lines)
        return self.consumer(
            'shell "printf \'%s\\\\n\' " & ToolLines.mapIt("\'" & it & "\'")'
            '.join(" ") & " > \\"$out/bin/tool\\""',
            prelude="import std/[sequtils, strutils]\n"
                    "const ToolLines = [" + nim + "]\n")

    def test_a_launcher_split_across_array_elements(self):
        # The root is computed on one element and used on another.
        findings = [f for f in self.lines_recipe(
            "#!/bin/sh",
            'ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)',
            'export PYTHONPATH="$ROOT/lib"',
            'exec python3 -m tool "$@"') if "(SEC-763)" in f]
        self.assertTrue(findings)
        self.assertTrue(all(f.startswith("consumer/repro.nim:3:")
                            for f in findings), findings)
        findings = [f for f in self.lines_recipe(
            "#!/bin/sh",
            'BIN=${0%/*}',
            'ROOT=$(cd "$BIN/../share/tool" && pwd)',
            'PYTHONPATH="$ROOT${PYTHONPATH:+:$PYTHONPATH}" exec python3 -m t')
            if "(SEC-763)" in f]
        self.assertTrue(findings)

    def test_a_checked_launcher_split_across_array_elements_passes(self):
        self.assertEqual([f for f in self.lines_recipe(
            "#!/bin/sh",
            'SELF=$(readlink -f -- "$0") || exit 127',
            'ROOT=$(CDPATH= cd -P -- "${SELF%/*}/.." && pwd -P) || exit 127',
            '[ -d "$ROOT/lib/tool" ] || exit 127',
            'PYTHONPATH="$ROOT/lib${PYTHONPATH:+:$PYTHONPATH}" '
            'exec python3 -P -m tool "$@"') if "(SEC-763)" in f], [])

    def python_findings(self, body, prelude=""):
        return [f for f in self.consumer(body, prelude)
                if "run without -P or -I" in f]

    def test_launchers_running_python_without_p(self):
        caught = {
            "python3 -c, as gyp's launcher was written":
                'shell "mkdir -p $out/bin $out/share/gyp; printf \'#!/bin/sh'
                '\\\\nprefix=$(CDPATH= cd -- \\"$(dirname -- \\"$0\\")/..\\" '
                '&& pwd)\\\\nPYTHONPATH=\\"$prefix/share/gyp\\" exec python3 -c '
                '\\"import gyp; gyp.script_main()\\" \\"$@\\"\\\\n\' > '
                '$out/bin/gyp; chmod +x $out/bin/gyp"',
            "-m": launcher('exec python3 -m tool "$@"'),
            "an absolute interpreter": launcher(
                'exec /usr/bin/python3 -m searx.webapp "$@"'),
            "a versioned interpreter": launcher('exec python3.13 -c "x"'),
            "a script path": launcher('exec python3 "$ROOT/lib/tool.py"'),
            "other flags only": launcher('exec python3 -B -s -c "x"'),
            "not exec'd": launcher('python3 -c "x"', 'exit $?'),
            "a launcher line on its own":
                'shell "printf \'%s\\\\n\' \'#!/bin/sh\' " & Lines & '
                '" > $out/bin/t"\n'
                'discard @["exec python3 -c \'import t; t.main()\' \\"$@\\""]',
        }
        for label, body in caught.items():
            with self.subTest(label):
                self.assertTrue(self.python_findings(body), body)

    def test_launchers_running_python_with_p_or_i_pass(self):
        for flags in ("-P", "-I", "-IP", "-BP", "-I -S -B", "-P -B"):
            with self.subTest(flags):
                self.assertEqual(self.python_findings(
                    launcher(f'exec python3 {flags} -c "import t"')), [])
        # As the catalog's launchers are written now.
        self.assertEqual(self.python_findings(
            'discard @["PYTHONPATH=\\"$GYP_ROOT/share/gyp\\" exec python3 -P '
            '-c \'import gyp; gyp.script_main()\' \\"$@\\""]'), [])

    def test_build_steps_running_python_pass(self):
        # A build step runs in the source tree on purpose.
        for body in ('shell "python3 setup.py build_ext --inplace"',
                     'shell "python3 -m zipfile -e $extracted/w $out/x"',
                     'shell "cd src && python3 -c \'import x\'"'):
            with self.subTest(body):
                self.assertEqual(self.python_findings(body), [])

    def launcher_findings(self, body, form, prelude=""):
        return [f for f in self.consumer(body, prelude)
                if "launcher:" in f and form in f]

    def test_python_entry_scripts(self):
        form = "Python entry script"
        for first in ("#!/usr/bin/env python3", "#!/usr/bin/python3",
                      "#! /usr/bin/env python3.12", "#!/usr/bin/env -S python3 -B"):
            with self.subTest(first):
                self.assertTrue(self.launcher_findings(
                    'shell """printf \'%s\\n\' \'' + first + '\' '
                    '\'import tool; tool.main()\' > $out/bin/tool"""', form))
        self.assertTrue(self.launcher_findings(
            'discard', form, prelude='const Tool = ["#!/usr/bin/env python3", '
            '"import tool", "tool.main()"]\n'))
        for first in ("#!/usr/bin/env -S python3 -P", "#!/usr/bin/python3 -I",
                      "#!/bin/sh"):
            with self.subTest(first):
                self.assertEqual(self.launcher_findings(
                    'shell """printf \'%s\\n\' \'' + first + '\' '
                    '\'import tool\' > $out/bin/tool"""', form), [])

    def test_a_shipped_python_script_installed_as_a_command(self):
        form = "installs a Python script"
        for body in ('shell "install -m 755 tools/routel.py $out/sbin/routel"',
                     'shell "cp $extracted/bin/tool.py \\"$out/bin/\\""',
                     'shell "ln -s ../share/t/t.py $out/libexec/t"'):
            with self.subTest(body):
                self.assertTrue(self.launcher_findings(body, form))
        for body in ('shell "cp tools/x.py $out/share/x/"',
                     'shell "install -m 755 tool $out/bin/tool"'):
            with self.subTest(body):
                self.assertEqual(self.launcher_findings(body, form), [])

    def test_a_launcher_passing_the_callers_search_path_on(self):
        form = "with its empty entries"
        for line in ('PYTHONPATH="$R/lib${PYTHONPATH:+:$PYTHONPATH}" exec '
                     'python3 -P -m t',
                     'export LD_LIBRARY_PATH="$R/lib:$LD_LIBRARY_PATH"',
                     'export PERL5LIB="$R/lib${PERL5LIB:+:$PERL5LIB}"'):
            with self.subTest(line):
                self.assertTrue(self.launcher_findings(
                    launcher('R=$(cd "$(dirname "$0")/.." && pwd) || exit 127',
                             line), form))
        # The caller's non-empty entries only, as launcher_root.nim's
        # searchPathLines writes it.
        self.assertEqual(self.launcher_findings(launcher(
            'R=$(cd "$(dirname "$0")/.." && pwd) || exit 127',
            'CALLER_PERL5LIB=$(IFS=:; set -f; for e in ${PERL5LIB-}; '
            'do [ -z "$e" ] || printf ":%s" "$e"; done)',
            'export PERL5LIB="$R/lib$CALLER_PERL5LIB"'), form), [])

    def test_a_shared_launcher_helper_is_read_too(self):
        # A launcher assembled in a helper module beside the recipes, as
        # packages/source/module_root_launcher.nim does, is read like a
        # recipe: its literal lines are checked.
        (self.root / "launcher_helper.nim").write_text(
            'proc lines*(): seq[string] =\n'
            '  @["#!/bin/sh", "exec python3 -c \'import t; t.main()\'"]\n')
        findings = [f for f in check_module_roots(self.root)
                    if f.startswith("launcher_helper.nim:")]
        self.assertTrue(any("without -P or -I" in f for f in findings),
                        findings)

    # The SEC-755 cases are inherited; run them once, in the parent class.
    test_variants = test_loop_over_dependencies_as_searxng_wrote_it = None
    test_a_root_held_in_a_nim_constant = test_a_copy_in_a_helper_proc = None
    test_the_complete_guard_passes = test_the_guard_helper_passes = None
    test_incomplete_guards_are_caught = None
    test_a_root_reassigned_after_the_guard_is_caught = None
    test_another_unguarded_root_is_caught = test_unrelated_copies_pass = None
    test_a_hand_written_module_root_command_is_caught = None
    test_the_shared_module_root_command_passes = test_the_catalog_passes = None
    test_check_catalog_reports_module_root_findings = None
    test_nim_strings_join_concatenations = None


if __name__ == "__main__":
    unittest.main()
