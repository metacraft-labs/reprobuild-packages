"""Portable regression tests for the catalog's structural checks."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from check_catalog import check_catalog
from module_root_copies import (EXEMPT_COPIES, PLACEHOLDER, check_module_roots,
                                module_root_copy, nim_constants, nim_fragments,
                                nim_strings, recipe_fragments, shell_commands,
                                step_digest)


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
# tree, so `python-foo` and `python-bar` are commands that print a root.
PRINTER = """import repro_project_dsl
import ../python_module_root

package pythonFooSource:
  executable `python-foo`:
    build:
      for command in pythonModuleRootCommands("python-foo"):
        shell command
"""
BAR_PRINTER = PRINTER.replace("Foo", "Bar").replace("foo", "bar")

# A check spelled out by hand, as a recipe might write one: no longer
# accepted, since only pythonModuleRootCopy's own text is.
GUARD = (
    'cmd=$(command -v \\"$dep\\") && real=$(readlink -f -- \\"$cmd\\") && '
    'prefix=${real%/*/*} && [ -n \\"$prefix\\" ] && '
    'root=$(\\"$dep\\") && [ -n \\"$root\\" ] && [ \\"$root\\" != / ] && '
    '[ -d \\"$root\\" ] && '
    'physical=$(CDPATH= cd -P -- \\"$root\\" && pwd -P) && '
    '[ \\"$physical\\" = \\"$prefix/share/python-modules\\" ] || '
    "{ printf '%s\\\\n' \\\"x: $dep printed no module root\\\" >&2; exit 1; }"
)
SOURCE = Path(__file__).resolve().parents[1] / "packages" / "source"


class RecipeCase(unittest.TestCase):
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


class ModuleRootCopyTests(RecipeCase):
    """SEC-755: a copy, link or search path reads only text the step wrote,
    or goes through pythonModuleRootCopy."""

    def copy_findings(self, body, prelude=""):
        return [f for f in self.consumer(body, prelude)
                if f.endswith("(SEC-755)") and "launcher:" not in f]

    def assertCaught(self, body, form=None, prelude=""):
        findings = self.copy_findings(body, prelude)
        self.assertTrue(findings, f"not caught: {body}")
        if form:
            self.assertTrue(any(form in f for f in findings), findings)
        return findings

    def assertPasses(self, body, prelude=""):
        self.assertEqual(self.copy_findings(body, prelude), [])

    # ---- a printed root, in every spelling

    def test_loop_over_dependencies_as_searxng_wrote_it(self):
        findings = self.assertCaught(
            'shell "for dep in python-foo python-bar; do " &\n'
            '  "root=$($dep); cp -a \\"$root\\"/. $out/" & SitePackages & '
            '"/; done"',
            "`cp` from a command's output",
            prelude='const SitePackages = "lib/python3.13/site-packages"\n')
        # Reported on the line of the copy, with what to do instead.
        self.assertTrue(findings[0].startswith("consumer/repro.nim:8:"),
                        findings)
        self.assertIn("pythonModuleRootCopy", findings[0])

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
            "a check spelled out by hand":
                'shell "for dep in python-foo; do ' + GUARD +
                '; cp -a \\"$physical\\"/. \\"$out\\"; done"',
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

    # ---- any source the step did not write

    def test_sources_the_step_did_not_write(self):
        cases = {
            "any command's output":
                ('shell "cp -a \\"$(pwd)/x\\" $out"', "a command's output"),
            "a dirname of $0":
                ('shell "cp -a \\"$(dirname \\"$0\\")/x\\" $out"',
                 "a command's output"),
            "git's output":
                ('shell "r=$(git rev-parse --show-toplevel); '
                 'cp -a \\"$r\\"/. $out"', "a command's output"),
            "a link to command -v, as nss writes it":
                ('shell "ln -sf \\"$(command -v python3)\\" b/python"',
                 "`ln` from a command's output"),
            "a positional parameter":
                ('shell "cp -a \\"$1\\" $out"', "a positional parameter"),
            "all positional parameters":
                ('shell "cp -a \\"$@\\" $out"', "a positional parameter"),
            "a loop over the positional parameters":
                ('shell "for f; do cp -a \\"$f\\" $out; done"',
                 "the positional parameters"),
            "an inherited variable":
                ('shell "cp -a \\"$SRC\\"/. $out"',
                 "$SRC, which this step does not assign"),
            "the home directory":
                ('shell "cp -a ~/x $out"', "the home directory"),
            "a parameter expansion that changes the value":
                ('shell "src=$extracted/a/b; cp -a \\"${src%/*}\\" $out"',
                 "the parameter expansion ${src%/*}"),
            "a default from the environment":
                ('shell "cp -a \\"${SRC:-$extracted}\\" $out"',
                 "the parameter expansion"),
            "a variable set empty":
                ('shell "src=; cp -a \\"$src\\"/. $out"',
                 "$src, which this step sets empty"),
            "a Nim value the check cannot read":
                ('shell "cp -a " & someProc() & " $out"',
                 "a Nim value the check cannot read"),
            "a relative path after cd into an unwritten directory":
                ('shell "cd \\"$SRC\\"; cp -a lib $out"',
                 "relative path after `cd`"),
            "a search path from a command's output":
                ('shell "PYTHONPATH=\\"$(python-foo)\\" python3 setup.py b"',
                 "PYTHONPATH from a command's output"),
            "a search path from an inherited variable":
                ('shell "export PERL5LIB=\\"$SRC/lib\\"; perl Makefile.PL"',
                 "PERL5LIB from $SRC"),
        }
        for label, (body, form) in cases.items():
            with self.subTest(label):
                self.assertCaught(body, form)

    def test_variables_not_set_unconditionally_in_the_step(self):
        cases = {
            "set only on one branch of &&":
                'shell "[ -d x ] && src=$extracted/a; cp -a \\"$src\\" $out"',
            "set only inside if":
                'shell "if [ -d x ]; then src=$extracted/a; fi; '
                'cp -a \\"$src\\" $out"',
            "set only in a loop":
                'shell "for d in a; do src=$extracted/$d; done; '
                'cp -a \\"$src\\" $out"',
            "set only in a subshell":
                'shell "(src=$extracted/a); cp -a \\"$src\\" $out"',
            "set only in a function body":
                'shell "f() { src=$extracted/a; }; cp -a \\"$src\\" $out"',
            "set by read":
                'shell "read -r src < $extracted/list; cp -a \\"$src\\" $out"',
            "set by printf -v":
                'shell "printf -v src %s x; cp -a \\"$src\\" $out"',
            "unset":
                'shell "src=$extracted/a; unset src; cp -a \\"$src\\" $out"',
            "set in another step":
                'shell "src=$extracted/a"\nshell "cp -a \\"$src\\" $out"',
        }
        for label, body in cases.items():
            with self.subTest(label):
                self.assertCaught(body)

    def test_eval_functions_and_sourced_files_dirty_every_variable(self):
        cases = {
            "eval":
                'shell "src=$extracted/a; eval \\"src=x\\"; '
                'cp -a \\"$src\\" $out"',
            "a copy inside eval":
                'shell "eval \\"cp -a $(python-foo) $out\\""',
            "a function call":
                'shell "src=$extracted/a; f() { src=$(python-foo); }; f; '
                'cp -a \\"$src\\" $out"',
            "a copy inside a function":
                'shell "f() { cp -a \\"$1\\" $out; }; f $extracted/a"',
            "a sourced file":
                'shell "src=$extracted/a; . ./env.sh; cp -a \\"$src\\" $out"',
        }
        for label, body in cases.items():
            with self.subTest(label):
                self.assertCaught(body)

    def test_a_function_body_takes_effect_only_when_called(self):
        defined = ('shell "src=$extracted/a; f() { src=$(python-foo); '
                   'cd \\"$SRC\\"; }; ')
        self.assertPasses(defined + 'cp -a \\"$src\\" lib $out"')
        self.assertCaught(defined + 'f; cp -a \\"$src\\" $out"')

    def test_engine_roots_only_where_an_empty_value_stops_the_step(self):
        # The engine leaves DEP_<NAME>_ROOT unset when that tree is missing.
        for body in (
                'shell "cp -a \\"$DEP_PYTHON_JINJA2_ROOT\\"/. $out/m/"',
                'shell "cp -a \\"${DEP_NOT_DECLARED_ROOT}/.\\" $out/m/"',
                'shell "cp -a \\"$OUT_MIRROR\\"/. $out/m/"',
                'shell "cp -a \\"${DEP_X_ROOT:-/}\\"/. $out/m/"',
                'shell "if [ -n x ]; then set -u; fi; '
                'cp -a \\"$DEP_X_ROOT\\"/. $out/m/"',
                'shell "set -u; set +u; cp -a \\"$DEP_X_ROOT\\"/. $out/m/"',
                'shell "(set -u); cp -a \\"$DEP_X_ROOT\\"/. $out/m/"',
                'shell "cp -a \\"${DEP_X_ROOT:?}/a\\" \\"$DEP_X_ROOT/b\\" '
                '$out/m/"'):
            with self.subTest(body):
                self.assertCaught(body, "unset when that tree is missing"
                                  if ":-" not in body else None)
        for body in (
                'shell "cp -a \\"${DEP_X_ROOT:?}\\"/. $out/m/"',
                'shell "cp -a \\"${DEP_X_ROOT:?no tree}/.\\" $out/m/"',
                'shell "set -u; cp -a \\"$DEP_X_ROOT\\"/. $out/m/"',
                'shell "set -o nounset; cp -a \\"$DEP_X_ROOT\\"/. $out/m/"',
                'shell "set -euo pipefail; cp -a \\"$DEP_X_ROOT\\"/. '
                '\\"$OUT_MIRROR\\"/"'):
            with self.subTest(body):
                self.assertPasses(body)

    def test_qt6_quickcontrols2_passes_only_under_set_u(self):
        relative = "qt6-quickcontrols2/repro.nim"
        target = self.root / relative
        target.parent.mkdir(parents=True)
        text = (SOURCE / relative).read_text()
        target.write_text(text)
        self.assertEqual([f for f in check_module_roots(self.root)
                          if f.startswith(relative)], [])
        self.assertEqual(text.count('"set -euo pipefail; "'), 1)
        target.write_text(text.replace('"set -euo pipefail; "',
                                       '"set -eo pipefail; "'))
        findings = [f for f in check_module_roots(self.root)
                    if f.startswith(relative)]
        self.assertTrue(any("DEP_QT6_DECLARATIVE_ROOT" in f
                            for f in findings), findings)

    def test_scripts_the_check_cannot_read(self):
        caught = {
            "a here-document fed to sh":
                'shell "sh <<EOF\\nroot=\\\\$(python-foo); '
                'cp -a \\"\\\\$root\\"/. $out/m/\\nEOF"',
            "printf piped to sh":
                'shell "printf \'%s\\\\n\' \'cp -a /x/. $out/m/\' | sh"',
            "echo piped to bash -s":
                'shell "echo \\"cp -a \\\\\\"\\\\$(python-foo)\\\\\\"/. '
                '$out/m/\\" | bash -s"',
            "a script the step writes, run with sh":
                'shell "printf \'%s\\\\n\' \'cp -a \\"$(python-foo)\\"/. '
                '\\"$1\\"\' > s.sh; sh s.sh $out/m"',
            "a sourced file":
                'shell "printf \'%s\\\\n\' \'cp -a /x/. $out\' > v.sh; '
                '. ./v.sh"',
            "sh -s with a substitution elsewhere":
                'shell "r=$(python-foo); sh -s < script"',
        }
        for label, body in caught.items():
            with self.subTest(label):
                self.assertCaught(body, "a script the check cannot read")
        for body in (
                # Upstream's configure, in a step with no copy command.
                'shell "sh configure --prefix=/usr && make install '
                'DESTDIR=$out"',
                'shell "sh ../../scripts/fix.sh ."',
                # A list of tool names is not a script.
                'discard', ):
            with self.subTest(body):
                self.assertPasses(body, prelude='const Tools = ["sh", '
                                  '"mkdir", "cp"]\n')

    def test_traps_aliases_namerefs_and_ifs(self):
        cases = {
            "a trap that copies":
                ('shell "trap \'cp -a \\"$r\\"/. $out/m/\' EXIT; '
                 'r=$(python-foo)"', "a `trap` body with"),
            "an alias":
                ('shell "alias cp=\\"cp -a $extracted/x\\"; cp $out/m/"',
                 "`alias` in a step"),
            "declare -n":
                ('shell "root=/x; declare -n r=root; r=$(python-foo); '
                 'cp -a \\"$root\\"/. $out/m/"', "a name reference"),
            "local -n":
                ('shell "f() { local -n r=root; }; cp -a /x $out"',
                 "a name reference"),
            "typeset -n":
                ('shell "typeset -n r=root; cp -a /x $out"',
                 "a name reference"),
            "IFS":
                ('shell "root=/x/share/python-modules; IFS=/; '
                 'cp -a $root/. $out/m/"', "a changed IFS"),
        }
        for label, (body, form) in cases.items():
            with self.subTest(label):
                self.assertCaught(body, form)
        self.assertPasses('shell "trap \'rm -f $out/tmp\' EXIT; '
                          'cp -a $extracted/x $out"')

    def test_the_root_directory_is_never_a_source(self):
        for body in (
                'shell "cp -a /. $out/m/"',
                'shell "cp -a / $out/m/"',
                'shell "cp -a /*/. $out/m/"',
                'shell "cp -a //. $out/m/"',
                "shell \"cp -a ''/. $out/m/\"",
                'shell "cp -a " & quoteShell(value) & "/. $out/m/"',
                'shell "ln -s / lnk; cp -aL lnk/. $out/m/"',
                'shell "cd / && cp -a . $out/m/"',
                'shell "tar -C / -cf - . | tar -C $out -xf -"'):
            with self.subTest(body):
                # (After `cd /`, the relative copy is what is reported.)
                self.assertCaught(body, None if body.startswith(
                    'shell "cd /') else "root directory")
        for body in ('shell "cp -a " & quoteShell(value) & "/lib $out/"',
                     'shell "cp -a $extracted/. $out/"',
                     'shell "cd $out && cp -a $extracted/. ."'):
            with self.subTest(body):
                self.assertPasses(body)

    def test_copies_behind_wrapper_commands(self):
        for wrapper in ("command", "exec", "env", "env FOO=1", "nice -n 5",
                        "nohup", "timeout 5", "stdbuf -o0", "busybox",
                        "sudo -u nobody", "setsid", "fakeroot",
                        "command env nice"):
            with self.subTest(wrapper):
                self.assertCaught(
                    'shell "' + wrapper + ' cp -a \\"$(python-foo)\\" $out"',
                    "`cp` from")
        cases = {
            "env -S": 'shell "env -S \'cp -a $(python-foo) $out\'"',
            "a command name held in a variable":
                'shell "c=cp; $c -a \\"$(python-foo)\\" $out"',
            "a command name the check cannot read":
                'shell "\\"$CP\\" -a \\"$(python-foo)\\" $out"',
            "a command name from a command's output":
                'shell "$(which cp) -a \\"$(python-foo)\\" $out"',
        }
        for label, body in cases.items():
            with self.subTest(label):
                self.assertCaught(body)

    def test_text_the_step_wrote_passes(self):
        for body in (
                'shell "cp -a $extracted/src/foo $out/share/python-modules/"',
                'shell "cp -a ${extracted}/src/foo ${out}/x"',
                'shell "cp -a $fetch/x.whl $out/"',
                'shell "cd $out && cp -a $extracted/. ."',
                'shell "tar -C \\"$out\\" -xf x.tar"',
                'shell "src=$extracted/a; cp -a \\"$src\\"/. $out"',
                'shell "src=$extracted/a; dst=\\"$out/lib\\"; '
                'cp -a \\"$src\\" \\"$dst\\""',
                'shell "for d in a b; do cp -a $extracted/$d $out; done"',
                'shell "cp -a \\"${DEP_FOO_ROOT:?}/usr/lib\\" '
                '\\"${OUT_MIRROR:?}/\\""',
                'shell "set -euo pipefail; cp -a \\"$DEP_FOO_ROOT/usr/lib\\" '
                '\\"$OUT_MIRROR/\\""',
                'shell "r=$(python-foo); printf \'%s\\\\n\' \\"$r\\""',
                'shell "PYTHONPATH=$extracted python3 -c \'import shutil\' x"',
                'shell "PYTHONPATH=\\"$out/lib${PYTHONPATH:+:$PYTHONPATH}\\" '
                'python3 x"',
        ):
            with self.subTest(body):
                self.assertPasses(body)

    def test_paths_computed_in_nim_pass(self):
        # A path computed in Nim from literal arguments is a literal at run
        # time, as is any Nim value the step quotes.
        self.assertPasses(
            'shell "cp -a " & lib & "/libx.so $out/lib/"',
            prelude='import ../source_recipe_paths\n'
                    'let lib = sourcePackageInstallPath("libx", "usr", "lib")\n')
        self.assertPasses(
            'shell "cp -a " & quoteShell(value) & " $out/"')
        self.assertPasses(
            'shell "cp -a " & sq(value) & " $out/"',
            prelude="proc sq(v: string): string = \"'\" & "
                    "v.replace(\"'\", \"'\\\\''\") & \"'\"\n")
        # A path proc given a Nim value is not.
        self.assertCaught(
            'shell "cp -a " & lib & "/libx.so $out/lib/"',
            prelude='import ../source_recipe_paths\n'
                    'let lib = sourcePackageInstallPath(name, "usr", "lib")\n')

    # ---- pythonModuleRootCopy

    def test_the_copy_helper_passes(self):
        self.assertPasses(
            'shell pythonModuleRootCopy("python-foo", ".", '
            '"$out/lib/site-packages", "consumer")')
        self.assertPasses(
            'shell "mkdir -p $out; " & pythonModuleRootCopy(Dep, "foo", '
            '"$out", "consumer") & "; touch $out/stamp"',
            prelude='const Dep = "python-foo"\n')

    def test_the_copy_helper_with_arguments_the_check_cannot_read(self):
        self.assertCaught(
            'for dep in Deps:\n'
            '  shell pythonModuleRootCopy(dep, ".", "$out", "consumer")',
            "not string literals or same-file constants",
            prelude='const Deps = ["python-foo"]\n')

    def test_the_copy_helper_with_arguments_it_refuses(self):
        for args in ('"python-foo", "../x", "$out", "consumer"',
                     '"python-foo", ".", "$outdir", "consumer"',
                     '"python-foo", ".", "/tmp", "consumer"',
                     '"$(python-foo)", ".", "$out", "consumer"',
                     '"python-foo", "/abs", "$out", "consumer"'):
            with self.subTest(args):
                self.assertCaught(
                    'shell pythonModuleRootCopy(' + args + ')',
                    "with arguments it refuses")

    def test_only_the_catalog_helper_is_trusted(self):
        call = ('shell pythonModuleRootCopy("python-foo", ".", "$out/m", '
                '"consumer")')
        # A same-file definition shadows the catalog's.
        self.assertCaught(call, "defined outside", prelude=(
            'proc pythonModuleRootCopy(dep, sub, dest, consumer: string): '
            'string =\n  "cp -a /. " & dest\n'))
        # A call through another module.
        self.assertCaught(
            'shell g2.pythonModuleRootCopy("python-foo", ".", "$out/m", '
            '"consumer")', "module qualifier")
        # A definition in a file of the same name elsewhere in the catalog.
        other = self.root / "other"
        other.mkdir()
        (other / "python_module_root_guard.nim").write_text(
            'proc pythonModuleRootCopy*(dep, sub, dest, consumer: string): '
            'string =\n  "cp -a \\"$(" & dep & ")\\"/. " & dest\n')
        findings = [f for f in check_module_roots(self.root)
                    if f.startswith("other/")]
        self.assertTrue(any("defined outside" in f for f in findings),
                        findings)
        # The catalog's own file defines it, and is not read as a recipe.
        (self.root / "python_module_root_guard.nim").write_text(
            (SOURCE / "python_module_root_guard.nim").read_text())
        self.assertEqual([f for f in check_module_roots(self.root)
                          if f.startswith("python_module_root_guard.nim")],
                         [])

    def test_the_helpers_variables_are_not_trusted_after_it(self):
        self.assertCaught(
            'shell pythonModuleRootCopy("python-foo", ".", "$out", '
            '"consumer") & "; cp -a \\"$module_physical\\"/. $out/again"',
            "`cp` from")

    def test_what_may_not_stand_beside_the_copy_helper(self):
        call = 'pythonModuleRootCopy("python-foo", ".", "$out", "consumer")'
        cases = {
            "a function": ('shell "command() { :; }; " & ' + call,
                           "a function defined beside"),
            "PATH": ('shell "PATH=$extracted/bin; " & ' + call,
                     "PATH set beside"),
            "exported PATH": ('shell "export PATH=$extracted/bin; " & ' + call,
                              "PATH set beside"),
            "an alias": ('shell "alias cp=true; " & ' + call,
                         "`alias` in a step"),
        }
        for label, (body, form) in cases.items():
            with self.subTest(label):
                self.assertCaught(body, form)

    def test_the_template_matches_the_nim_helper(self):
        # module_root_copy is the text pythonModuleRootCopy emits: read the
        # helper's own body and compare, with its parameters left open.
        helper = (SOURCE / "python_module_root_guard.nim").read_text()
        constants = nim_constants(
            (SOURCE / "python_module_root.nim").read_text())
        body = helper[helper.index("proc pythonModuleRootCopy*"):]
        body = body[body.index('"{ module_cmd'):
                    body.index("const PythonModuleRootCopyTools")]
        texts = [f.text for f in nim_fragments("discard " + body, constants)
                 if f.text]
        self.assertEqual(texts, [module_root_copy(*[PLACEHOLDER] * 4)])
        self.assertEqual(
            module_root_copy("python-foo", ".", "$out/x", "searxng"),
            '{ module_cmd=$(command -v python-foo) && '
            'module_real=$(readlink -f -- "$module_cmd") && '
            'module_prefix=${module_real%/*/*} && '
            'module_root=$(python-foo) && '
            'case $module_root in /*) ;; *) false ;; esac && '
            'module_physical=$(CDPATH= cd -P -- "$module_root" && pwd -P) && '
            '[ "$module_physical" = "$module_prefix/share/python-modules" ] '
            "|| { printf '%s\\n' \"searxng: python-foo printed no module "
            'root" >&2; exit 1; }; mkdir -p "$out/x" && '
            'cp -a "$module_physical/." "$out/x/" || exit 1; }')

    # ---- steps accepted as they are

    def copy_catalog_file(self, relative):
        target = self.root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        text = (SOURCE / relative).read_text()
        target.write_text(text)
        return target, text

    def test_exempt_steps_pass_only_with_their_exact_text(self):
        for relative, old, new in (
                ("gcc/repro.nim", "ln -sfn $glibc_lib $bootstrap_sysroot/lib;",
                 "ln -sfn $glibc_lib $bootstrap_sysroot/lib ;"),
                ("gcc/repro.nim", "test -e $runtime || continue;",
                 "true;"),
                ("nim-fork/repro.nim",
                 'result.add("cp -a " & q(sourcesDir / NimForkSource.name)',
                 'result.add("cp -a " & q(sourcesDir)'),
                ("nss/repro.nim", 'mkdir -p .repro-build-bin;',
                 'mkdir -p .repro-build-bin ;')):
            with self.subTest(relative=relative, old=old):
                target, text = self.copy_catalog_file(relative)
                findings = [f for f in check_module_roots(self.root)
                            if f.startswith(relative)]
                self.assertEqual(findings, [])
                self.assertEqual(text.count(old), 1)
                target.write_text(text.replace(old, new))
                findings = [f for f in check_module_roots(self.root)
                            if f.startswith(relative)]
                self.assertTrue(findings)
                self.assertTrue(all("(SEC-755)" in f for f in findings))

    def test_every_exemption_names_a_step_of_the_catalog(self):
        present = set()
        for (relative, digest, command), why in EXEMPT_COPIES.items():
            self.assertTrue(why.strip())
            source = (SOURCE / relative).read_text()
            fragments, _ = recipe_fragments(source)
            for fragment in fragments:
                if step_digest(source, fragment) == digest:
                    commands = [" ".join(c.words) for c in
                                shell_commands(fragment.text, markers=True)]
                    if command in commands:
                        present.add((relative, digest, command))
        self.assertEqual(present, set(EXEMPT_COPIES))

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
        self.assertEqual(check_module_roots(SOURCE), [])

    def test_check_catalog_reports_module_root_findings(self):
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


class ComputedRootTests(RecipeCase):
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

    def test_a_step_whose_text_starts_with_a_shebang_is_still_a_step(self):
        findings = [f for f in self.consumer(
            'shell "#!/bin/sh\\n" & "cp -a \\"$(python-foo)\\" $out"\n'
            'shell "cp -a \\"$(python-bar)\\" $out/b"')
            if "(SEC-755)" in f and "launcher:" not in f]
        self.assertEqual(len(findings), 2, findings)

    def test_python_run_through_a_variable(self):
        caught = {
            "a variable assigned python3":
                launcher('PY=python3', 'exec "$PY" -m tool "$@"'),
            "a variable assigned command -v python3":
                launcher('PY=$(command -v python3)', 'exec "$PY" -c "x"'),
            "a variable named for Python":
                launcher('exec "$PYTHON" -m tool "$@"'),
            "braces": launcher('exec "${PYTHON3}" -m tool'),
        }
        for label, body in caught.items():
            with self.subTest(label):
                self.assertTrue(self.python_findings(body), body)
        for body in (launcher('TOOL=sh', 'exec "$TOOL" -c "x"'),
                     launcher('PY=python3', 'exec "$PY" -P -m tool')):
            with self.subTest(body):
                self.assertEqual(self.python_findings(body), [])

    def test_launchers_written_with_echo_or_a_here_document(self):
        caught = {
            "echo > then echo >>":
                'shell "echo \'#!/bin/sh\' > $out/bin/t; '
                'echo \'exec python3 -m t\' >> $out/bin/t"',
            "printf > then echo >>":
                'shell "printf \'#!/bin/sh\\\\n\' > $out/bin/t; '
                'echo \'exec python3 -c x\' >> $out/bin/t"',
            "cat <<EOF":
                'shell "cat > $out/bin/t <<EOF\\n#!/bin/sh\\n'
                'exec python3 -m t \\"\\\\$@\\"\\nEOF\\n"',
            "cat <<\'EOF\'":
                'shell "cat > $out/bin/t <<\'EOF\'\\n#!/bin/sh\\n'
                'python3 -m t\\nEOF"',
        }
        for label, body in caught.items():
            with self.subTest(label):
                self.assertTrue(self.python_findings(body), body)
        self.assertEqual(self.python_findings(
            'shell "cat > $out/bin/t <<EOF\\n#!/bin/sh\\n'
            'exec python3 -P -m t\\nEOF\\n"'), [])

    def test_a_proc_assembled_launcher_line_without_exec(self):
        self.assertTrue(self.python_findings(
            'discard', prelude='const Tool* = @["#!/bin/sh"] & lines() & '
            '@["python3 -m foo \\"$@\\""]\n'))
        self.assertEqual(self.python_findings(
            'discard', prelude='const Tool* = @["#!/bin/sh"] & lines() & '
            '@["python3 -P -m foo \\"$@\\""]\n'), [])
        # A build step that runs Python outside a launcher still passes.
        self.assertEqual(self.python_findings(
            'shell "python3 -m build"'), [])

    def test_other_python_interpreters_in_entry_scripts(self):
        form = "Python entry script"
        for first in ("#!/usr/bin/env python3-with-modules",
                      "#!/opt/bin/python3.13-dbg", "#!/usr/bin/env pythonw"):
            with self.subTest(first):
                self.assertTrue(self.launcher_findings(
                    'shell """printf \'%s\\n\' \'' + first + '\' '
                    '\'import tool\' > $out/bin/tool"""', form))
        self.assertEqual(self.launcher_findings(
            'shell """printf \'%s\\n\' \'#!/usr/bin/env python3-with-modules'
            ' -P\' \'import tool\' > $out/bin/tool"""', form), [])
        # A module-root command named python-<name> is not an interpreter.
        self.assertEqual(self.python_findings(
            launcher('exec python-foo -m x')), [])

    def test_launchers_are_not_build_steps(self):
        # A launcher's lines run after the build: the copy rule leaves them
        # to the launcher and SEC-763 rules.
        findings = self.consumer(
            'discard', prelude='const Tool* = @["#!/bin/sh"] & lines() & '
            '@["exec \\"${REALGCC:-gcc}\\" \\"$@\\""]\n')
        self.assertEqual([f for f in findings if "(SEC-755)" in f and
                          "launcher:" not in f], [])

    def test_python_through_sh_c_and_pypy(self):
        self.assertTrue(self.python_findings(
            launcher('exec sh -c "python3 -m foo"')))
        self.assertTrue(self.python_findings(
            'discard', prelude='const L = ["#!/bin/sh", '
            '"exec sh -c \'python3 -m foo\'"]\n'))
        self.assertTrue(self.python_findings(launcher("exec pypy3 -m foo")))
        self.assertEqual(self.python_findings(
            launcher('exec sh -c "python3 -P -m foo"')), [])
        self.assertTrue(self.launcher_findings(
            'shell "printf \'#!/usr/bin/env pypy3\\\\nimport foo\\\\n\' > '
            '$out/bin/c"', "Python entry script"))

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


if __name__ == "__main__":
    unittest.main()
