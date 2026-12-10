## intltool, the translation helpers that GTK-era applications still run
## from `configure` and `make`: `intltoolize`, `intltool-update`,
## `intltool-merge`, `intltool-extract` and `intltool-prepare`, plus the
## `IT_PROG_INTLTOOL` Autoconf macro (`share/aclocal/intltool.m4`).
##
## * Source: https://launchpad.net/intltool/trunk/0.51.0/+download/intltool-0.51.0.tar.gz
##   (0.51.0, upstream's latest release; upstream is dormant).
## * sha256: computed from the bytes downloaded here. Upstream publishes no
##   sha256: its MD5 (`12e517cac2b57a0121cda351570f1e63`) matches those bytes,
##   its detached signature verifies against the release key
##   (9EBD 0016 80E8 C8F9 FAC6 1A9B E1A7 01D4 C9DE 75B5), and Spack pins the
##   same sha256.
## * Patch: `patches/perl5.26-regex-fixes.patch`, Debian's (also Nixpkgs'),
##   escapes the literal `{` in `intltool-update`'s regular expressions,
##   which Perl 5.26 and later reject.
## * Build: the shipped `configure` (it requires XML::Parser), `make`,
##   `make check` unless `runTests` is off, then `make install` into a
##   staging root that the install mirror takes the `usr/` tree of.
## * Relocatable: `intltoolize` finds its data files from its own location,
##   and the four Perl scripts run behind `perl_module_support` wrappers that
##   put XML::Parser on `PERL5LIB` (from `share/perl-modules/closure`).
## * Consumers: a project's own `configure` runs `perl -e 'require
##   XML::Parser'` through `IT_PROG_INTLTOOL`, so its recipe sets
##   `PERL5LIB="$(perl-xml-parser)"` for that step. `intltool-update` runs
##   gettext's `xgettext`, `msgmerge` and `msgfmt`, so gettext is a
##   run-time dependency, as in Nixpkgs.
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and
##   Spack spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `intltool` (0.51.0: the Debian regex patch; perl and
##   XMLParser to build; propagates gettext, perl and XMLParser; no
##   configure flags; tests off by default) and Spack `intltool` (0.51.0:
##   the equivalent Launchpad perl-5.22 patch; perl-xml-parser to build and
##   run; no gettext; `make check` disabled because it upset `make
##   install`). The recipe runs `make check` by default (it passes on its
##   own tree); `runTests = false` matches both.
## * Verification: not built. It needs `perl-xml-parser`, which the
##   engine's path mode could not build in the cloud sandbox; the recipe's
##   steps were run by hand there against a hand-built XML::Parser: its
##   self-test passes, and `intltoolize`, `intltool-merge` and
##   `intltool-extract` work.

import repro_project_dsl

import ../perl_module_support
import ../source_recipe_paths

const
  IntltoolPerlScripts* = ["intltool-extract", "intltool-merge",
    "intltool-prepare", "intltool-update"]
    ## The Perl scripts the recipe wraps; `intltoolize` is a shell script.
  IntltoolModuleDeps = ["perl-xml-parser"]
  IntltoolRelocatePrefix* =
    """sed -i 's|^prefix=/usr$|prefix=$(CDPATH= cd -- "$(dirname -- "$0")/.." \&\& pwd)|' $out/bin/intltoolize && grep -q 'dirname' $out/bin/intltoolize"""
    ## `intltoolize` copies files from `$prefix/share/intltool`; the
    ## configured prefix is `/usr`, so the recipe makes it the directory
    ## above the script, and fails if the line it rewrites is missing.

package intltoolSource:
  versions:
    "0.51.0":
      sourceRevision = "0.51.0"
      sourceUrl = "https://launchpad.net/intltool/trunk/0.51.0/+download/intltool-0.51.0.tar.gz"
      sourceRepository = "https://git.launchpad.net/intltool"

  fetch:
    url: "https://launchpad.net/intltool/trunk/0.51.0/+download/intltool-0.51.0.tar.gz"
    sha256: "67c74d94196b153b774ab9f89b2fa6c6ba79352407037c8c14d5aeb334e959cd"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "perl-xml-parser"
    "make"
    "patch"
    "sh"
    "awk"
    "grep"
    "sed"
    "cmp"
    "tr"
    "mkdir"
    "rm"
    "find"
    "cat"
    "chmod"
    "mv"
    "cp"

  config:
    ## Run `make check` after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable intltoolize:
    build:
      let env = perlEnvPrefix(IntltoolModuleDeps)
      shell perlPatchCommand(
        sourcePackagePath("intltool", "patches", "perl5.26-regex-fixes.patch"))
      shell env & "./configure --prefix=/usr"
      shell env & "make"
      if readConfigurable[bool]("package.intltoolSource.runTests"):
        shell env & "make check"
      shell env & "rm -rf $out/stage && make DESTDIR=$out/stage install && " &
        "cp -a $out/stage/usr/. $out/ && rm -rf $out/stage"
      shell IntltoolRelocatePrefix
      shell perlClosureCommand(IntltoolModuleDeps)
      shell perlWrapScriptsCommand(["intltoolize"])

  executable `intltool-update`:
    discard

  executable `intltool-merge`:
    discard

  executable `intltool-extract`:
    discard

  executable `intltool-prepare`:
    discard

  runtimeDeps:
    "perl >=5.40"
    "perl-xml-parser"
    "gettext"
    "sh"
    "cat"
    "dirname"
