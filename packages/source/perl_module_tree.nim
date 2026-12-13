## The shared build steps of the catalog's CPAN distribution recipes
## (`packages/source/perl-<distribution>`), the Perl counterpart of its
## Python module recipes (`python-markupsafe`, `python-jinja2`, ...).
##
## A distribution recipe publishes the module tree of one pure-Perl CPAN
## distribution: the build copies the distribution's `lib/` tree to
## `$out/lib/perl5` and writes `bin/<command>`, a script that prints that
## directory. `perl-with-modules` runs each command to find the trees it
## copies into its interpreter, as `python3-with-modules` runs
## `python-markupsafe`. A consumer that needs one distribution alone can
## put the command's output on `PERL5LIB`; it then also needs the trees of
## the distribution's `runtimeDeps:`, which the command does not print.
##
## ## Why a copy, and not `perl Makefile.PL && make install`
##
## For a distribution without XS and without generated modules, what
## ExtUtils::MakeMaker installs is the `lib/` tree as shipped: its
## `pm_to_blib` step copies every file under `lib/` and the install step
## copies the result. Copying it directly runs no interpreter at build time,
## so neither the build host's `perl` nor its version can change what is
## installed, which is why `python3-with-modules` copies its modules too.
## The price is the distribution's own test suite, which does not run here;
## a recipe records in its header how it was checked instead.
##
## A copy cannot build what MakeMaker would compile or generate, so the
## first step refuses a `lib/` tree that holds an XS source (`*.xs`), C or
## a module generator (`*.PL`). A distribution with an optional compiled
## part outside `lib/` (Template Toolkit's XS stash under `xs/`) is
## published without it, as `python-markupsafe` is published without its C
## speedups; its recipe says so.
##
## The last check is that the distribution's entry modules arrived, so a
## tarball whose layout changes fails the build instead of publishing an
## empty tree.

import std/strutils

import repro_project_dsl

const
  PerlModuleLibDir* = "lib/perl5"
    ## Where a distribution's modules land under `$out`: the layout
    ## ExtUtils::MakeMaker's `INSTALL_BASE` gives pure-Perl modules.
  PerlModuleTreeTools* = ["sh", "find", "rm", "mkdir", "cp", "chmod"]
    ## The tools the steps run. A recipe declares each in
    ## `nativeBuildDeps:`, because a `shell` action's `PATH` holds only the
    ## tools its package declares.
  PerlModuleUnbuildablePatterns* = ["*.xs", "*.c", "*.h", "*.PL"]
    ## Files under `lib/` that MakeMaker would compile or run, and a copy
    ## cannot.

proc perlModuleTreeCommands*(command: string;
                             entryModules: openArray[string]): seq[string] =
  ## The shell commands, in order, that publish the extracted
  ## distribution's `lib/` tree as `$out/lib/perl5` and write
  ## `$out/bin/<command>`. `entryModules` are paths relative to `lib/`
  ## (`Moo.pm`, `Template/Config.pm`) that must be present afterwards.
  doAssert command.len > 0
  doAssert entryModules.len > 0
  var unbuildable: seq[string] = @[]
  for pattern in PerlModuleUnbuildablePatterns:
    unbuildable.add("-name '" & pattern & "'")
  result.add("set -e; test -d \"$extracted/lib\" || { printf '%s\\n' '" &
    command & ": the distribution has no lib/ directory' >&2; exit 1; }; " &
    "found=$(find \"$extracted/lib\" \\( " & unbuildable.join(" -o ") &
    " \\) -print); if [ -n \"$found\" ]; then printf '%s\\n' '" & command &
    ": lib/ holds files only a MakeMaker build can compile or generate:' " &
    "\"$found\" >&2; exit 1; fi")
  # CPAN tarballs often ship read-only files; make an earlier output
  # removable, and this one removable by the next build.
  result.add("set -e; if [ -d \"$out/" & PerlModuleLibDir & "\" ]; then " &
    "chmod -R u+w \"$out/" & PerlModuleLibDir & "\"; fi; " &
    "rm -rf \"$out/" & PerlModuleLibDir & "\"; " &
    "mkdir -p \"$out/bin\" \"$out/" & PerlModuleLibDir & "\"; " &
    "cp -a \"$extracted/lib/.\" \"$out/" & PerlModuleLibDir & "/\"; " &
    "chmod -R u+w \"$out/" & PerlModuleLibDir & "\"")
  var modules = ""
  for module in entryModules:
    doAssert not module.contains('\'') and not module.startsWith("/")
    modules.add(" '" & module & "'")
  result.add("set -e; for module in" & modules & "; do " &
    "test -f \"$out/" & PerlModuleLibDir & "/$module\" || { " &
    "printf '%s\\n' \"" & command & ": $module is not in the " &
    "distribution's lib/\" >&2; exit 1; }; done")
  # The command finds the tree from its own path with the shell alone, so
  # running it needs no tool beyond `sh`.
  result.add("set -e; printf '%s\\n' '#!/bin/sh' " &
    "'case $0 in */*) BIN_DIR=${0%/*} ;; *) BIN_DIR=. ;; esac' " &
    "'MODULE_ROOT=$(CDPATH= cd -- \"$BIN_DIR/../" & PerlModuleLibDir &
    "\" && pwd)' 'echo \"$MODULE_ROOT\"' > " &
    "\"$out/bin/" & command & "\"; chmod 0755 \"$out/bin/" & command & "\"")

proc perlModuleTree*(command: string; entryModules: openArray[string]) =
  ## Records the `shell` actions of `perlModuleTreeCommands`. Call it from
  ## the `build:` body of the recipe's executable, which is named
  ## `command`.
  for step in perlModuleTreeCommands(command, entryModules):
    shell step
