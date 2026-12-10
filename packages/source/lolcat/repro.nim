## lolcat, jaseg's C implementation, built from its upstream release.
##
## lolcat copies its input or files to standard output in rainbow colours
## (`-f` keeps the colours when the output is not a terminal). This is the
## C program from github.com/jaseg/lolcat, not the Ruby gem Nixpkgs and
## Debian package under the same name; it also installs `censor`, which
## blanks out text. It links only the C library and libm.
##
## ## Source and digest
##
## 1.5 is upstream's newest release. Upstream tags releases on GitHub and
## attaches no release assets, so the source is the tag archive
## (`https://github.com/jaseg/lolcat/archive/v1.5.tar.gz`). GitHub's archive
## endpoint did not answer the sandbox this recipe was written in, so the
## fetch pins Fedora's lookaside copy of that archive, whose URL is addressed
## by the archive's SHA-512. Upstream publishes no checksum: the SHA-256
## below was computed over the bytes downloaded from that URL when this
## recipe was written (2026-12-10, 1,708,165 bytes). The same bytes, with
## the SHA-512 in Fedora's `sources` file, are on Void Linux's source mirror
## (`sources.voidlinux.org/lolcat-c-1.5/v1.5.tar.gz`), which took its copy
## from GitHub independently.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Build
##
## A plain Makefile with no configure step, built as Fedora builds it
## (Nixpkgs has no package for this implementation, Spack none at all).
## `CC` names the compiler, since the Makefile's `CC ?= gcc` never applies
## (make defines `CC`); the upstream `CFLAGS` stay as they are. The
## Makefile's `install` target treats `DESTDIR` as the bin directory
## itself, so its two install lines are rewritten to install under
## `$(DESTDIR)/usr/bin`, which is what Fedora's Makefile patch achieves with
## a pre-created directory. `xterm256lut.h` ships pre-generated, so the
## Python generator never runs.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LolcatVersion* = "1.5"
  LolcatArchiveSha512* =
    "5959c4a5d485a5e956985f5d1dea4bd42442ed29b0d5631c07033b526312b8d4" &
      "1160155542ae89b61d1ffc65292c2e6e8d89545b9ac4b8ebe11842151e03410b"
  LolcatSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/lolcat/lolcat-" & LolcatVersion &
      ".tar.gz/sha512/" & LolcatArchiveSha512 & "/lolcat-" & LolcatVersion &
      ".tar.gz"
  LolcatSourceHash* =
    "2af79bed90e0bda52ae500d16e7e7022037fad10c487c317e7f0ff17ec4b14f5"
  LolcatSourceRepository* = "https://github.com/jaseg/lolcat"
  LolcatMakeVars* = [
    "CC=gcc",
  ]
  LolcatInstallFix* =
    "sed -i" &
      " -e 's|install lolcat $(DESTDIR)/lolcat|" &
      "install -D -m 0755 lolcat $(DESTDIR)/usr/bin/lolcat|'" &
      " -e 's|install censor $(DESTDIR)/censor|" &
      "install -D -m 0755 censor $(DESTDIR)/usr/bin/censor|'" &
      " ./src/Makefile"
  LolcatNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
  ]
  LolcatExecutables* = [
    "lolcat",
    "censor",
  ]

package lolcatSource:
  versions:
    "1.5":
      sourceRevision = "v" & LolcatVersion
      sourceUrl = LolcatSourceUrl
      sourceRepository = LolcatSourceRepository

  fetch:
    url: LolcatSourceUrl
    sha256: LolcatSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Rewrites the Makefile's install lines.
    "sed"

  config:
    discard

  executable lolcat:
    discard
  executable censor:
    discard

  build:
    setCurrentOwningPackageOverride("lolcatSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LolcatMakeVars,
        skipConfigure = true,
        srcPatches = @[LolcatInstallFix])
      for name in LolcatExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
