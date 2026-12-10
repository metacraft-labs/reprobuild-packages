## libtracefs built from its upstream tagged source.
##
## libtracefs is the library interface to the kernel's tracefs file system:
## enabling events, reading the ring buffer, creating kprobes, synthetic and
## histogram events. trace-cmd and kernelshark link it, on top of
## libtraceevent.
##
## Source: libtracefs 1.8.4, tagged 2026-10-21 (commit 85030efc). Upstream
## publishes no release tarballs or checksums, only tags; the fetch pins the
## git.kernel.org cgit snapshot of the tag. The SHA-256 was computed from
## bytes downloaded for this recipe; two downloads agreed, and the unpacked
## tree's NAR hash equals the one Nixpkgs pins for 1.8.4 (Nixpkgs fetches
## the `libtracefs-libtracefs-1.8.4.tar.gz` spelling of the same snapshot,
## whose contents are identical).
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the catalog's libtraceevent built from source;
## `pkg-config --modversion libtracefs` reports 1.8.4 and a program calling
## `tracefs_tracing_dir` links and runs. Digest and archive contents
## checked, recipe contract tests pass.
##
## Build: the plain upstream Makefile. It finds libtraceevent (>= 1.8) only
## through pkg-config and stops if it is missing. The tarball ships the
## generated `sqlhist` parser and lexer, so neither flex nor bison is
## needed; the Makefile build installs the library, `include/tracefs/` and
## `libtracefs.pc`, and does not build the `sqlhist` sample. Nixpkgs uses
## the also-shipped meson build, which regenerates the parser (flex, bison),
## builds docs (asciidoc, xmlto) and installs the headers under a different
## directory (`include/libtracefs/`); the Makefile's layout is the one
## trace-cmd's own Makefile build expects. Spack has no libtracefs package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibtracefsVersion* = "1.8.4"
  LibtracefsSourceUrl* =
    "https://git.kernel.org/pub/scm/libs/libtrace/libtracefs.git/" &
      "snapshot/libtracefs-" & LibtracefsVersion & ".tar.gz"
  LibtracefsSourceHash* =
    "75187bad93e622c94c4a691173e45f08948d38b9a28e9b855b54a3e956d289a6"
  LibtracefsSourceRepository* =
    "https://git.kernel.org/pub/scm/libs/libtrace/libtracefs.git"
  LibtracefsBashCompletionConfigKey* =
    "package.libtracefsSource.bashCompletion"
  LibtracefsVsockConfigKey* = "package.libtracefsSource.vsock"
  LibtracefsMakeVars* = [
    "prefix=/usr",
    "libdir_relative=lib",
    "pkgconfig_dir=/usr/lib/pkgconfig",
    "V=1",
  ]
  LibtracefsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "binutils >=2.39",
    "pkg-config",
    "linux-headers >=4.19",
    "sed",
    "grep",
    "find",
  ]
  LibtracefsBuildDeps* = [
    "libtraceevent >=1.8",
  ]

proc libtracefsMakeVars*(vsock: bool = true): seq[string] =
  ## The make command-line assignments. Upstream turns VSOCK support on
  ## when `linux/vm_sockets.h` is present; `NO_VSOCK=1` turns it off.
  result = @LibtracefsMakeVars
  if not vsock:
    result.add("NO_VSOCK=1")

proc libtracefsInstallTarget*(bashCompletion: bool = true): string =
  ## `install` adds the `tracefs_sql.bash` completion to `install_libs`.
  if bashCompletion: "install" else: "install_libs"

proc libtracefsBashCompletionRequested*(): bool =
  readConfigurable[bool](LibtracefsBashCompletionConfigKey)

proc libtracefsVsockRequested*(): bool =
  readConfigurable[bool](LibtracefsVsockConfigKey)

package libtracefsSource:
  versions:
    "1.8.4":
      sourceRevision = "libtracefs-" & LibtracefsVersion
      sourceUrl = LibtracefsSourceUrl
      sourceRepository = LibtracefsSourceRepository

  fetch:
    url: LibtracefsSourceUrl
    sha256: LibtracefsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The static library step runs `ar`.
    "binutils >=2.39"
    ## The Makefile reads libtraceevent's flags and version through
    ## pkg-config.
    "pkg-config"
    ## `linux/vm_sockets.h` and `linux/perf_event.h` switch on the VSOCK
    ## and perf ring-buffer support.
    "linux-headers >=4.19"
    ## The Makefile's version, `.pc` generation and install steps.
    "sed"
    "grep"
    "find"

  buildDeps:
    "libtraceevent >=1.8"

  config:
    ## Install `share/bash-completion/completions/tracefs_sql.bash`, as
    ## upstream's `install` does.
    bashCompletion: bool = true
    ## Build the VSOCK transport (guest tracing over virtio-vsock), as
    ## upstream does when the header is present.
    vsock: bool = true

  library libTracefs:
    ## `libtracefs.so.1`, `include/tracefs/tracefs.h` and `libtracefs.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libtracefsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = libtracefsMakeVars(libtracefsVsockRequested()),
        installTarget = libtracefsInstallTarget(
          libtracefsBashCompletionRequested()))
      discard pkg.library("libTracefs")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libtraceevent >=1.8"
