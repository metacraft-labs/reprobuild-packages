## moreutils built from the 0.70 release source.
##
## moreutils is Joey Hess's collection of small Unix tools. The C commands
## are `isutf8`, `ifdata`, `ifne`, `pee`, `sponge`, `mispipe`, `lckdo` and
## `errno`; the Perl commands are `vidir`, `vipe`, `ts`, `combine`, `zrun` and
## `chronic`.
##
## ## Source and digest
##
## Upstream tags releases in git and publishes no tarball of its own (the
## git.joeyh.name snapshot URLs answer 500). The archive is Debian's
## `moreutils_0.70.orig.tar.xz`, whose contents are identical to upstream's
## signed `0.70` tag. Its SHA-256 is the one Debian publishes for it in the
## signed `moreutils_0.70-1.dsc`; bytes downloaded for this recipe match it.
##
## Build status: built in the cloud sandbox (V2): `repro build
## --tool-provisioning=path`, then a smoke run of the installed commands.
##
## ## What is left out, and why
##
## * moreutils' own `parallel` is not installed. GNU parallel
##   (`packages/source/parallel`) owns that command name in this catalog.
##   Arch installs the moreutils one as `parallel-moreutils` and Nixpkgs gives
##   it a lower priority; here `BINS` simply omits it, so the two packages
##   can be installed side by side.
## * The manual pages of the C commands are DocBook and would need `xsltproc`,
##   `xmllint`, docbook-xsl and the DocBook 4.4 DTD. `MANS` lists only the
##   pages `pod2man` (part of Perl) generates from the Perl commands. `MANS`
##   cannot be empty (`install -m 644` would get no file), and must not be
##   `.noop` (the install target then sleeps for an hour).
##
## ## Build shape
##
## A plain Makefile with no configure step, driven as Nixpkgs drives it:
## `PREFIX`, and `INSTALL_BIN=install` so the install does not strip the
## binaries (the install mirror owns that). The Perl commands' `#!/usr/bin/perl`
## becomes `#!/usr/bin/env perl`, so they run with the `perl` on `PATH`.
##
## `ts` needs only core Perl modules (`ts -r` additionally loads
## `Date::Parse` and `Time::Duration`); `chronic` needs `IPC::Run`. Those
## three non-core modules are not packaged in this catalog yet, so they are
## not declared; Nixpkgs builds them into its Perl.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MoreutilsVersion* = "0.70"
  MoreutilsSourceUrl* =
    "https://deb.debian.org/debian/pool/main/m/moreutils/moreutils_" &
      MoreutilsVersion & ".orig.tar.xz"
  MoreutilsSourceSha256* =
    "a844c5e3360a73d12c0a5624750ecc1969d64afea2e84925328f137576e2eb55"
  MoreutilsSourceRepository* = "https://git.joeyh.name/git/moreutils.git"
  MoreutilsCommands* = [
    "isutf8", "ifdata", "ifne", "pee", "sponge", "mispipe", "lckdo", "errno",
  ]
  MoreutilsPerlScripts* = [
    "vidir", "vipe", "ts", "combine", "zrun", "chronic",
  ]
  MoreutilsMakeVars* = [
    "PREFIX=/usr",
    "CC=gcc",
    "INSTALL_BIN=install",
    "BINS=isutf8 ifdata ifne pee sponge mispipe lckdo errno",
    "MANS=vidir.1 vipe.1 ts.1 combine.1 zrun.1 chronic.1",
  ]
  MoreutilsSourcePatches* = [
    # A subshell: the patch commands share one shell with the copy into the
    # build directory that follows them.
    "( cd ./src && sed -i -e '1s|^#!/usr/bin/perl|#!/usr/bin/env perl|' " &
      "vidir vipe ts combine zrun chronic )",
  ]
  MoreutilsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "perl >=5.32",
  ]

package moreutilsSource:
  versions:
    "0.70":
      sourceRevision = MoreutilsVersion
      sourceUrl = MoreutilsSourceUrl
      sourceRepository = MoreutilsSourceRepository

  fetch:
    url: MoreutilsSourceUrl
    sha256: MoreutilsSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `errnos.h` is generated from the preprocessed `<errno.h>` with awk.
    "awk"
    ## The source patch rewrites the Perl shebangs.
    "sed"
    ## `pod2man` writes the Perl commands' manual pages.
    "perl >=5.32"

  config:
    discard

  executable sponge:
    discard

  executable ts:
    discard

  executable vipe:
    discard

  executable chronic:
    discard

  executable ifne:
    discard

  executable pee:
    discard

  build:
    setCurrentOwningPackageOverride("moreutilsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MoreutilsMakeVars,
        skipConfigure = true,
        srcPatches = @MoreutilsSourcePatches)
      for name in ["sponge", "ts", "vipe", "chronic", "ifne", "pee"]:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## vidir, vipe, ts, combine, zrun and chronic are Perl scripts.
    "perl >=5.32"
