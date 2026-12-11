## `mblaze` from source: Unix utilities for mail stored in Maildir folders.
##
## mblaze 1.4 (2026-01-17), the release tarball upstream publishes at
## leahneukirchen.org. The build is upstream's `GNUmakefile` alone: there is
## no configure step, so the make variables below are passed on the make
## command line for both the build and the install.
##
## Built from this recipe: a path-mode `repro build` on Linux
## x86_64 on 2026-12-10 with GCC 15.2 and GNU make 4.4.1; the installed
## tools then read a fixture Maildir (`test_mblaze_source.nim`).
##
## ## Source and sha256
##
## The sha256 was computed from bytes downloaded from the URL below on
## 2026-12-10. Upstream publishes no checksum file; it signs the tarball
## instead (`.sig`, signify, key `mblaze.pub` on the same host, and `.asc`,
## OpenPGP). The signify signature verified against that key. The
## tarball is a `git archive` of tag `v1.4`
## (7b039011ef688e030ffe9eebe831d1ac8619072b), and its extracted tree has
## the hash nixpkgs pins for that tag.
##
## ## Build settings
##
## * `PREFIX=/usr`, as nixpkgs passes `PREFIX=$(out)`.
## * `CFLAGS` is upstream's default without `-g`: debug information would
##   record the directory the build ran in. The Makefile still prepends its
##   own warning flags.
## * `museragent` is generated at build time from `git describe` or, when
##   that fails, from the tarball's `VERSION` file, and it appends the build
##   date unless `SOURCE_DATE_EPOCH` is set. The build directory sits inside
##   this catalog's own checkout, so `GIT_DIR` points nowhere and the
##   version comes from `VERSION`; `SOURCE_DATE_EPOCH` keeps the date out.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/mb/mblaze/package.nix` builds the same tarball
## tree with `makeFlags = [ "PREFIX=$(out)" ]` and no patches. It also
## installs the zsh completion and the Ruby scripts from `contrib/`, and
## wraps `mcom` and its aliases with a `PATH` holding coreutils, file, gawk,
## grep and sed. This recipe installs what upstream's `install` target
## installs: the catalog has no Ruby, and the scripts' run-time tools are
## found on the user's `PATH`. nixpkgs exposes no build options for mblaze,
## so there is nothing to mirror as configuration. Spack does not package
## mblaze.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MblazeVersion* = "1.4"
  MblazeSourceUrl* =
    "https://leahneukirchen.org/releases/mblaze-" & MblazeVersion & ".tar.gz"
  MblazeSourceHash* =
    "7bb6f2b3f9e31963e3d38c3f4a0a07ae67190b131712f4f94bf37fb87f98a41b"
  MblazeSourceRevision* = "v" & MblazeVersion
  MblazeSourceRepository* = "https://github.com/leahneukirchen/mblaze"
  MblazeMakeVars* = [
    "PREFIX=/usr",
    "CFLAGS=-O2 -fstack-protector-strong -D_FORTIFY_SOURCE=2",
  ]
  MblazeBuildEnv* = [
    ("SOURCE_DATE_EPOCH", "0"),
    ("GIT_DIR", "/nonexistent"),
  ]
  MblazeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
  ]
  MblazeExecutables* = [
    "mlist", "mpick", "mscan", "mshow", "mhdr", "minc", "mflag", "mseq",
    "mthread", "mdeliver", "mcom", "mmkdir", "museragent",
    "maddr", "magrep", "mdate", "mdirs", "mexport", "mflow", "mgenmid",
    "mmime", "msed", "msort", "mcolor", "mless", "mquote",
    "mbnc", "mfwd", "mrep", "mrefile",
  ]
    ## Every command upstream's `install` target installs, the four
    ## symlinks included.

package mblazeSource:
  versions:
    "1.4":
      sourceRevision = MblazeSourceRevision
      sourceUrl = MblazeSourceUrl
      sourceRepository = MblazeSourceRepository

  fetch:
    url: MblazeSourceUrl
    sha256: MblazeSourceHash
    # The tarball wraps its tree in one `mblaze-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile writes `museragent` through sed.
    "sed"

  buildDeps:
    discard

  config:
    discard

  executable mlist:
    discard

  executable mpick:
    discard

  executable mscan:
    discard

  executable mshow:
    discard

  executable mhdr:
    discard

  executable minc:
    discard

  executable mflag:
    discard

  executable mseq:
    discard

  executable mthread:
    discard

  executable mdeliver:
    discard

  executable mcom:
    ## A shell script; `mbnc`, `mfwd` and `mrep` are symlinks to it.
    discard

  executable mmkdir:
    discard

  executable museragent:
    ## Prints `User-Agent: mblaze/<version>`; no other tool has a version
    ## flag.
    discard

  executable maddr:
    discard

  executable magrep:
    discard

  executable mdate:
    discard

  executable mdirs:
    discard

  executable mexport:
    discard

  executable mflow:
    discard

  executable mgenmid:
    discard

  executable mmime:
    discard

  executable msed:
    discard

  executable msort:
    discard

  executable mcolor:
    discard

  executable mless:
    discard

  executable mquote:
    discard

  executable mbnc:
    ## A symlink to `mcom`, as upstream installs it.
    discard

  executable mfwd:
    ## A symlink to `mcom`, as upstream installs it.
    discard

  executable mrep:
    ## A symlink to `mcom`, as upstream installs it.
    discard

  executable mrefile:
    ## A symlink to `mdeliver`, as upstream installs it.
    discard

  build:
    setCurrentOwningPackageOverride("mblazeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MblazeMakeVars,
        skipConfigure = true,
        extraEnv = @MblazeBuildEnv,
        # Upstream's build file is `GNUmakefile`; there is no `Makefile`.
        configureOutputFiles = @["GNUmakefile"])
      for name in MblazeExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
