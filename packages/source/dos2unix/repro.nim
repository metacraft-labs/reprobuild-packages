## dos2unix built from the upstream 7.5.8 release tarball.
##
## dos2unix converts text files between DOS (CRLF), Mac (CR) and Unix (LF)
## line endings. The build installs `dos2unix` and `unix2dos`, and
## `mac2unix` and `unix2mac` as symlinks to them.
##
## ## Source and digest
##
## The tarball is the one upstream publishes on its home page,
## waterlander.net (the project moved there from waterlan.home.xs4all.nl,
## which no longer answers). SourceForge mirrors the same bytes. Upstream
## publishes no checksum, only a detached OpenPGP signature (`.asc`), so the
## SHA-256 below was computed over bytes downloaded for this recipe; that
## download's signature verifies under upstream's release key.
##
## Build status: built in the cloud sandbox (V2): `repro build
## --tool-provisioning=path`, then a smoke run of the installed commands.
##
## ## Build shape
##
## A plain GNU Makefile with no configure step, driven the way Nixpkgs and
## Spack drive it (`make prefix=...`, then `make install`). The tarball ships
## the generated manual pages, so neither `pod2man` nor `po4a` runs.
##
## Native language support is off (`ENABLE_NLS=` empty; the Makefile tests
## it with `ifdef`). Nixpkgs and Spack build with gettext; here NLS would add
## `msgfmt` to the build and libintl to the runtime for translated messages
## only, and the converters behave the same without them.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Dos2unixVersion* = "7.5.8"
  Dos2unixSourceUrl* =
    "https://waterlander.net/dos2unix/files/dos2unix-" & Dos2unixVersion &
      ".tar.gz"
  Dos2unixSourceSha256* =
    "2f45beb650f3e84c3b8ae7f284d250c270166d0e1bba5a023e1cc64e1f6c4232"
  Dos2unixSourceRepository* = "https://git.code.sf.net/p/dos2unix/dos2unix"
  Dos2unixMakeVars* = [
    "prefix=/usr",
    "CC=gcc",
    "ENABLE_NLS=",
  ]
  Dos2unixNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]

package dos2unixSource:
  versions:
    "7.5.8":
      sourceRevision = "dos2unix-" & Dos2unixVersion
      sourceUrl = Dos2unixSourceUrl
      sourceRepository = Dos2unixSourceRepository

  fetch:
    url: Dos2unixSourceUrl
    sha256: Dos2unixSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    discard

  executable dos2unix:
    ## `dos2unix`; `mac2unix` is installed beside it as a symlink.
    discard

  executable unix2dos:
    ## `unix2dos`; `unix2mac` is installed beside it as a symlink.
    discard

  build:
    setCurrentOwningPackageOverride("dos2unixSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @Dos2unixMakeVars,
        skipConfigure = true)
      discard pkg.executable("dos2unix")
      discard pkg.executable("unix2dos")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
