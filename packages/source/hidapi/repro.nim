## hidapi, the library for talking to USB and Bluetooth HID devices, from
## its upstream release.
##
## On Linux hidapi builds the same API twice: `libhidapi-hidraw`, over the
## kernel's hidraw device nodes, which it finds through libudev, and
## `libhidapi-libusb`, over libusb, with `hidapi-hidraw.pc` and
## `hidapi-libusb.pc` and the headers under `include/hidapi`. Both are
## built, as in nixpkgs and Debian; dualsensectl links the hidraw one. The
## `hidtest` program and the unit tests stay off, upstream's default for a
## release build.
##
## Source: hidapi 0.15.0 (2025-05-18), the release nixpkgs and Debian ship,
## from the Debian archive's `hidapi_0.15.0.orig.tar.gz`, which is
## upstream's GitHub archive of tag `hidapi-0.15.0` (top directory
## `hidapi-hidapi-0.15.0`). Its SHA-256 is the one Debian's source package
## publishes for the file, and the downloaded bytes match it. Status: not
## built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HidapiVersion* = "0.15.0"
  HidapiSourceUrl* =
    "https://deb.debian.org/debian/pool/main/h/hidapi/hidapi_" &
      HidapiVersion & ".orig.tar.gz"
  HidapiSourceHash* =
    "5d84dec684c27b97b921d2f3b73218cb773cf4ea915caee317ac8fc73cef8136"
  HidapiSourceRepository* = "https://github.com/libusb/hidapi"
  HidapiCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_SHARED_LIBS=ON",
    "HIDAPI_WITH_HIDRAW=ON",
    "HIDAPI_WITH_LIBUSB=ON",
    "HIDAPI_WITH_TESTS=OFF",
    "HIDAPI_BUILD_HIDTEST=OFF",
  ]
  HidapiNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  HidapiBuildDeps* = [
    "libudev",
    "libusb >=1.0.9",
  ]

package hidapiSource:
  versions:
    "0.15.0":
      sourceRevision = "hidapi-" & HidapiVersion
      sourceUrl = HidapiSourceUrl
      sourceRepository = HidapiSourceRepository

  fetch:
    url: HidapiSourceUrl
    sha256: HidapiSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## libudev and libusb-1.0 are found through pkg-config.
    "pkg-config"

  buildDeps:
    ## The hidraw backend enumerates devices through libudev.
    "libudev"
    ## The libusb backend; upstream asks for libusb-1.0 >= 1.0.9.
    "libusb >=1.0.9"

  config:
    discard

  library `libhidapi-hidraw`:
    ## `libhidapi-hidraw.so.0` and `hidapi-hidraw.pc`.
    discard

  library `libhidapi-libusb`:
    ## `libhidapi-libusb.so.0` and `hidapi-libusb.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("hidapiSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @HidapiCacheVars)
      discard pkg.library("libhidapi-hidraw")
      discard pkg.library("libhidapi-libusb")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libudev"
    "libusb >=1.0.9"
