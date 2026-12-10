## libtraceevent built from its upstream tagged source.
##
## libtraceevent parses the binary event records the kernel's ftrace and
## perf ring buffers emit, using the event formats tracefs publishes. perf,
## trace-cmd, kernelshark and libtracefs link it.
##
## Source: libtraceevent 1.9.1, tagged 2026-10-21 (commit 34ee98e3). Upstream
## publishes no release tarballs or checksums, only tags; the fetch pins the
## git.kernel.org cgit snapshot of the tag, which Nixpkgs and Spack also use.
## The SHA-256 was computed from bytes downloaded for this recipe; two
## downloads agreed, and the unpacked tree's NAR hash equals the one Nixpkgs
## pins for 1.9.1.
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`;
## `pkg-config --modversion libtraceevent` reports 1.9.1, the plugins are
## installed, and a program calling `tep_alloc` links and runs. Digest and
## archive contents checked, recipe contract tests pass.
##
## Build: the plain upstream Makefile, as Spack drives it, rather than the
## also-shipped meson build, whose `doc` option defaults on and needs
## asciidoc and xmlto. The default target builds the shared and static
## library, the `.pc` file and the event plugins; no docs. `libdir_relative`
## and `pkgconfig_dir` are passed explicitly: the Makefile otherwise picks
## `lib64` on LP64 hosts and asks the host's pkg-config for its first search
## directory.
##
## Prior art: Spack `libtraceevent/package.py` (MakefilePackage, `prefix=`
## and `pkgconfig_dir=` make arguments, `doc` variant default off) and
## Nixpkgs `pkgs/by-name/li/libtraceevent/package.nix` (meson, docs on).
## The docs are not offered: this catalog carries neither asciidoc nor xmlto.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibtraceeventVersion* = "1.9.1"
  LibtraceeventSourceUrl* =
    "https://git.kernel.org/pub/scm/libs/libtrace/libtraceevent.git/" &
      "snapshot/libtraceevent-" & LibtraceeventVersion & ".tar.gz"
  LibtraceeventSourceHash* =
    "3bc19dd940914260ba591b5276723bf84bb43f82c7c3d4267622bee4d016ea55"
  LibtraceeventSourceRepository* =
    "https://git.kernel.org/pub/scm/libs/libtrace/libtraceevent.git"
  LibtraceeventPluginsConfigKey* = "package.libtraceeventSource.plugins"
  LibtraceeventMakeVars* = [
    "prefix=/usr",
    "libdir_relative=lib",
    "pkgconfig_dir=/usr/lib/pkgconfig",
    "V=1",
  ]
  LibtraceeventNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "binutils >=2.39",
    "pkg-config",
    "sed",
    "awk",
    "grep",
    "find",
  ]

proc libtraceeventInstallTarget*(plugins: bool = true): string =
  ## `install` adds the event plugins to `install_libs` (library, headers
  ## and `.pc`).
  if plugins: "install" else: "install_libs"

proc libtraceeventPluginsRequested*(): bool =
  readConfigurable[bool](LibtraceeventPluginsConfigKey)

package libtraceeventSource:
  versions:
    "1.9.1":
      sourceRevision = "libtraceevent-" & LibtraceeventVersion
      sourceUrl = LibtraceeventSourceUrl
      sourceRepository = LibtraceeventSourceRepository

  fetch:
    url: LibtraceeventSourceUrl
    sha256: LibtraceeventSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The static library step runs `objcopy` and `nm` directly.
    "binutils >=2.39"
    ## Only consulted for the `pkgconfig_dir` default, which the recipe
    ## overrides; declared so the probe never reaches the host's tool.
    "pkg-config"
    ## The Makefile's version, `.pc` generation and install steps.
    "sed"
    "awk"
    "grep"
    "find"

  config:
    ## Install the event plugins (`lib/traceevent/plugins/plugin_*.so`)
    ## that decode scheduler, irq, kvm, ... records. Upstream's `install`
    ## does; off installs the library, headers and `.pc` only.
    plugins: bool = true

  library libTraceevent:
    ## `libtraceevent.so.1`, `include/traceevent/` and `libtraceevent.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libtraceeventSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = @LibtraceeventMakeVars,
        installTarget = libtraceeventInstallTarget(
          libtraceeventPluginsRequested()))
      discard pkg.library("libTraceevent")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
