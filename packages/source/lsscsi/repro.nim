## lsscsi built from its upstream release tag.
##
## lsscsi lists SCSI devices and hosts (and NVMe namespaces and
## controllers) from the information the kernel publishes in sysfs, with
## their device nodes, transports and identifiers. It reads `/sys` only, so
## on a system with no SCSI devices it prints nothing and exits normally.
## `--sysfsroot` and `--sysroot` point it at another sysfs or root.
##
## Source: lsscsi 0.33, the release upstream tagged as `r0.33` on
## 2026-09-13 ("release of version 0.33"). Upstream's download page still
## offers 0.32 as its newest tarball and publishes no 0.33 archive, so the
## fetch takes the tagged commit from upstream's git repository and pins
## the `git archive --format=tar` stream of it. That SHA-256 was computed
## over the archive of the commit fetched on 2026-12-10, by the same steps
## the fetch edge runs, and came out the same with git 2.43.0 and 2.53.0.
## The stream depends on git's tar writer as well as on the tree; the tree
## id is `LsscsiTreeId`.
##
## Build: the tag carries `configure.ac` but no generated `configure`, so
## the build regenerates it with `autoreconf -fi` first, then runs the
## default configure, as Nixpkgs and Spack (`AutotoolsPackage`) build
## lsscsi 0.32 from its tarball. Neither exposes build options. Upstream
## 0.33 also offers a CMake build; this recipe keeps to autotools.
##
## Not built: this recipe has passed its contract test only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LsscsiVersion* = "0.33"
  LsscsiTag* = "r0.33"
  LsscsiRepository* = "https://github.com/doug-gilbert/lsscsi"
  LsscsiCommit* = "3be528bad0890c061f6ae5b7f2d01b18a3e75645"
    ## The commit the annotated tag `r0.33` points at.
  LsscsiTreeId* = "208e6b29da0b01500643bb6c597b1d2472e15fe7"
  LsscsiArchiveSha256* =
    "f6b95ea6f1586fda105914809ab76b51f336e89a7a2907a0b702b5f9f5ac2ca2"
    ## `git archive --format=tar <LsscsiCommit> | sha256sum`.
  LsscsiNativeBuildDeps* = [
    "git",
    "awk",
    "cmp",
    "diff",
    "autoconf",
    "automake",
    "m4",
    "make",
    "gcc >=11",
    "linux-headers",
  ]
  LsscsiRuntimeDeps* = [
    "bash",
  ]

package lsscsiSource:
  versions:
    "0.33":
      sourceRevision = LsscsiTag
      sourceUrl = LsscsiRepository
      sourceRepository = LsscsiRepository

  fetch:
    gitUrl: LsscsiRepository
    gitRevision: LsscsiCommit
    sha256: LsscsiArchiveSha256
    # `git archive` has no top-level directory: the tree lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    ## The fetch edge clones the tagged commit and archives it with git.
    "git"
    ## Helpers the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    ## `configure` is generated from `configure.ac` before the build.
    "autoconf"
    "automake"
    "m4"
    "make"
    "gcc >=11"
    ## `<linux/major.h>`, `<linux/limits.h>` and, for the NVMe listing,
    ## `<linux/nvme_ioctl.h>`.
    "linux-headers"

  config:
    discard

  executable lsscsi:
    discard

  build:
    setCurrentOwningPackageOverride("lsscsiSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        patchHardcodedFile = true)
      discard pkg.executable("lsscsi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `ls_name_value`, the sysfs-listing helper script, is a Bash script.
    "bash"
