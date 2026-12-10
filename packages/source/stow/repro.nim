## GNU Stow from source: the symlink farm manager. `stow` links the files of
## a package directory into a target tree (dotfiles into `$HOME`, or
## `/usr/local/stow/<pkg>` into `/usr/local`) and takes them out again;
## `chkstow` reports stray and broken links in a target tree.
##
## * Source: https://ftp.gnu.org/gnu/stow/stow-2.4.1.tar.bz2 (2.4.1, the
##   latest release, 2024-09-08).
## * sha256: computed over the bytes downloaded from ftp.gnu.org. Upstream
##   publishes no checksum (its release announcement carries none), only a
##   detached GPG signature, which verified against the GNU keyring (signer
##   Adam Spiers, key 942B9075ACCA04E9037C73FED31B5563DAC1D4FA). Nixpkgs and
##   Spack pin the same digest for the same file.
## * Build: the release's generated `configure` and Makefile, with the
##   catalog's Perl. The info manual, the man page and the HTML manual are
##   prebuilt in the tarball and newer than their sources, so neither
##   Texinfo nor pod2man runs. `AM_UPDATE_INFO_DIR=no` keeps
##   `share/info/dir`, an index every info package would share, out of the
##   install tree. The Makefile's rules for the scripts, the modules and the
##   docs create their directory with `[ -d bin ] || mkdir bin`; under
##   parallel make in the out-of-tree build directory two of them can test
##   before either creates it (`mkdir: cannot create directory 'bin': File
##   exists`), so before configure those lines become automake's
##   `$(MKDIR_P) bin`, which tolerates the race. Nixpkgs and Spack build in
##   the source tree, where the directories already exist.
## * Relocation: `configure` writes the absolute path of the building Perl
##   into the shebang of `stow` and `chkstow`, and `stow` finds `Stow.pm` and
##   `Stow/Util.pm` through an absolute `use lib` line (or none, when the
##   module directory is in that Perl's own `@INC`). After `make install` both
##   shebangs become `#!/usr/bin/env perl`, and `stow` loads its modules from
##   `share/perl5` beside its own resolved location (`$FindBin::RealBin`),
##   so the installed tree works wherever it is placed and through a
##   symlink, as the catalog's autoconf recipe does. The modules go to
##   `share/perl5` (`--with-pmdir`), not to the directory upstream derives
##   from the building Perl's `installsitelib`, which names that Perl's
##   version (`lib/perl5/site_perl/5.42.0` for the Perl that checked this).
## * Perl: upstream asks for 5.6.1 (`require 5.006_001`, as does Spack),
##   but `stow` imports `GetOptionsFromArray`, which Getopt::Long has had
##   since 2.36; the first Perl to ship that is 5.8.9
##   (`Module::CoreList->first_release("Getopt::Long", 2.36)`). Every other
##   module it loads is core.
## * Tests: not run. `make check` needs Test::Output, which the catalog does
##   not provide; configure only warns that it is missing.
## * Prior art: Nixpkgs `pkgs/by-name/st/stow/package.nix` at
##   f13cc2263db2091fb4650f8029eb334455cbde33 (2.4.1 from the same
##   `.tar.bz2`; Perl, IO::Stringy and Test::Output as inputs; `doCheck`; no
##   configure flags and no patches) and Spack `stow/package.py` in
##   spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6
##   (`AutotoolsPackage`, `perl@5.6.1:`, no variants, no `configure_args`).
##   Neither exposes a build option, so this recipe has none. It does not
##   run the tests Nixpkgs runs (above), and it leaves out IO::Stringy, which
##   only upstream's alternative `Build.PL` installer names.
## * Verification: built in the cloud sandbox (V2), with `repro build` and
##   the host's Perl 5.42.0 and GNU make 4.4.1 on PATH; the build-output
##   test then stowed a fixture package into a temporary home, found no
##   bad links with `chkstow` and unstowed it.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  StowVersion* = "2.4.1"
  StowSourceUrl* = "https://ftp.gnu.org/gnu/stow/stow-2.4.1.tar.bz2"
  StowSourceSha256* =
    "0d85a8513677e7923697bce42cdbb33d2b57af915abde1d0671e7ae80b2ef0b4"
  StowSourceRepository* = "https://git.savannah.gnu.org/git/stow.git"
  StowModuleDir* = "/usr/share/perl5"
    ## Where `Stow.pm` and `Stow/Util.pm` are installed (`--with-pmdir`),
    ## under the `/usr` prefix the install tree is staged at.
  StowModuleDirFromBin* = "../share/perl5"
    ## The same directory, seen from `/usr/bin`.
  StowConfigureOptions* = ["--with-pmdir=" & StowModuleDir]
  StowInstallMakeVars* = ["AM_UPDATE_INFO_DIR=no"]
  StowCommands* = ["stow", "chkstow"]
  StowVpathMkdirPatch* =
    r"sed -i -E 's/\[ -d ([a-z]+) \] \|\| mkdir \1 # required in vpath mode/" &
    r"$(MKDIR_P) \1 # required in vpath mode/' ./src/Makefile.in; " &
    r"if ! grep -q -F '$(MKDIR_P) bin # required in vpath mode' " &
    r"./src/Makefile.in || grep -q -E " &
    r"'\] \|\| mkdir [a-z]+ # required in vpath mode' ./src/Makefile.in; " &
    r"then echo 'stow: the mkdir rules of Makefile.in were not rewritten' >&2; " &
    r"exit 1; fi"
    ## Run in the recipe root before configure: every
    ## `[ -d <dir> ] || mkdir <dir>` rule becomes `$(MKDIR_P) <dir>`, and the
    ## step fails when there was nothing to rewrite or a rule is left.

proc shellSingleQuoted(value: string): string =
  "'" & value.replace("'", "'\"'\"'") & "'"

const StowRelocationProgram* = """
use strict;
use warnings;
my ($bin) = @ARGV;
for my $tool ('stow', 'chkstow') {
  my $path = "$bin/$tool";
  open my $input, '<', $path or die "open $path: $!";
  my $text = do { local $/; <$input> };
  close $input or die "close $path: $!";
  $text =~ s{\A#![^\n]*}{#!/usr/bin/env perl} or die "no shebang in $path";
  if ($tool eq 'stow') {
    $text =~ s{^use lib """" & StowModuleDir & """";\n}{}m;
    $text =~ s{^use Stow;$}{use FindBin;\nuse lib "\$FindBin::RealBin/""" &
      StowModuleDirFromBin & """";\nuse Stow;}m
      or die "no 'use Stow;' line in $path";
  }
  open my $output, '>', $path or die "write $path: $!";
  print {$output} $text or die "write $path: $!";
  close $output or die "close $path: $!";
  chmod 0755, $path or die "chmod $path: $!";
}
"""
  ## Run after `make install` over the staged `usr/bin`: the portable
  ## shebang for both commands, and the module path of `stow` taken
  ## relative to the resolved location of the script.

proc stowRelocationCommand*(): string =
  "perl -e " & shellSingleQuoted(StowRelocationProgram) &
    " \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin\""

package stowSource:
  versions:
    "2.4.1":
      sourceRevision = "v" & StowVersion
      sourceUrl = StowSourceUrl
      sourceRepository = StowSourceRepository

  fetch:
    url: "https://ftp.gnu.org/gnu/stow/stow-2.4.1.tar.bz2"
    sha256: "0d85a8513677e7923697bce42cdbb33d2b57af915abde1d0671e7ae80b2ef0b4"
    extractStrip: 1

  nativeBuildDeps:
    ## configure looks Perl up (`AC_PATH_PROGS`) and the Makefile runs it to
    ## check the module directory; the install step's relocation is a Perl
    ## program too.
    "perl >=5.8.9"
    "make"
    ## The Makefile generates the scripts and modules with sed and reads
    ## `perl -V` with awk.
    "sed"
    "awk"
    "grep"

  config:
    discard

  executable stow:
    ## `bin/stow`, which loads `share/perl5/Stow.pm` and `Stow/Util.pm`.
    discard

  executable chkstow:
    ## `bin/chkstow`, standalone.
    discard

  build:
    setCurrentOwningPackageOverride("stowSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @StowConfigureOptions,
        installMakeVars = @StowInstallMakeVars,
        srcPatches = @[StowVpathMkdirPatch],
        postInstallCommands = @[stowRelocationCommand()])
      for command in StowCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Both commands run under `#!/usr/bin/env perl` and need only core
    ## modules.
    "perl >=5.8.9"
    "env"
