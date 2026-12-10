## jdupes from its upstream tagged source.
##
## The duplicate file finder, linked against the catalog's libjodycode.
## Built in the cloud sandbox (V2).
##
## ## What the pin is
##
## 1.31.3, the newest release (2026-10-20). Upstream publishes tags and no
## source files, so the fetch pins Codeberg's archive of tag `v1.31.3`.
## Upstream publishes no checksum: the SHA-256 was computed over the
## downloaded archive (2026-12-10). The release needs libjodycode 4.2 or
## newer (its feature level 6), which jdupes checks again when it starts.
## The pinned nixpkgs carries the same version.
##
## ## What the build does
##
## The project ships a plain Makefile and no configure step. The archive
## holds upstream's `testdir/`, whose symlinks include a loop; the build
## copies the tree with symlinks followed, so the recipe deletes `testdir/`
## first, as nixpkgs does after fetching. The default target links `jdupes`
## against the shared libjodycode; `install` installs it and its man page.
## The make variables are nixpkgs' `makeFlags`: `PREFIX=/usr` (the Makefile
## assigns `PREFIX`, so it has to come from the command line) and
## `IGNORE_NEARBY_JC=1`, which stops the Makefile from preferring a
## `../libjodycode` checkout over the declared dependency. Upstream's own
## tests are a placeholder script, and nixpkgs runs none either.
##
## ## Options
##
## Spack has no package for jdupes. The two options mirror the flags
## nixpkgs sets, with its defaults:
##
## * `dedupe` (on): `ENABLE_DEDUPE=1 STATIC_DEDUPE_H=1`, the `-B` block
##   deduplication through `FIDEDUPERANGE`, with upstream's copy of the
##   ioctl definitions instead of the kernel headers' `<linux/fs.h>`. Off
##   passes `DISABLE_DEDUPE=1`, because the Makefile turns dedupe on for
##   Linux by itself.
## * `harden` (on): `HARDEN=1`, upstream's `_FORTIFY_SOURCE=2`, stack
##   protector, PIE and full RELRO flags.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JdupesVersion* = "1.31.3"
  JdupesSourceRepository* = "https://codeberg.org/jbruchon/jdupes"
  JdupesSourceUrl* =
    JdupesSourceRepository & "/archive/v" & JdupesVersion & ".tar.gz"
  JdupesSourceHash* =
    "3f76188082330cc28d37788377f0ed06b0ba181fcd4d88827a59f26a0c396168"
  JdupesSourcePatches* = [
    "rm -rf ./src/testdir",
  ]
  JdupesBaseMakeVars* = [
    "PREFIX=/usr",
    "IGNORE_NEARBY_JC=1",
  ]
  JdupesDedupeMakeVars* = [
    "ENABLE_DEDUPE=1",
    "STATIC_DEDUPE_H=1",
  ]
  JdupesNoDedupeMakeVars* = [
    "DISABLE_DEDUPE=1",
  ]
  JdupesHardenMakeVars* = [
    "HARDEN=1",
  ]
  JdupesNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "uname",
    "grep",
    "cut",
  ]
  JdupesBuildDeps* = [
    "libjodycode >=4.2",
    "linux-headers >=4.19",
  ]
  JdupesRuntimeDeps* = [
    "libjodycode >=4.2",
  ]
  JdupesDedupeConfigKey* = "package.jdupesSource.dedupe"
  JdupesHardenConfigKey* = "package.jdupesSource.harden"

func jdupesMakeVars*(dedupe, harden: bool): seq[string] =
  ## The make variables for a choice of the two options.
  result = @JdupesBaseMakeVars
  if dedupe:
    result.add(@JdupesDedupeMakeVars)
  else:
    result.add(@JdupesNoDedupeMakeVars)
  if harden:
    result.add(@JdupesHardenMakeVars)

proc jdupesConfiguredMakeVars*(): seq[string] =
  ## The make variables this build uses, from the `dedupe` and `harden`
  ## configurables.
  jdupesMakeVars(readConfigurable[bool](JdupesDedupeConfigKey),
    readConfigurable[bool](JdupesHardenConfigKey))

package jdupesSource:
  versions:
    "1.31.3":
      sourceRevision = "v" & JdupesVersion
      sourceUrl = JdupesSourceUrl
      sourceRepository = JdupesSourceRepository

  fetch:
    url: JdupesSourceUrl
    sha256: JdupesSourceHash
    # Codeberg wraps the tree in one `jdupes/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile picks its platform from `uname -s`, and after linking
    ## compares the libjodycode feature level it finds with grep and cut.
    "uname"
    "grep"
    "cut"

  buildDeps:
    "libjodycode >=4.2"
    ## The dedupe code includes `<linux/types.h>` and `<linux/ioctl.h>`
    ## (and `<linux/fs.h>` when `STATIC_DEDUPE_H` is off).
    "linux-headers >=4.19"

  config:
    ## Block deduplication (`-B`) on Btrfs and XFS. On by default, as in
    ## nixpkgs.
    dedupe: bool = true
    ## Upstream's hardening flags (`HARDEN=1`). On by default, as in
    ## nixpkgs.
    harden: bool = true

  executable jdupes:
    discard

  build:
    setCurrentOwningPackageOverride("jdupesSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = jdupesConfiguredMakeVars(),
        skipConfigure = true,
        srcPatches = @JdupesSourcePatches)
      discard pkg.executable("jdupes")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libjodycode >=4.2"
