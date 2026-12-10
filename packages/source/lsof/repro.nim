## `lsof` built from the upstream 4.99.7 release source distribution.
##
## Lists the files, sockets and pipes processes have open. Linux-only here:
## each lsof dialect reads its kernel's own structures, and the Linux one
## reads `/proc`.
##
## ## Where the digest comes from
##
## lsof-org publishes no checksum file for its release tarballs, so the
## sha256 below was computed over the bytes downloaded from the release
## URL. nixpkgs builds the same version from the git tag, so its pin is a
## hash of a different archive and cannot be compared with this one.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Prior art, and where this differs
##
## nixpkgs (`pkgs/by-name/ls/lsof/package.nix`) and Spack's builtin `lsof`
## package both drive lsof's legacy `./Configure -n linux` script and
## install just the `lsof` binary; neither exposes a build option, and
## this recipe offers none. This recipe uses the autotools build the
## release tarball also carries, which is what upstream now documents, and
## keeps the same result:
##
## * `--disable-liblsof`: the autotools build would also install a
##   `liblsof` library and its headers, which neither of the others ships.
## * `--without-libtirpc` and `--without-selinux`: both default to
##   "auto", i.e. on whenever the build machine has the library. Neither is
##   a dependency of this recipe, and neither the nixpkgs nor the Spack
##   build links them.
##
## Two reproducibility measures nixpkgs takes by hand are handled here as
## well. `lsof -v` reports the host name, user and `uname -a` of the build
## unless `SOURCE_DATE_EPOCH` is set at configure time, so it is set. And
## the man page is assembled with `soelim` (part of groff), which this
## catalog does not build: `LsofManPageCommand` does the same two
## inclusions instead. nixpkgs drops the dialect notes from the page and
## substitutes the version by hand; this keeps both, as upstream's rule
## does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LsofVersion* = "4.99.7"
  LsofSourceUrl* =
    "https://github.com/lsof-org/lsof/releases/download/" & LsofVersion &
    "/lsof-" & LsofVersion & ".tar.gz"
  LsofSourceSha256* =
    "4a10391aab0b8ce1f539e82a1966693b2a6cf225972a6504ebb7ec4fa71675de"

  LsofConfigureOptions* = [
    "--disable-dependency-tracking",
    "--disable-liblsof",
    "--without-libtirpc",
    "--without-selinux",
  ]

  ## `make all` builds `lsof.man` as `soelim < Lsof.8 > lsof.man`.
  ## `Lsof.8` pulls in two files with `.so` requests: `./version`, which
  ## configure generates in the build directory, and `./00DIALECTS`, which
  ## configure links there from the source tree. This expands those
  ## requests the way `soelim -r` does, after configure and before make,
  ## so make finds `lsof.man` newer than all three inputs and does not run
  ## its rule. A missing or unreadable inclusion fails the build rather
  ## than leaving a hole in the page.
  LsofManPageCommand* =
    "awk '/^\\.so[ \\t]/ { f = $2; " &
    "while ((r = (getline line < f)) > 0) print line; " &
    "if (r < 0) { print \"lsof: cannot read \" f > \"/dev/stderr\"; " &
    "exit 1 } close(f); next } { print }' Lsof.8 > lsof.man.tmp && " &
    "mv lsof.man.tmp lsof.man"

  ## Its presence, not its value, is what configure tests: set, configure
  ## leaves the build host's name, user and `uname -a` out of `lsof -v`.
  LsofSourceDateEpoch* = "0"

package lsofSource:
  versions:
    "4.99.7":
      sourceRevision = LsofVersion
      sourceUrl = LsofSourceUrl
      sourceRepository = "https://github.com/lsof-org/lsof.git"

  fetch:
    url: LsofSourceUrl
    sha256: LsofSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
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
    # Configure probes and generated-file transforms; `awk` also assembles
    # the man page (see `LsofManPageCommand`).
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  executable lsof:
    discard

  build:
    setCurrentOwningPackageOverride("lsofSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LsofConfigureOptions,
        postConfigureCommands = @[LsofManPageCommand],
        extraEnv = @[("SOURCE_DATE_EPOCH", LsofSourceDateEpoch)])
      discard pkg.executable("lsof")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
