"""Load Moo, Path::Tiny and Template with the catalog's perl from a composed /usr.

Run the source recipes first (`repro build packages/source/perl-moo`,
`.../perl-path-tiny` and `.../perl-template-toolkit`, with the catalog's
`perl` first on PATH). This control composes one `/usr` tree from the
installs of the catalog's `perl`, its `libxcrypt` and the seven module
recipes, the way a system image lays them out, and bind-mounts it over `/usr`
in a private mount namespace, so neither the host's perl nor its modules are
reachable. `/usr/bin/sh` and `/usr/bin/dirname`, which the perl wrapper runs,
are linked in from outside `/usr`, as are the test's own interpreter and
`mount`.

It passes only if, inside that namespace:

* `/usr/bin/perl` reports version 5.40.0 (the catalog's, not a host perl);
* `perl -MMoo -MPath::Tiny -MTemplate -e1` succeeds with `PERL5LIB` naming
  the composed module directory, and every module it loads comes from the
  composed `/usr`;
* a Moo class with a role and an `around` modifier (so Role::Tiny and
  Class::Method::Modifiers load), a Path::Tiny round trip and a Template
  expansion work, and no step reports a missing command;
* without `PERL5LIB` the same `perl -MMoo -e1` fails (no ambient copy).

Needs root (or user namespaces) for `unshare -m`. Prints the receipt's path.
"""

import hashlib
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

MODULES = [
    "perl-class-method-modifiers", "perl-role-tiny", "perl-sub-quote",
    "perl-moo", "perl-path-tiny", "perl-appconfig", "perl-template-toolkit",
]
PROGRAM = r"""
package Bumps; use Moo::Role; requires 'bump';
package Counter; use Moo; has count => (is => 'rw', default => 0);
sub bump { my $s = shift; $s->count($s->count + 1); $s }
around bump => sub { my ($orig, $s) = @_; $s->$orig->$orig };
with 'Bumps';
package main;
use Path::Tiny; use Template;
my $c = Counter->new->bump;
die "Moo\n" unless $c->count == 2 && $c->does('Bumps');
my $dir = Path::Tiny->tempdir;
$dir->child('in.tt')->spew_utf8('[% game %] has [% n %] cards');
my $out = '';
Template->new(INCLUDE_PATH => "$dir", STRICT => 1)
  ->process('in.tt', {game => 'Freecell', n => 52}, \$out) or die Template->error;
die "Template: $out\n" unless $out eq 'Freecell has 52 cards';
$dir->child('out.txt')->spew_utf8($out);
die "Path::Tiny\n" unless $dir->child('out.txt')->slurp_utf8 eq $out;
print "perl $^V\n";
print "INC $_\n" for sort values %INC;
print "ok\n";
"""


def digest(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


def install_root(source_root, name):
    root = source_root / name / ".repro/output/install"
    usr = root / "usr"
    return usr if usr.is_dir() else root


def merge(src, dst):
    for item in src.rglob("*"):
        target = dst / item.relative_to(src)
        if item.is_dir() and not item.is_symlink():
            target.mkdir(parents=True, exist_ok=True)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            if target.exists() or target.is_symlink():
                target.unlink()
            if item.is_symlink():
                target.symlink_to(os.readlink(item))
            else:
                shutil.copy2(item, target)


def stage_two(composed, logs):
    """Runs inside the private mount namespace."""
    subprocess.run(["mount", "--bind", str(composed), "/usr"], check=True)
    env = {"PATH": "/usr/bin", "HOME": str(logs), "LC_ALL": "C"}
    results = {}

    def run(name, argv, extra=None):
        proc = subprocess.run(argv, env=dict(env, **(extra or {})),
                              capture_output=True, text=True)
        results[name] = {"argv": argv, "exit": proc.returncode,
                         "stdout": proc.stdout, "stderr": proc.stderr}
        return proc

    lib = {"PERL5LIB": "/usr/lib/perl5"}
    run("version", ["/usr/bin/perl", "-e", "print $^V"])
    run("load", ["/usr/bin/perl", "-MMoo", "-MPath::Tiny", "-MTemplate",
                 "-e1"], lib)
    run("exercise", ["/usr/bin/perl", "-e", PROGRAM], lib)
    run("no-perl5lib", ["/usr/bin/perl", "-MMoo", "-e1"])
    (logs / "namespace-results.json").write_text(json.dumps(results, indent=2))


def main():
    if len(sys.argv) == 4 and sys.argv[1] == "--stage-two":
        stage_two(pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]))
        return 0
    here = pathlib.Path(__file__).resolve().parent
    source_root = here.parent.parent
    repo = source_root.parent.parent
    perl = install_root(source_root, "perl")
    assert (perl / "bin/perl.real").is_file(), "build packages/source/perl first"
    logs = repo / "build" / "test-logs"
    logs.mkdir(parents=True, exist_ok=True)
    work = pathlib.Path(tempfile.mkdtemp(prefix="composed-perl-", dir=logs))
    composed = work / "usr"
    composed.mkdir()
    sources = {}
    for name in ["perl", "libxcrypt", *MODULES]:
        tree = install_root(source_root, name)
        assert tree.is_dir(), f"build packages/source/{name} first ({tree})"
        merge(tree, composed)
        sources[name] = str(tree)
    # The module recipes' `bin/perl-*` commands and wrapped scripts print
    # build-tree paths; the composed image is addressed through /usr only.
    # The perl wrapper also runs `dirname`; a ReproOS /usr has coreutils.
    (composed / "bin").mkdir(exist_ok=True)
    for tool in ["sh", "dirname"]:
        found = shutil.which(tool)
        assert found and not found.startswith("/usr/"), f"need a {tool} outside /usr"
        if (composed / "bin" / tool).exists():
            (composed / "bin" / tool).unlink()
        (composed / "bin" / tool).symlink_to(os.path.realpath(found))
    python = os.path.realpath(sys.executable)
    assert not python.startswith("/usr/"), "run this with a python outside /usr"
    proc = subprocess.run(
        ["unshare", "-m", "--propagation", "private", python, "-I",
         str(pathlib.Path(__file__).resolve()), "--stage-two", str(composed),
         str(work)], capture_output=True, text=True)
    assert proc.returncode == 0, f"namespace setup failed:\n{proc.stderr}"
    results = json.loads((work / "namespace-results.json").read_text())

    assert results["version"]["exit"] == 0, results["version"]
    assert results["version"]["stdout"] == "v5.40.0", results["version"]
    assert results["load"]["exit"] == 0, results["load"]["stderr"]
    exercise = results["exercise"]
    assert exercise["exit"] == 0, exercise["stderr"]
    assert exercise["stdout"].splitlines()[-1] == "ok"
    for name, result in results.items():
        assert "command not found" not in result["stderr"], (name, result["stderr"])
    for line in exercise["stdout"].splitlines():
        # Moo records the program's own Counter class as loaded from "-e".
        if line.startswith("INC ") and line != "INC -e":
            assert line[4:].startswith("/usr/lib/perl5/"), line
    for module in ["Moo.pm", "Path/Tiny.pm", "Template.pm", "AppConfig.pm",
                   "Role/Tiny.pm", "Sub/Quote.pm", "Class/Method/Modifiers.pm"]:
        if module == "AppConfig.pm":
            continue  # Template loads AppConfig only for tpage and ttree.
        assert f"INC /usr/lib/perl5/{module}" in exercise["stdout"], module
    control = results["no-perl5lib"]
    assert control["exit"] != 0 and "Moo.pm" in control["stderr"], (
        "without PERL5LIB the catalog's perl still found Moo")

    receipt = {
        "installs": sources,
        "perlRealSha256": digest(perl / "bin/perl.real"),
        "recipes": {name: digest(source_root / name / "repro.nim")
                    for name in ["perl", *MODULES]},
        "results": results,
    }
    (work / "qualification.json").write_text(json.dumps(receipt, indent=2) + "\n")
    print(work / "qualification.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
