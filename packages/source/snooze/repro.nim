## snooze built from its upstream release tarball.
##
## snooze waits until a time that matches a cron-like specification and
## then runs a command. It is a small cron replacement for use under a
## process supervisor.
##
## Digest: computed from the downloaded bytes. Upstream publishes no
## checksum and no signature for 0.6. The release tarball is byte-identical
## to the GitHub tag archive: Void's checksum for that archive is the same
## SHA-256, and Alpine's SHA-512 matches the same bytes.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`,
## then `snooze -n` from the staged tree.
##
## Prior art. nixpkgs (`pkgs/by-name/sn/snooze/package.nix`) runs the plain
## Makefile with `DESTDIR=$(out) PREFIX=/`; Spack has no snooze package.
## This recipe runs the same Makefile with `PREFIX=/usr`, the catalog's
## prefix, and keeps upstream's `CFLAGS`, as nixpkgs does. Upstream ships
## runit service directories (`sv/`) and no systemd unit, so the recipe
## installs only the program and its man page.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SnoozeVersion* = "0.6"
  SnoozeSourceRevision* = "v" & SnoozeVersion
  SnoozeSourceUrl* =
    "https://leahneukirchen.org/releases/snooze-" & SnoozeVersion & ".tar.gz"
  SnoozeSourceHash* =
    "3a4a2f3f00d42e30647d9af79c8e417990ced6c3f0565474b1ca717938b1e2ab"
  SnoozeSourceRepository* = "https://github.com/leahneukirchen/snooze"
  SnoozeMakeVars* = [
    "PREFIX=/usr",
  ]
  SnoozeNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]

package snoozeSource:
  versions:
    "0.6":
      sourceRevision = SnoozeSourceRevision
      sourceUrl = SnoozeSourceUrl
      sourceRepository = SnoozeSourceRepository

  fetch:
    url: SnoozeSourceUrl
    sha256: SnoozeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    discard

  executable snooze:
    ## `/usr/bin/snooze`. `snooze -n` prints the next five matching times
    ## and exits without running anything.
    discard

  build:
    setCurrentOwningPackageOverride("snoozeSource")
    try:
      ## A plain Makefile with no configure step: `PREFIX` goes to both the
      ## build and the `install` target, and the constructor adds `DESTDIR`.
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @SnoozeMakeVars,
        skipConfigure = true)
      discard pkg.executable("snooze")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
