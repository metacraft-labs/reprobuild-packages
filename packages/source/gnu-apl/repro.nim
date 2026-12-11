## GNU APL, the GNU interpreter for APL as ISO 13751 describes it, built
## from the upstream release source distribution.
##
## Release: GNU APL 2.0 (announced 2026-03-16; the tarball was re-uploaded
## and signed again on 2026-06-24), the latest release.
## Digest: upstream publishes no checksum. The SHA-256 was computed over the
## bytes downloaded from `GnuAplSourceUrl` on 2026-12-10, which verify
## against upstream's detached signature (`apl-2.0.tar.gz.sig`, key 3EB2 E2EC
## CB2F 040A 26CB 7F21 92B6 8B71 531B 6686) with the GNU keyring.
## Build: built in the cloud sandbox (V2): a path-mode `repro build` on
## Linux x86_64 with GCC 15.2 and glibc 2.42. `apl --version` reports 2.0
## with the build date 1970-01-01, `apl` evaluates `+/⍳100` to 5050, and
## it links no curses or terminfo library.
##
## Prior art: Nixpkgs `pkgs/by-name/gn/gnuapl/package.nix` (1.9) builds with
## the default `configure` against readline, gettext and ncurses. Spack has
## no GNU APL package. The recipe follows Nixpkgs' build and differs in these
## ways:
##
## - It declares none of those libraries. `configure` in 2.0 does not look
##   for readline or gettext, and `apl` calls no curses or terminfo function:
##   `configure` only links `-ltinfo` and `-lncurses` when it finds them. The
##   recipe turns those probes off, so `apl` links the same libraries on
##   every build machine.
## - It turns the optional libraries off (SQLite, PostgreSQL, PCRE2, GTK 3,
##   X11, FFTW, libpng and GSL), so the `⎕SQL`, `⎕RE`, `⎕GTK`, `⎕PLOT`,
##   `⎕FFT` and `⎕GSL` system functions are unavailable. In the Nixpkgs
##   build none of these libraries is present either.
## - It passes `--disable-static`, which leaves out the static copies of the
##   helper libraries under `lib/apl`.
## - It makes the build date reproducible (see below).
##
## Build date: `configure` records when and where it ran, and `apl
## --version` prints it. With `SOURCE_DATE_EPOCH` set it is meant to record
## that date instead, but in 2.0 the assignment has a stray space and `date
## -d` lacks the `@` epoch prefix, so the current time is recorded anyway.
## The recipe repairs both lines in the shipped `configure` before running
## it and sets `SOURCE_DATE_EPOCH=0`, as the openssl recipe does: the build
## date reads 1970-01-01 and the build machine is recorded as `none`.
##
## The tarball ships the maintainer's `config.h` and a placeholder
## `Makefile`, so the build runs in the source tree, where `configure`
## replaces both.
##
## Not applied: Debian's fix for a crash in `⌹` with a `⎕CT` axis (upstream
## SVN after 2.0).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GnuAplVersion* = "2.0"
  GnuAplSourceUrl* = "https://ftp.gnu.org/gnu/apl/apl-2.0.tar.gz"
  GnuAplSourceSha256* =
    "24bbb744fce47e62837234a053bdeecee51b9ea61c82c79f7cc191bc6a54c0a1"
  GnuAplSourceRepository* = "https://svn.savannah.gnu.org/svn/apl/trunk"
  GnuAplConfigureOptions* = [
    "--disable-static",
    # Optional libraries with a `configure` switch.
    "--without-sqlite3",
    "--without-postgresql",
    "--without-pcre",
    "--without-gtk3",
    "--without-x",
    # Optional libraries without one: answer their probes.
    "ac_cv_header_fftw3_h=no",
    "ac_cv_header_png_h=no",
    "ac_cv_lib_gslcblas_cblas_cgemv=no",
    # Terminal libraries `apl` would link without using.
    "ac_cv_lib_tinfo_tparm=no",
    "ac_cv_lib_curses_setupterm=no",
    "ac_cv_lib_ncurses_setupterm=no",
  ]
  GnuAplBuildDatePatch* =
    "sed -i -e 's/apl_BUILD_DATE=  *\\$(/apl_BUILD_DATE=$(/' " &
    "-e 's/-d \"\\$SOURCE_DATE_EPOCH\"/-d \"@$SOURCE_DATE_EPOCH\"/' " &
    "src/configure && " &
    "grep -q 'apl_BUILD_DATE=\\$($' src/configure && " &
    "grep -q -- '-d \"@\\$SOURCE_DATE_EPOCH\"' src/configure"
    ## Repairs the `SOURCE_DATE_EPOCH` branch of the shipped `configure`,
    ## and fails when the text it repairs is not there.
  GnuAplEnv* = [("SOURCE_DATE_EPOCH", "0")]

package gnuAplSource:
  versions:
    "2.0":
      sourceRevision = GnuAplVersion
      sourceUrl = GnuAplSourceUrl
      sourceRepository = GnuAplSourceRepository

  fetch:
    url: GnuAplSourceUrl
    sha256: GnuAplSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C++ compiler and the build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # The source patch, the Autoconf `configure` and libtool.
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    "find"
    "head"
    "touch"
    "ln"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  executable apl:
    discard

  build:
    setCurrentOwningPackageOverride("gnuAplSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = @GnuAplConfigureOptions,
        srcPatches = @[GnuAplBuildDatePatch],
        extraEnv = @GnuAplEnv)
      discard pkg.executable("apl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `apl` links only the C and C++ runtime libraries.
    discard
