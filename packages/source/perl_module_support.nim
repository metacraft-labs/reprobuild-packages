## Shared build steps for the catalog's CPAN distribution recipes.
##
## A Perl distribution recipe (`packages/source/perl-<name>`) imports this
## module and calls `perlDistribution` from the `build:` body of its
## executable. The steps run in the extracted source tree, which is the
## working directory of a recipe's `shell` actions:
##
## 1. configure: `perl Makefile.PL INSTALL_BASE=$out` (ExtUtils::MakeMaker)
##    or `perl Build.PL --install_base $out` (Module::Build);
## 2. build: `make` or `perl Build`;
## 3. test: `make test` or `perl Build test`, unless the recipe turns its
##    `runTests` option off (the same default as Nixpkgs' `doCheck`);
## 4. install, then drop the man pages, `.packlist` and `perllocal.pod`.
##
## ## Install layout and PERL5LIB wiring
##
## Modules land in `$out/lib/perl5` (with the architecture directory under
## it for XS modules, which Perl adds to `@INC` on its own when the root is
## on `PERL5LIB`). The engine exports no `PERL5LIB`, so every distribution
## publishes its module search path through a command named after the
## recipe, the same way the catalog's Python modules publish their roots:
##
##     PERL5LIB="$(perl-yaml-tiny)" perl -MYAML::Tiny -e ...
##
## The command prints the distribution's own root followed by the search
## path of every Perl module it depends on at run time, so one `$(...)`
## gives a consumer the whole closure. The dependencies' part is recorded at
## build time in `share/perl-modules/closure`; the distribution's own root
## is found relative to the command, so the install mirror stays
## relocatable.
##
## Scripts a distribution installs (`podselect`, `po4a`, `intltool-merge`,
## ...) are moved to `libexec/perl-scripts/` and replaced in `bin/` by a
## small `sh` wrapper that sets that same search path and runs the script
## with the `perl` found on `PATH`.
##
## An XS module is compiled against the `perl` that built it, and loads
## only into a `perl` of the same version and configuration. Consumers must
## therefore run the `perl` the recipe built with (the catalog's `perl`).

import std/strutils

import repro_project_dsl

type
  PerlBuildTool* = enum
    ## The configure entry point a CPAN distribution ships.
    pbtMakeMaker   ## `Makefile.PL`, driven by ExtUtils::MakeMaker and make.
    pbtModuleBuild ## `Build.PL`, driven by Module::Build's `Build` script.

const
  PerlStepTools* = ["sh", "mkdir", "rm", "find", "cat", "chmod", "mv", "cp"]
    ## The tools the shared steps run besides `perl` and the build driver;
    ## a recipe declares each in `nativeBuildDeps:`, because a `shell`
    ## action's `PATH` holds only the tools its package declares.
  PerlWrapperTools* = ["sh", "cat", "dirname"]
    ## The tools the generated `bin/` wrappers run; a recipe declares each
    ## in `runtimeDeps:` next to `perl`.
  PerlModuleLibDir* = "lib/perl5"
    ## Where `INSTALL_BASE` / `--install_base` puts the modules.
  PerlModuleClosureFile* = "share/perl-modules/closure"
    ## The run-time module search path of the distribution's dependencies.
  PerlScriptDir* = "libexec/perl-scripts"
    ## Where the distribution's own scripts move to behind their wrappers.

proc perlModuleSearchPath*(moduleDeps: openArray[string]): string =
  ## A shell expression that expands to the colon-joined module search path
  ## of `moduleDeps`, each one a catalog Perl distribution whose command
  ## prints its closure (`$(perl-class-inspector)`).
  var parts: seq[string] = @[]
  for dep in moduleDeps:
    parts.add("$(" & dep & ")")
  parts.join(":")

proc perlEnvPrefix*(moduleDeps: openArray[string];
                    buildModuleDeps: openArray[string] = []): string =
  ## The prefix every step's command starts with: fail on the first error,
  ## never prompt (Module::Install and ExtUtils::MakeMaker ask questions
  ## otherwise), and put the dependencies' modules on `PERL5LIB`.
  result = "set -e; export PERL_MM_USE_DEFAULT=1 PERL_AUTOINSTALL=--skipdeps; "
  var all: seq[string] = @[]
  for dep in buildModuleDeps: all.add(dep)
  for dep in moduleDeps: all.add(dep)
  if all.len > 0:
    result.add("export PERL5LIB=\"" & perlModuleSearchPath(all) &
      "${PERL5LIB:+:$PERL5LIB}\"; ")

proc perlPatchCommand*(patchFile: string; strip = 1): string =
  ## Applies `patchFile` to the source tree unless it is already applied,
  ## so the action can run again on a tree it patched before.
  let file = "\"" & patchFile & "\""
  "if patch -p" & $strip & " -R --dry-run -s -f -i " & file &
    " >/dev/null 2>&1; then :; else patch -p" & $strip & " -f -i " & file &
    "; fi"

proc perlConfigureCommand*(tool: PerlBuildTool;
                           configureArgs: openArray[string] = []): string =
  ## The configure command for `tool`, installing under `$out`. Both
  ## configure scripts can exit 0 without writing their build file when a
  ## probe fails (XML::Parser does so when expat is missing), so the
  ## command also checks that the file exists.
  case tool
  of pbtMakeMaker:
    result = "perl Makefile.PL INSTALL_BASE=$out NO_PACKLIST=1 NO_PERLLOCAL=1"
  of pbtModuleBuild:
    result = "perl Build.PL --install_base $out"
  for arg in configureArgs:
    result.add(" " & arg)
  case tool
  of pbtMakeMaker: result.add(" && test -f Makefile")
  of pbtModuleBuild: result.add(" && test -f Build")

proc perlBuildCommand*(tool: PerlBuildTool; target = ""): string =
  ## The build command; `target` names a make target or a Module::Build
  ## action other than the default one (po4a builds only `code`).
  result =
    case tool
    of pbtMakeMaker: "make"
    of pbtModuleBuild: "perl Build"
  if target.len > 0:
    result.add(" " & target)

proc perlTestCommand*(tool: PerlBuildTool): string =
  case tool
  of pbtMakeMaker: "make test"
  of pbtModuleBuild: "perl Build test"

proc perlInstallCommand*(tool: PerlBuildTool): string =
  ## Installs, then removes what a relocatable module tree must not carry:
  ## man pages (the catalog's Perl recipes skip documentation, as the
  ## catalog's `perl` does), the install bookkeeping files that record
  ## absolute paths, and the empty directories they leave.
  result =
    case tool
    of pbtMakeMaker: "make install"
    of pbtModuleBuild: "perl Build install"
  result.add(" && rm -rf $out/man && " &
    "find $out/" & PerlModuleLibDir & " \\( -name .packlist -o " &
    "-name perllocal.pod \\) -type f -delete && " &
    "find $out -depth -type d -empty -delete && mkdir -p $out/" &
    PerlModuleLibDir)

proc perlClosureCommand*(moduleDeps: openArray[string]): string =
  ## Records the dependencies' run-time module search path.
  result = "mkdir -p $out/share/perl-modules && printf '%s\\n' \"" &
    perlModuleSearchPath(moduleDeps) & "\" > $out/" & PerlModuleClosureFile

const PerlPrefixLine =
  "prefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\n" &
  "closure=$(cat \"$prefix/" & PerlModuleClosureFile & "\")\n"

proc perlSearchPathCommand*(command: string): string =
  ## Writes `bin/<command>`, which prints the distribution's module search
  ## path: its own root, then its dependencies' closure.
  let script = "#!/bin/sh\n" & PerlPrefixLine &
    "echo \"$prefix/" & PerlModuleLibDir & "${closure:+:$closure}\"\n"
  result = "mkdir -p $out/bin && cat > $out/bin/" & command &
    " <<'REPRO_PERL_EOF'\n" & script & "REPRO_PERL_EOF\n" &
    "chmod 0755 $out/bin/" & command

proc perlWrapScriptsCommand*(keep: openArray[string] = []): string =
  ## Moves every script in `bin/` except `keep` to `libexec/perl-scripts/`
  ## and puts a wrapper in its place that runs it with the distribution's
  ## module search path.
  let wrapper = "#!/bin/sh\n" & PerlPrefixLine &
    "PERL5LIB=\"$prefix/" & PerlModuleLibDir &
    "${closure:+:$closure}${PERL5LIB:+:$PERL5LIB}\"\n" &
    "export PERL5LIB\n" &
    "exec perl \"$prefix/" & PerlScriptDir & "/${0##*/}\" \"$@\"\n"
  var skip = ""
  for name in keep:
    skip.add("[ \"$name\" = \"" & name & "\" ] && continue; ")
  result = "mkdir -p $out/bin $out/" & PerlScriptDir &
    " && cat > $out/" & PerlScriptDir & "/.wrapper <<'REPRO_PERL_EOF'\n" &
    wrapper & "REPRO_PERL_EOF\n" &
    "for script in $out/bin/*; do [ -f \"$script\" ] || continue; " &
    "name=${script##*/}; " & skip &
    "mv \"$script\" $out/" & PerlScriptDir & "/\"$name\"; " &
    "cp $out/" & PerlScriptDir & "/.wrapper \"$script\"; " &
    "chmod 0755 \"$script\"; done; rm -f $out/" & PerlScriptDir & "/.wrapper"

proc perlDistribution*(command: string;
                       tool: PerlBuildTool = pbtMakeMaker;
                       moduleDeps: openArray[string] = [];
                       buildModuleDeps: openArray[string] = [];
                       configureArgs: openArray[string] = [];
                       runTests = true;
                       buildTarget = "";
                       environment = "";
                       prepareCommands: openArray[string] = []) =
  ## Records the `shell` actions that build, test and install one CPAN
  ## distribution, publish its search path as `bin/<command>` and wrap the
  ## scripts it installs. Call it from the `build:` body of the recipe's
  ## first executable. An application whose recipe exports only scripts
  ## (po4a) passes an empty `command` and gets no search-path command.
  ##
  ## `moduleDeps` names the catalog Perl distributions it needs at run time
  ## (and so also to build and test); `buildModuleDeps` those it needs only
  ## to configure or build (File::ShareDir::Install, Module::Build), which
  ## stay out of its published search path; `buildTarget` replaces the default build target;
  ## `environment` is extra shell statements run before every step, such as
  ## `export` lines; `prepareCommands` are actions run once before
  ## configuring, such as applying a patch (`perlPatchCommand`).
  let env = perlEnvPrefix(moduleDeps, buildModuleDeps) & environment
  for command in prepareCommands:
    shell command
  shell env & perlConfigureCommand(tool, configureArgs)
  shell env & perlBuildCommand(tool, buildTarget)
  if runTests:
    shell env & perlTestCommand(tool)
  shell env & perlInstallCommand(tool)
  # The dependencies' commands are on PATH as declared tools; the step
  # needs no PERL5LIB, and leaving it out keeps the build-only modules
  # visibly out of the recorded closure.
  shell "set -e; " & perlClosureCommand(moduleDeps)
  if command.len > 0:
    shell perlWrapScriptsCommand([command])
    shell perlSearchPathCommand(command)
  else:
    shell perlWrapScriptsCommand()
