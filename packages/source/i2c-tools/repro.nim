## i2c-tools built from its upstream release tarball.
##
## i2c-tools probes and drives I2C and SMBus devices through the kernel's
## `i2c-dev` interface (a stock kernel module): `i2cdetect`, `i2cdump`,
## `i2cget`, `i2cset` and `i2ctransfer`, the `libi2c` SMBus helper library
## with its `<i2c/smbus.h>` header, `i2c-stub-from-dump`, and the EEPROM
## decoders `decode-dimms`, `decode-vaio`, `ddcmon` and `decode-edid`.
##
## Source: the kernel.org release tarball. Its SHA-256 is the one kernel.org
## publishes in `sha256sums.asc` beside it, whose signature by the
## Kernel.org checksum autosigner (`B8868C80BA62A1FFFAF5FDA9632D3A06589DA6B1`)
## verified; the bytes downloaded on 2026-12-10 match it.
##
## Build: upstream's plain Makefile, with no configure step, driven as
## Nixpkgs drives it (`make PREFIX=...`): the default target builds the
## shared and static `libi2c` and every tool, and `install` installs them,
## the tools under `sbin`. Nixpkgs' rewrites of `decode-edid`'s
## `/usr/sbin/parse-edid` and of the `/sbin/` paths in `i2c-stub-from-dump`
## adapt the scripts to a store without those directories; with the `/usr`
## prefix the upstream paths stand. Its removal of `include/linux/i2c-dev.h`
## finds nothing in 4.4, which installs only `include/i2c/smbus.h`. Nixpkgs
## exposes no build options, and Spack has no i2c-tools package.
##
## Built in the cloud sandbox (V2) on 2026-12-10, with `repro build` taking
## its tools from PATH and the kernel headers from their source recipe:
## `i2cdetect`, `i2cdump`, `i2cget`, `i2cset` and `i2ctransfer` each report
## version 4.4, `i2cdetect -l` exits normally with no adapters present, and
## `libi2c.so.0.1.1` is installed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  I2cToolsVersion* = "4.4"
  I2cToolsSourceUrl* =
    "https://www.kernel.org/pub/software/utils/i2c-tools/i2c-tools-" &
      I2cToolsVersion & ".tar.xz"
  I2cToolsSourceHash* =
    "8b15f0a880ab87280c40cfd7235cfff28134bf14d5646c07518b1ff6642a2473"
  I2cToolsSourceRepository* =
    "https://git.kernel.org/pub/scm/utils/i2c-tools/i2c-tools.git"
  I2cToolsMakeVars* = [
    "PREFIX=/usr",
  ]
  I2cToolsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "linux-headers",
  ]
  I2cToolsRuntimeDeps* = [
    "perl",
  ]

package i2cToolsSource:
  versions:
    "4.4":
      sourceRevision = "v" & I2cToolsVersion
      sourceUrl = I2cToolsSourceUrl
      sourceRepository = I2cToolsSourceRepository

  fetch:
    url: I2cToolsSourceUrl
    sha256: I2cToolsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The tools and libi2c compile against the kernel's I2C UAPI
    ## (`<linux/i2c.h>`, `<linux/i2c-dev.h>`).
    "linux-headers"

  config:
    discard

  library libi2c:
    ## `libi2c.so.0`, `libi2c.a` and `include/i2c/smbus.h`.
    discard

  executable i2cdetect:
    discard

  executable i2cdump:
    discard

  executable i2cget:
    discard

  executable i2cset:
    discard

  executable i2ctransfer:
    discard

  build:
    setCurrentOwningPackageOverride("i2cToolsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @I2cToolsMakeVars,
        skipConfigure = true)
      discard pkg.library("libi2c")
      for tool in ["i2cdetect", "i2cdump", "i2cget", "i2cset", "i2ctransfer"]:
        discard pkg.executable(tool)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `decode-dimms`, `decode-vaio`, `ddcmon` and `decode-edid` are Perl
    ## scripts.
    "perl"
