## libbpf built from its upstream tagged source.
##
## libbpf loads and manages eBPF programs and maps: BTF/CO-RE relocation,
## skeletons, ring buffers. bpftool, bpftrace, systemd, iproute2's BPF
## loader and perf's BPF features link it.
##
## Source: libbpf 1.8.0, tagged 2026-10-02 (commit 85c0d575). Upstream
## publishes tags but no release assets or checksums, so the fetch pins the
## GitHub tag archive. Its SHA-256 is the one Debian records for the
## unmodified `libbpf_1.8.0.orig.tar.gz` in `libbpf_1.8.0-1.dsc` (Debian's
## watch file downloads that archive from the GitHub tags). The same digest
## was reproduced here from the v1.8.0 tag with
## `git archive --prefix=libbpf-1.8.0/` and `gzip -cn`, the way GitHub
## produces its archives; the GitHub archive itself could not be downloaded
## from the sandbox.
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the catalog's elfutils, zlib and linux-headers built from source.
## The GitHub archive is unreachable from the sandbox, so that build fetched
## the byte-identical Debian orig tarball (same SHA-256) through a local
## `file://` URL; the pinned URL is unchanged. `pkg-config --modversion
## libbpf` reports 1.8.0 and a program calling `libbpf_version_string`
## links and runs. Digest and archive contents checked, recipe contract
## tests pass.
##
## Build: upstream's Makefile lives in `src/` and reads headers from
## `../include`, so a two-target `Makefile` written at the archive root
## (which has none) forwards the build and install to it; the make
## command-line assignments reach the sub-make through MAKEFLAGS. `LIBDIR` is set explicitly (the Makefile
## otherwise picks `lib64` on 64-bit hosts) and is written into
## `libbpf.pc`. libelf and zlib are found through pkg-config.
##
## Prior art: Nixpkgs `pkgs/by-name/li/libbpf/package.nix` (`make -C src
## PREFIX=...`, elfutils and zlib, both static and shared library, and all
## of `include/uapi/linux/*.h` copied into the output). Spack has no libbpf
## package. The UAPI headers are offered here as the `uapiHeaders`
## configurable, off by default as in upstream's `install`, because they
## overwrite `linux/bpf.h`, `linux/bpf_common.h` and `linux/btf.h` from the
## kernel headers in a merged prefix; on, it runs upstream's
## `install_uapi_headers` (those three headers) rather than Nixpkgs' copy of
## all thirteen.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibbpfVersion* = "1.8.0"
  LibbpfSourceUrl* =
    "https://github.com/libbpf/libbpf/archive/refs/tags/v" &
      LibbpfVersion & ".tar.gz"
  LibbpfSourceHash* =
    "b7a1e685f90f6a63ead0dd85d053694b222975da8d09c1a966041cff6f0055ff"
  LibbpfSourceRepository* = "https://github.com/libbpf/libbpf"
  LibbpfUapiHeadersConfigKey* = "package.libbpfSource.uapiHeaders"
  LibbpfMakeVars* = [
    "PREFIX=/usr",
    "LIBDIR=/usr/lib",
    "V=1",
  ]
  LibbpfNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "linux-headers >=4.19",
    "sed",
    "grep",
  ]
  LibbpfBuildDeps* = [
    "elfutils",
    "zlib >=1.2",
  ]

proc libbpfForwardingMakefile*(uapiHeaders: bool = false): string =
  ## The shell command that writes the root `Makefile` forwarding
  ## `all` and `install` to upstream's `src/Makefile`.
  let installTargets =
    if uapiHeaders: "install install_uapi_headers" else: "install"
  "printf '.PHONY: all install\\nall:\\n\\t$(MAKE) -C src\\n" &
    "install:\\n\\t$(MAKE) -C src " & installTargets & "\\n' > " &
    "./src/Makefile"

proc libbpfUapiHeadersRequested*(): bool =
  readConfigurable[bool](LibbpfUapiHeadersConfigKey)

package libbpfSource:
  versions:
    "1.8.0":
      sourceRevision = "v" & LibbpfVersion
      sourceUrl = LibbpfSourceUrl
      sourceRepository = LibbpfSourceRepository

  fetch:
    url: LibbpfSourceUrl
    sha256: LibbpfSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `pkg-config --cflags --libs libelf zlib`.
    "pkg-config"
    ## The bundled `include/uapi` covers the BPF UAPI only; the rest of
    ## `<linux/*.h>` comes from the kernel headers.
    "linux-headers >=4.19"
    ## The Makefile generates `libbpf.pc` with sed and checks its version
    ## against `libbpf.map` with grep.
    "sed"
    "grep"

  buildDeps:
    ## libelf, through `libelf.pc`, which elfutils installs.
    "elfutils"
    "zlib >=1.2"

  config:
    ## Also install upstream's copies of `linux/bpf.h`, `linux/bpf_common.h`
    ## and `linux/btf.h` (`install_uapi_headers`).
    uapiHeaders: bool = false

  library libBpf:
    ## `libbpf.so.1`, `libbpf.a`, `include/bpf/` and `libbpf.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libbpfSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = @LibbpfMakeVars,
        srcPatches = @[libbpfForwardingMakefile(
          libbpfUapiHeadersRequested())])
      discard pkg.library("libBpf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "elfutils"
    "zlib >=1.2"
