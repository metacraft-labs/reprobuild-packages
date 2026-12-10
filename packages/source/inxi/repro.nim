## inxi installed from its upstream release tag.
##
## inxi is the command-line system information report that support forums
## ask for: `inxi -Fxz` summarises the system, CPU, graphics, audio,
## network, drives and sensors in one screen. It is a single Perl script.
##
## ## Source and digest
##
## Version 3.3.41-1 (the script reports `3.3.41-00`), upstream's latest
## release tag on Codeberg, where upstream now lives; the GitHub mirror
## stopped at 3.3.31. Upstream publishes no release assets or checksums, so
## the fetch pins Codeberg's archive of the tag. The SHA-256 below was
## computed over that archive as downloaded for this recipe (2026-12-10,
## 719,510 bytes; a second download gave the same digest). nixpkgs fetches
## the same tag from Codeberg, and its NAR hash matches the extracted tree.
##
## Build status: not built with `repro` (no V2 run). The build commands this
## recipe drives were run by hand with the same variables, against the pinned
## source, on Linux x86_64 (2026-12-10): `inxi --version` printed `inxi
## 3.3.41-00 (2026-07-01)` and `inxi -c0 -S` exited 0.
##
## ## Build shape
##
## There is no build system: the package is the `inxi` script and its man
## page `inxi.1`. The recipe writes a two-target Makefile that installs
## both, so the install runs through the same make-based constructor as the
## catalog's other plain-Makefile recipes. The script starts with
## `#!/usr/bin/env perl` and needs only core Perl modules; it runs the
## system tools it finds on `PATH` for each report and skips the ones that
## are missing. nixpkgs wraps it with `ps` and `dig` on `PATH`, and offers
## `withRecommends` (off by default) to add the optional system and display
## programs; here `perl` and `procps` (`ps`, for the desktop and shell
## detection of `-S`) are the declared run-time dependencies, and the
## optional programs are left to the profile that installs inxi.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  InxiVersion* = "3.3.41-1"
  InxiSourceUrl* =
    "https://codeberg.org/smxi/inxi/archive/" & InxiVersion & ".tar.gz"
  InxiSourceHash* =
    "e08d92550a0f10890e722cc7db1e6d6cbde7e9fb47e61a8c6cec51f54a0b63d8"
  InxiSourceRepository* = "https://codeberg.org/smxi/inxi"
  ## The Makefile the recipe writes beside the script: `all` has nothing to
  ## build, `install` places the script and the man page.
  InxiSrcPatches* = [
    "printf 'all:\\n\\ninstall:\\n" &
      "\\tinstall -D -m 0755 inxi $(DESTDIR)/usr/bin/inxi\\n" &
      "\\tinstall -D -m 0644 inxi.1 $(DESTDIR)/usr/share/man/man1/inxi.1\\n" &
      "\\n.PHONY: all install\\n' > ./src/Makefile",
  ]
  InxiNativeBuildDeps* = [
    "make",
  ]
  InxiRuntimeDeps* = [
    "perl",
    "procps",
  ]

package inxiSource:
  versions:
    "3.3.41-1":
      sourceRevision = InxiVersion
      sourceUrl = InxiSourceUrl
      sourceRepository = InxiSourceRepository

  fetch:
    url: InxiSourceUrl
    sha256: InxiSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"

  config:
    discard

  executable inxi:
    ## `usr/bin/inxi`, the Perl script, and its man page.
    discard

  build:
    setCurrentOwningPackageOverride("inxiSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        srcPatches = @InxiSrcPatches)
      discard pkg.executable("inxi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The script itself; core modules only.
    "perl"
    ## `ps`, for the desktop, shell and client detection of `-S`.
    "procps"
