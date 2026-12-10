## recode built from the upstream 3.7.17 release.
##
## recode converts text between character sets and surface encodings. It
## ships the `recode` program and `librecode`, the shared library
## fortune-mod links against to print fortunes in the locale's charset.
##
## ## Source and digest
##
## The tarball is the release asset upstream uploads to GitHub. Upstream
## publishes no checksum or signature for it, so the SHA-256 below is of
## bytes downloaded from that URL for this recipe. Nixpkgs pins the same
## digest for the same URL.
##
## Built in the cloud sandbox (V2).
##
## ## Build
##
## A generated autotools tree, configured with `--disable-static` as Nixpkgs
## does for every autotools package. The release ships the generated
## lexers, `configure` and the Info manual, so neither flex nor texinfo is
## a build dependency. Two build steps need tools anyway:
##
## * `src/iconvdecl.h` is never shipped; `python3 tables.py -i` writes it
##   from the output of `iconv -l`. Without an `iconv` program the table is
##   silently empty and recode loses every iconv-backed charset, so the C
##   library's `iconv` program (the catalog's `iconv`, glibc's on Linux) is a
##   native build dependency. recode links the C library's iconv(3), so the
##   list matches what it can open. Nixpkgs lists `libiconv` instead, which
##   on glibc is a header-only package (`libcIconv`) with no `iconv`
##   program. Configure also refuses to run without Python 3.8 or later.
## * `recode.1` is rebuilt by `build-aux/x-to-1`, which needs Perl. With
##   help2man missing it keeps the shipped page.
##
## `AM_UPDATE_INFO_DIR=no` stops `make install` from writing an Info `dir`
## index into the staged tree. The Python bindings (Cython) are built only
## by `make check`, which this recipe does not run, so they stay off; there
## is no configure switch for them.
##
## Prior art: Nixpkgs `pkgs/by-name/re/recode/package.nix`, whose inputs are
## python3, perl, flex, texinfo, libiconv and libintl (part of glibc here);
## `iconv` replaces its `libiconv`, as explained above.
## Spack does not package recode. Neither exposes a build option.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RecodeVersion* = "3.7.17"
  RecodeTag* = "v" & RecodeVersion
  RecodeRepository* = "https://github.com/rrthomas/recode"
  RecodeSourceUrl* =
    RecodeRepository & "/releases/download/" & RecodeTag & "/recode-" &
      RecodeVersion & ".tar.gz"
  RecodeSourceSha256* =
    "1b0aebe7283b79ff46bc0a06ee21faf65b4d0b304632cbc855721c25583d8ea3"
  RecodeConfigureOptions* = ["--disable-static"]
  RecodeNativeBuildDeps* = [
    "gcc >=11",
    "make >=4.3",
    "python3 >=3.8",
    "perl",
    "iconv",
    "awk",
    "cmp",
    "diff",
  ]

package recodeSource:
  versions:
    "3.7.17":
      sourceRevision = RecodeTag
      sourceUrl = RecodeSourceUrl
      sourceRepository = RecodeRepository

  fetch:
    url: RecodeSourceUrl
    sha256: RecodeSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make >=4.3"
    ## Configure requires Python 3.8; `tables.py` generates the charset
    ## tables during the build.
    "python3 >=3.8"
    ## `build-aux/x-to-1` regenerates the `recode.1` man page.
    "perl"
    ## The C library's `iconv` program: `tables.py -i` lists its charsets
    ## into `src/iconvdecl.h`.
    "iconv"
    ## `configure` and `config.status` run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"

  config:
    discard

  executable recode:
    discard

  library librecode:
    kind shared

  build:
    setCurrentOwningPackageOverride("recodeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @RecodeConfigureOptions,
        extraEnv = @[("AM_UPDATE_INFO_DIR", "no")])
      discard pkg.executable("recode")
      discard pkg.library("librecode")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
