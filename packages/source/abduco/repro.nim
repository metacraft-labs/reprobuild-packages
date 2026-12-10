## `abduco` from source: session management for terminal programs
## (martanne/abduco).
##
## abduco runs a program in a session that outlives the terminal it was
## started from: Ctrl-\ detaches, `abduco -a <name>` re-attaches. It is a
## single C file (`abduco.c` includes `client.c`, `server.c` and
## `debug.c`) built by a plain Makefile with no configure step; the build
## settings live in `config.mk` and the defaults in `config.def.h`, which
## the Makefile copies to `config.h`.
##
## ## What the version pins
##
## 0.6, the latest release (tag `v0.6`, commit `e76729a2`). Upstream's
## master has moved on since (a configure script, XDG socket directories)
## without a newer release.
##
## ## Where the digest comes from
##
## Upstream publishes no checksum file. The SHA-256 is of the release
## tarball as downloaded from the project page (2026-12-10). The same bytes
## carry upstream's OpenBSD signify signature (`abduco-0.6.tar.gz.sig`),
## which verifies against the author's signify key (keynum
## `5b0daf782c29dd2f`, published in the vis editor's `CHANGELOG.md`).
## Built in the cloud sandbox (V2): a `--tool-provisioning=path` build
## with GCC 15.2; in a pseudo-terminal a session detached with Ctrl-\,
## stayed listed, and ended when re-attached.
##
## ## How it is built
##
## `make` with `PREFIX=/usr` and `CC=gcc`, then `make install` into the
## staging root. Nothing else is passed on the command line: `config.mk`
## appends its `-std=c99`, feature-test macros, `-DVERSION` and `-lutil`
## to `CFLAGS` and `LDFLAGS` with `+=`, which a command-line `CFLAGS` would
## replace. Upstream's install strips the binary and writes the man page
## through `sed`, so `strip` and `sed` are declared beside the coreutils
## the install runs.
##
## ## Prior art
##
## Spack (`abduco`, a `MakefilePackage`) builds the same release with
## `make PREFIX=<prefix> install`, no patches and no variants; this recipe
## does the same. Spack fetches GitHub's tag archive; this recipe fetches
## the release tarball, which is that tree without `.gitignore` and
## `.travis.yml`.
##
## nixpkgs (`abduco`) builds a 2020 snapshot of master
## (`0.6.0-unstable-2020-04-30`) with three upstream pull requests applied:
## XDG socket directories (#22), the exit status of a dead session (#45)
## and pixel sizes for the child (#62). They are changes made after 0.6,
## for master; #62 does not apply to 0.6. Following Spack, which builds
## the release, none is carried. nixpkgs' `conf` option (a replacement
## `config.def.h`, none by default) is not mirrored: the recipe builds
## upstream's `config.def.h`, which is that option's default. Its
## `install-completion` target exists only on master.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AbducoVersion* = "0.6"
  AbducoSourceUrl* =
    "https://www.brain-dump.org/projects/abduco/abduco-0.6.tar.gz"
  AbducoSourceSha256* =
    "c90909e13fa95770b5afc3b59f311b3d3d2fdfae23f9569fa4f96a3e192a35f4"
  AbducoMakeVars* = ["PREFIX=/usr", "CC=gcc"]

package abducoSource:
  versions:
    "0.6":
      sourceRevision = "v" & AbducoVersion
      sourceUrl = AbducoSourceUrl
      sourceRepository = "https://github.com/martanne/abduco"

  fetch:
    url: AbducoSourceUrl
    sha256: AbducoSourceSha256
    # The tarball wraps its tree in one `abduco-0.6/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # What upstream's `install` target runs besides the compiler.
    "strip"
    "sed"
    "mkdir"
    "cp"
    "chmod"
    "rm"

  config:
    discard

  executable abduco:
    discard

  build:
    setCurrentOwningPackageOverride("abducoSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # No configure step: these become `make` command-line variables.
        configureOptions = @AbducoMakeVars,
        skipConfigure = true,
      )
      discard pkg.executable("abduco")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
