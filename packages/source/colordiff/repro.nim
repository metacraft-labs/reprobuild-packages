## colordiff built from the upstream 1.0.22 release tarball.
##
## colordiff is a Perl wrapper around `diff` that colours its output; `cdiff`
## is a small shell front end that pages colordiff's output through
## `less -R`. The build installs both scripts, their manual pages and the
## default `/etc/colordiffrc`.
##
## ## Source and digest
##
## The release tarball from colordiff.org. Upstream publishes no checksum,
## only a detached OpenPGP signature (`.sig`), so the SHA-256 below was
## computed over bytes downloaded for this recipe; that download's signature
## verifies under the maintainer's key.
##
## Build status: built in the cloud sandbox (V2): `repro build
## --tool-provisioning=path`, then a smoke run of the installed commands.
##
## ## Build shape
##
## The release tarball, not the git tag Nixpkgs fetches: the tarball ships the
## generated `colordiff.1` and `cdiff.1`, so no `xmlto`, DocBook or `w3m`
## is needed (Nixpkgs builds them because the git tree lacks them).
##
## The Makefile has no build step. Its first target is `doc`, which
## regenerates the documentation with `xmlto`; the source patches below add a
## no-op default goal, so the build action does nothing and `make install`
## copies the shipped files. They also drop the Makefile's
## `TMPDIR=colordiff-<version>` assignment (only its `dist` target uses it),
## as Nixpkgs does: make would otherwise export it as the temporary directory
## of every command the install runs.
##
## The script's `#!/usr/bin/perl` becomes `#!/usr/bin/env perl`, so it runs
## with the `perl` on `PATH` wherever that is installed. `diff` is found on
## `PATH` at run time (Nixpkgs substitutes an absolute store path instead).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ColordiffVersion* = "1.0.22"
  ColordiffSourceUrl* =
    "https://www.colordiff.org/colordiff-" & ColordiffVersion & ".tar.gz"
  ColordiffSourceSha256* =
    "f96f73c54521c53f14dc164d5a3920c9ca21a0e5f8e9613f43812a98af3e22af"
  ColordiffSourceRepository* = "https://github.com/daveewart/colordiff"
  ColordiffMakeVars* = [
    "INSTALL_DIR=/usr/bin",
    "MAN_DIR=/usr/share/man/man1",
    "ETC_DIR=/etc",
  ]
  ColordiffSourcePatches* = [
    "sed -i -e '/^TMPDIR=/d' ./src/Makefile",
    "printf '\\n.PHONY: repro-no-doc\\nrepro-no-doc:\\n\\t@:\\n" &
      ".DEFAULT_GOAL := repro-no-doc\\n' >> ./src/Makefile",
    "sed -i -e '1s|^#!/usr/bin/perl|#!/usr/bin/env perl|' ./src/colordiff.pl",
  ]
  ColordiffNativeBuildDeps* = [
    "make",
    "sed",
  ]
  ColordiffRuntimeDeps* = [
    "perl >=5.32",
    "diff",
  ]

package colordiffSource:
  versions:
    "1.0.22":
      sourceRevision = "v" & ColordiffVersion
      sourceUrl = ColordiffSourceUrl
      sourceRepository = ColordiffSourceRepository

  fetch:
    url: ColordiffSourceUrl
    sha256: ColordiffSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The install target writes the script through `sed`, and the source
    ## patches edit the Makefile and the shebang with it.
    "sed"

  config:
    discard

  executable colordiff:
    ## `colordiff`, the Perl wrapper; `cdiff` is installed beside it.
    discard

  build:
    setCurrentOwningPackageOverride("colordiffSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @ColordiffMakeVars,
        skipConfigure = true,
        srcPatches = @ColordiffSourcePatches)
      discard pkg.executable("colordiff")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The script is Perl (core modules only) and runs `diff` from `PATH`.
    "perl >=5.32"
    "diff"
