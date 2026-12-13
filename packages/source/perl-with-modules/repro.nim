## perl-with-modules -- the catalog's source-built Perl with a pinned set of
## CPAN distributions in its library, for build-time code generators.
##
## freecell-solver and black-hole-solver generate C at configure and build
## time with Perl scripts that load Moo, Path::Tiny and Template Toolkit,
## and their CMake runs the `perl` it finds on the PATH. That interpreter
## must therefore carry the modules itself. This recipe is the Perl
## counterpart of `python3-with-modules`, and of Nixpkgs'
## `perl.withPackages`.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-with-modules` (PATH tool profile; `perl`
## and the seven distributions below from their catalog source recipes)
## produced a `perl-with-modules` reporting `v5.40.0`. Run from a clean
## environment with no `PERL5LIB`, it loads Moo 2.005005, Path::Tiny 0.150 and
## Template 3.106 from its own library, builds a Moo class with an `around`
## modifier, round-trips UTF-8 text through Path::Tiny and renders a template
## with `Template::Stash`. The build host's Perl 5.38 and its `pod2man` run
## beneath it, and black-hole-solver and freecell-solver build with it.
##
## ## Assembly
##
## The recipe copies the completed install mirror of the catalog's `perl`
## recipe, then copies in the module trees that the catalog's CPAN
## distribution recipes publish (`packages/source/perl-<distribution>`,
## built with `packages/source/perl_module_tree.nim`). Running a
## distribution's command (`perl-moo`) prints its tree. The trees go into
## the interpreter's own library directory, `lib/perl5/<version>`, which
## `bin/perl` puts on `@INC` by itself (see "The interpreter"). A consumer
## therefore runs `perl` with no `PERL5LIB`, exactly as it runs the
## catalog's `perl`, and `bin/perl-with-modules` is the same interpreter
## under the package's name. A file that would replace one already in that
## directory (a core module, or another distribution's file) stops the
## build.
##
## Nothing runs the assembled interpreter. As in `python3-with-modules`, the
## copied layout is inspected instead: the build checks that it holds
## exactly one core library directory and that the entry modules arrived.
## Neither a bootstrap `perl` nor the build host's `perl` takes part.
##
## ## The interpreter
##
## The `perl` recipe installs the interpreter as `bin/perl.real`, beside a
## `bin/perl` script that runs it. The interpreter's compiled-in `@INC`
## names `/usr`, so that script exports a `PERL5LIB` naming
## `lib/perl5/5.40.0` and its `x86_64-linux` directory, and every process
## started below it inherits the variable. A Perl of another version started
## there loads this library's `Config.pm` and stops with "Perl lib version
## (5.40.0) doesn't match executable". The solvers' builds start one: they
## run `pod2man` by name, and in path mode on a host that has Perl, the
## `/usr/bin` that holds `cmake` comes first on the build's `PATH`, so that
## is the host's `pod2man` under the host's Perl. The assembly therefore
## replaces `bin/perl` with a script that exports `lib/perl5` alone. Perl
## adds the `5.40.0/x86_64-linux` and `5.40.0` directories under a
## `PERL5LIB` entry by itself, so this interpreter searches its library in
## the same order as before, while a Perl of another version adds neither
## and finds no module in `lib/perl5`. Nixpkgs' wrapper likewise puts an
## unversioned directory, `lib/perl5/site_perl`, on `PERL5LIB`. The script
## sets `LD_LIBRARY_PATH` for `lib/libperl.so` as the `perl` recipe's does,
## and finds its prefix from `$0` without running `dirname`.
##
## ## Programs
##
## The Perl programs that the `perl` recipe installs beside the interpreter
## (`pod2man`, `prove`, `perldoc`, ...) start with `#!/usr/bin/perl`, the
## interpreter its `Configure -Dprefix=/usr` names. Run from this prefix,
## each would start whatever Perl the machine has at that path, or fail on a
## machine with none. The assembly therefore rewrites that first line into a
## `/bin/sh` preamble that runs the `perl` in the same directory with `-x`,
## which skips to the original line, now `#!perl`, and keeps its switches.
## Nixpkgs gets the same result by rewriting the line to its own Perl's
## store path, which a relocatable tree cannot name.
##
## ## Modules
##
## The pinned set is the run-time closure of Moo, Path::Tiny and Template
## Toolkit that Perl 5.40.0's core library does not already provide. Each
## distribution's `META.json` was read to establish it. Every other module
## those three require at run time is in the core of the catalog's Perl, at
## or above the required version:
##
## | Distribution | Recipe | Needed by |
## |---|---|---|
## | Moo | `perl-moo` | freecell-solver's generators, and CMake's check |
## | Class-Method-Modifiers | `perl-class-method-modifiers` | Moo |
## | Role-Tiny | `perl-role-tiny` | Moo |
## | Sub-Quote | `perl-sub-quote` | Moo (`Sub::Quote`, `Sub::Defer`) |
## | Path-Tiny | `perl-path-tiny` | both solvers' generators |
## | Template-Toolkit | `perl-template-toolkit` | freecell-solver's generators |
## | AppConfig | `perl-appconfig` | Template Toolkit |
##
## ## Prior art
##
## Nixpkgs (`pkgs/development/interpreters/perl/wrapper.nix`, read at
## nixpkgs 52b65942f98289713f78f55a5c07b160c53c3fb4) builds
## `perl.withPackages` with `buildEnv`. It symlinks perl and every module
## package, with what they propagate, into one prefix. Modules sit under
## `lib/perl5/site_perl`, and every program in `bin/` is re-wrapped to
## append that directory to `PERL5LIB`. Spack (spack-packages
## a3731131727fcdd7d2df21d5f87c4205d1546ff0) has no such environment
## package. Each extension's `lib/perl5` is put on `PERL5LIB` by perl's
## `setup_dependent_*_environment`, and views link extensions into one
## prefix. This recipe copies instead of linking, because its output must
## be a self-contained, relocatable tree, as its Python counterpart's is.
## It puts the modules in the library directory rather than in a `site_perl`
## directory, because the catalog's `perl` finds only its own library
## directory relative to where it is installed. Its compiled-in `@INC` names
## `/usr`.
##
## Test-only dependencies of the distributions are not part of the set:
## Nixpkgs builds them only to run the distributions' tests, and Spack only
## under `--test`.

import std/os

import repro_project_dsl

import ../source_recipe_paths

const
  PerlWithModulesVersion* = "5.40.0"
  PerlWithModulesDistributions* = [
    "perl-class-method-modifiers",
    "perl-role-tiny",
    "perl-sub-quote",
    "perl-moo",
    "perl-path-tiny",
    "perl-appconfig",
    "perl-template-toolkit",
  ]
    ## The CPAN distribution recipes whose trees the interpreter carries,
    ## in the order they are copied.
  PerlWithModulesEntryModules* = ["Moo.pm", "Path/Tiny.pm", "Template.pm"]
    ## Checked in the assembled library: the modules the consumers load.
  PerlWithModulesTools* = [
    "sh", "mkdir", "find", "rm", "cp", "chmod", "sed", "ln",
  ]
  PerlWithModulesBuildDeps* = ["perl >=5.40"]
  PerlProgramInterpreterLine* = "#!/usr/bin/perl"
    ## The first line of the programs the `perl` recipe installs; see
    ## "Programs" in the header.
  PerlInterpreterScript* = [
    "#!/bin/sh",
    "case $0 in */*) BIN_DIR=${0%/*} ;; *) BIN_DIR=. ;; esac",
    "prefix=$(CDPATH= cd -- \"$BIN_DIR/..\" && pwd)",
    "export LD_LIBRARY_PATH=" &
      "\"$prefix/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"",
    "export PERL5LIB=\"$prefix/lib/perl5${PERL5LIB:+:$PERL5LIB}\"",
    "exec \"$prefix/bin/perl.real\" \"$@\"",
  ]
    ## The lines of the `bin/perl` the assembly writes; see "The
    ## interpreter" in the header.

  CoreLibraryScript* =
    "set -- \"$out\"/lib/perl5/5.*/strict.pm; " &
    "if [ \"$#\" -ne 1 ] || [ ! -f \"$1\" ]; then " &
    "printf '%s\\n' 'expected one Perl core library directory' >&2; " &
    "exit 1; fi; CORE_LIB=${1%/strict.pm}; "
    ## Finds the copied interpreter's library directory (the one that holds
    ## `strict.pm`) from the layout alone, and refuses a prefix with none
    ## or with more than one.

proc copyInterpreterCommand*(perlPrefix: string): string =
  ## Replaces everything in `$out` except the engine's `.stamps` with a
  ## copy of the source-built Perl prefix. Refuses before touching `$out`
  ## when the prefix has no interpreter, `bin/perl.real`.
  "PERL_PREFIX=" & quoteShell(perlPrefix) & "; " &
    "test -x \"$PERL_PREFIX/bin/perl.real\" || { " &
    "printf '%s\\n' 'source Perl interpreter missing' >&2; exit 1; }; " &
    "mkdir -p \"$out\"; " &
    "find \"$out\" -mindepth 1 -maxdepth 1 ! -name .stamps " &
    "-exec rm -rf -- {} +; " &
    "cp -a \"$PERL_PREFIX\"/. \"$out/\"; chmod -R u+w \"$out\""

proc writeInterpreterCommand*(): string =
  ## Replaces the copied `bin/perl` with `PerlInterpreterScript`. The old
  ## file is removed first, so that a link is never written through.
  var lines = ""
  for line in PerlInterpreterScript:
    lines.add(" " & quoteShell(line))
  "rm -f \"$out/bin/perl\"; printf '%s\\n'" & lines &
    " > \"$out/bin/perl\"; chmod 0755 \"$out/bin/perl\""

proc relocateProgramsCommand*(): string =
  ## Rewrites the first line of each program in the copied `bin/` that
  ## starts the interpreter at `/usr/bin/perl`, so that it starts the `perl`
  ## beside it instead (see "Programs" in the header). Symbolic links, the
  ## interpreter itself and every other file are left alone.
  "set -e; for program in \"$out\"/bin/*; do " &
    "if [ -L \"$program\" ] || [ ! -f \"$program\" ]; then continue; fi; " &
    "first=$(sed -n '1{p;q;}' \"$program\"); " &
    "case $first in '" & PerlProgramInterpreterLine & "' | '" &
    PerlProgramInterpreterLine & " '*) ;; *) continue ;; esac; " &
    "sed -i -e '1s|^" & PerlProgramInterpreterLine & "|#!perl|' " &
    "-e '1i #!/bin/sh' " &
    "-e '1i case $0 in */*) BIN_DIR=${0%/*} ;; *) BIN_DIR=. ;; esac' " &
    "-e '1i exec \"$BIN_DIR/perl\" -x \"$0\" \"$@\"' \"$program\"; done"

proc addDistributionCommand*(distribution: string): string =
  ## Copies the tree `distribution`'s command prints into the interpreter's
  ## library directory, after checking that none of its files is already
  ## there.
  CoreLibraryScript &
    "ROOT=$(" & distribution & "); " &
    "test -d \"$ROOT\" || { printf '%s\\n' '" & distribution &
    ": printed no module directory' >&2; exit 1; }; " &
    "clash=$(cd \"$ROOT\" && find . ! -type d -print | " &
    "while IFS= read -r file; do " &
    "if [ -e \"$CORE_LIB/$file\" ] || [ -L \"$CORE_LIB/$file\" ]; then " &
    "printf '%s\\n' \"$file\"; fi; done); " &
    "if [ -n \"$clash\" ]; then printf '%s\\n' '" & distribution &
    ": would replace files already in the Perl library:' \"$clash\" >&2; " &
    "exit 1; fi; " &
    "cp -a \"$ROOT\"/. \"$CORE_LIB\"/"

proc checkEntryModulesCommand*(): string =
  ## Checks that the modules the consumers load are in the library.
  var modules = ""
  for module in PerlWithModulesEntryModules:
    modules.add(" '" & module & "'")
  CoreLibraryScript & "for module in" & modules & "; do " &
    "test -f \"$CORE_LIB/$module\" || { printf '%s\\n' " &
    "\"$module is missing from the assembled Perl library\" >&2; " &
    "exit 1; }; done"

package perlWithModulesSource:
  versions:
    "5.40.0":
      sourceRevision = "perl-5.40.0-with-modules"
      sourceUrl = "in-tree-assembly:from-perl-5.40.0"
      sourceRepository = "https://github.com/Perl/perl5"

  nativeBuildDeps:
    ## The CPAN distributions; each command prints its module tree.
    "perl-class-method-modifiers"
    "perl-role-tiny"
    "perl-sub-quote"
    "perl-moo"
    "perl-path-tiny"
    "perl-appconfig"
    "perl-template-toolkit"
    ## The tools the assembly runs.
    "sh"
    "mkdir"
    "find"
    "rm"
    "cp"
    "chmod"
    "sed"
    "ln"

  buildDeps:
    ## The interpreter that is copied: a package input, not a tool that
    ## runs.
    "perl >=5.40"

  executable `perl-with-modules`:
    ## The assembled interpreter. `bin/perl` beside it is the same program.
    build:
      shell copyInterpreterCommand(sourcePackageInstallPath("perl", "usr"))
      shell writeInterpreterCommand()
      shell relocateProgramsCommand()
      for distribution in PerlWithModulesDistributions:
        shell addDistributionCommand(distribution)
      shell checkEntryModulesCommand()
      shell "ln -sf perl \"$out/bin/perl-with-modules\""

  runtimeDeps:
    discard
