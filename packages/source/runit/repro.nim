## runit built from its upstream release tarball.
##
## runit is an init scheme with service supervision. `runit` and
## `runit-init` run the three stages, `runsvdir` and `runsv` supervise
## services, `sv` controls them, `svlogd` logs them, `chpst` changes a
## process's state, `runsvchdir` switches runlevels and `utmpset` edits
## utmp records.
##
## Digest: the SHA-256 that upstream lists in its PGP-signed
## `https://smarden.org/runit/sha256sum.asc`. Debian's `runit_2.3.1-6.dsc`
## and nixpkgs pin the same value.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`,
## then `runsv` supervising a test service, checked with `sv status` and
## `sv -v down`.
##
## The tarball holds `admin/runit-2.3.1/{doc,etc,man,package,src}`, so the
## fetch strips two components. Upstream builds with `package/install`,
## which also links the result into `/package` and `/command`. This recipe
## drives `src/Makefile` directly through a small top-level Makefile, as
## nixpkgs and the distributions do.
##
## Prior art. nixpkgs (`pkgs/by-name/ru/runit/package.nix`) points `RUNIT`
## in `src/runit.h` at its own `bin/runit`, drops `-static` unless its
## `static` option is set (default off), and copies the programs in
## `package/commands` to `bin` and the man pages to `share/man/man8`.
## Spack has no runit package. This recipe:
##
##   * installs the nine programs to `/usr/bin` and sets `RUNIT` to
##     `/usr/bin/runit`, as Void does. Upstream's `/sbin/runit` would not
##     exist under that layout, and `runit-init` execs that path.
##   * mirrors nixpkgs' `static` option as `staticInit`, default off. When
##     it is off, `-static` is removed from the `runit` and `runit-init`
##     link lines, as nixpkgs and Debian do. Upstream links both statically;
##     turning the option on keeps that and needs a static libc on the build
##     machine. (`static` itself is a Nim keyword.)
##   * keeps upstream's `conf-cc` (`gcc -O2 -Wall`) and `conf-ld`
##     (`gcc -s`). nixpkgs rewrites both to use its own `cc` wrapper.
##   * skips nixpkgs' `fix-ar-ranlib` patch, which exists for nixpkgs'
##     cross-compilation, and its removal of `./chkshsgr` from the
##     Makefile, which 2.3.1 no longer has.
##
## runit ships no systemd unit; it is itself the service manager.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RunitVersion* = "2.3.1"
  RunitSourceRevision* = "v" & RunitVersion
  RunitSourceUrl* =
    "https://smarden.org/runit/runit-" & RunitVersion & ".tar.gz"
  RunitSourceHash* =
    "634f23c8c4d1d440043be0fe928ddf904626289e97bfe7c5826e93aaf2cc6fe9"
  RunitSourceRepository* = "https://github.com/g-pape/runit"
  RunitCommands* = [
    "chpst",
    "runit",
    "runit-init",
    "runsv",
    "runsvchdir",
    "runsvdir",
    "sv",
    "svlogd",
    "utmpset",
  ]
  RunitBinDir* = "/usr/bin"
  RunitInstallTarget* = "repro_install"
  RunitNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]

const RunitStaticInitConfigKey* = "package.runitSource.staticInit"
  ## The key of the ``staticInit`` configurable the ``config:`` block below
  ## declares.

proc staticInitRequested*(): bool =
  ## Whether this build links ``runit`` and ``runit-init`` statically: the
  ## ``staticInit`` configurable, ``false`` unless overridden. Read through
  ## the key-only reader, so a misspelt key fails instead of quietly
  ## answering with a default.
  readConfigurable[bool](RunitStaticInitConfigKey)

proc runitSourcePatches*(staticInit: bool): seq[string] =
  ## The commands that prepare the extracted tree, run from the recipe root
  ## before the build tree is copied from it. Each one is idempotent.
  result = @[
    "sed -i 's|^#define RUNIT .*|#define RUNIT \"" & RunitBinDir &
      "/runit\"|' ./src/src/runit.h",
  ]
  if not staticInit:
    result.add("sed -i 's,-static,,g' ./src/src/Makefile")
  ## A top-level Makefile: build in `src/`, then install the programs named
  ## in `package/commands` and the man pages.
  result.add("printf '" &
    "all:\\n\\t$(MAKE) -C src\\n\\n" &
    ".PHONY: all " & RunitInstallTarget & "\\n" &
    RunitInstallTarget & ": all\\n" &
    "\\tmkdir -p $(DESTDIR)" & RunitBinDir &
      " $(DESTDIR)/usr/share/man/man8\\n" &
    "\\tcd src && install -m 0755 $$(cat ../package/commands) $(DESTDIR)" &
      RunitBinDir & "/\\n" &
    "\\tinstall -m 0644 man/*.8 $(DESTDIR)/usr/share/man/man8/\\n" &
    "' > ./src/Makefile")

package runitSource:
  versions:
    "2.3.1":
      sourceRevision = RunitSourceRevision
      sourceUrl = RunitSourceUrl
      sourceRepository = RunitSourceRepository

  fetch:
    url: RunitSourceUrl
    sha256: RunitSourceHash
    extractStrip: 2

  nativeBuildDeps:
    ## `src/Makefile` generates its `compile`, `load` and `makelib` scripts
    ## from `conf-cc` and `conf-ld`, which name gcc.
    "make"
    "gcc >=11"

  config:
    ## Link ``runit`` and ``runit-init`` statically, as upstream does.
    ## Mirrors nixpkgs' ``static`` option and its default, off.
    staticInit: bool = false

  executable chpst:
    discard

  executable runit:
    ## Stage 1-3 driver, PID 1.
    discard

  executable `runit-init`:
    ## Execs `/usr/bin/runit` as PID 1, or tells a running runit to halt or
    ## reboot.
    discard

  executable runsv:
    discard

  executable runsvchdir:
    discard

  executable runsvdir:
    discard

  executable sv:
    discard

  executable svlogd:
    discard

  executable utmpset:
    discard

  build:
    setCurrentOwningPackageOverride("runitSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        installTarget = RunitInstallTarget,
        srcPatches = runitSourcePatches(staticInitRequested()))
      for command in RunitCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
