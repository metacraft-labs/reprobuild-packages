## fastfetch built from its upstream tagged source.
##
## fastfetch prints what is in this machine and what runs on it: the OS,
## kernel, CPU, GPU, memory, disks, displays, desktop and shell, beside a
## distribution logo. It is the maintained successor of neofetch.
##
## ## Source and digest
##
## Version 2.72.0, upstream's latest stable tag (lightweight, on commit
## `27b8f8bb21f19241b7b68f79af49f35ad61f4edc`). Upstream publishes checksums
## for its binary packages only, not for a source tarball, so the fetch is a
## `git archive` of the tag's commit. The SHA-256 below is computed over
## `git archive --format=tar <commit>`, the stream the fetch edge writes,
## from a fetch of that commit made for this recipe (2026-12-10, git 2.43).
## Those bytes depend on git's tar writer as well as on the tree, so a
## mismatch after a git upgrade is checked against the tree id first:
## `git rev-parse <commit>^{tree}` is `FastfetchTreeId` whatever git wrote
## the archive. The same tree is what nixpkgs' `fastfetch-unwrapped` fetches
## for 2.72.0 (its NAR hash matches this tree).
##
## Build status: not built with `repro` (no V2 run). The build commands this
## recipe drives were run by hand with the same variables, against the pinned
## source, on Linux x86_64 (2026-12-10): `fastfetch --version` printed
## `fastfetch 2.72.0 (x86_64)` and `fastfetch --pipe` exited 0.
##
## ## Build shape
##
## Upstream's CMake project, configured with Ninja. fastfetch loads every
## optional library with `dlopen` at run time (`BINARY_LINK_TYPE=dlopen`, the
## default), so the libraries below are needed at build time for their
## headers and pkg-config files only; the binary links libc, libm and
## threads. A feature whose library is absent at run time is skipped.
##
## The options follow nixpkgs' `fastfetch` wrapper and upstream's defaults
## where the library is in this catalog: D-Bus, Wayland, DRM, GIO and SQLite
## support are configurables, on by default; zlib is always on. Features
## whose libraries this recipe does not put in its build closure (Vulkan,
## X11 RandR, VA-API, VDPAU, EGL/GLX, OpenCL, dconf, EET, RPM, libelf,
## ImageMagick, chafa, Lua) are switched off explicitly, so a library that
## happens to be on the build host cannot change the result. flashfetch, the
## second binary upstream builds, is a configurable that defaults to off, as
## in nixpkgs.
##
## Release builds (`SET_TWEAK=OFF`, what upstream's release workflow passes)
## print `fastfetch 2.72.0 (x86_64)` without asking git. The embedded
## `pci.ids` / `amdgpu.ids` tables stay off: turning them on makes CMake
## download those files during configure. At run time fastfetch reads
## `pci.ids` from `/usr/share/hwdata`, which the `hwdata` package provides.
## python3 lets the build generate the man page and the embedded help text.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FastfetchVersion* = "2.72.0"
  FastfetchCommit* = "27b8f8bb21f19241b7b68f79af49f35ad61f4edc"
  FastfetchTreeId* = "3cd3056e01ed087490c9a8f373ce1de2f81c9374"
  FastfetchSourceRepository* = "https://github.com/fastfetch-cli/fastfetch"
  FastfetchArchiveSha256* =
    "65f8de0a0d2618b09a9b87d73c645be01234427e2611feb6fd563cb3e5add879"
  FastfetchNativeBuildDeps* = [
    "cmake >=3.21",
    "ninja >=1.10",
    "gcc >=13",
    "pkg-config",
    "python3",
  ]
  FastfetchBuildDeps* = [
    "linux-headers >=4.19",
    "dbus",
    "wayland",
    "libdrm",
    "glib2",
    "sqlite",
    "zlib",
  ]
  FastfetchRuntimeDeps* = [
    "dbus",
    "wayland",
    "libdrm",
    "glib2",
    "sqlite",
    "zlib",
  ]
  ## Configurable keys (`config:` below), read by the build.
  FastfetchDbusSupportKey* = "package.fastfetchSource.dbusSupport"
  FastfetchWaylandSupportKey* = "package.fastfetchSource.waylandSupport"
  FastfetchDrmSupportKey* = "package.fastfetchSource.drmSupport"
  FastfetchGioSupportKey* = "package.fastfetchSource.gioSupport"
  FastfetchSqliteSupportKey* = "package.fastfetchSource.sqliteSupport"
  FastfetchFlashfetchKey* = "package.fastfetchSource.flashfetchSupport"
  ## Cache entries that do not depend on a configurable.
  FastfetchFixedCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "SET_TWEAK=OFF",
    "BUILD_TESTS=OFF",
    "ENABLE_SYSTEM_YYJSON=OFF",
    "ENABLE_EMBEDDED_PCIIDS=OFF",
    "ENABLE_EMBEDDED_AMDGPUIDS=OFF",
    "ENABLE_ZLIB=ON",
    "ENABLE_VULKAN=OFF",
    "ENABLE_XCB_RANDR=OFF",
    "ENABLE_XRANDR=OFF",
    "ENABLE_VADRM=OFF",
    "ENABLE_VAX11=OFF",
    "ENABLE_VDPAU=OFF",
    "ENABLE_DCONF=OFF",
    "ENABLE_EET=OFF",
    "ENABLE_RPM=OFF",
    "ENABLE_EGL=OFF",
    "ENABLE_GLX=OFF",
    "ENABLE_OPENCL=OFF",
    "ENABLE_ELF=OFF",
    "ENABLE_IMAGEMAGICK7=OFF",
    "ENABLE_IMAGEMAGICK6=OFF",
    "ENABLE_CHAFA=OFF",
    "ENABLE_LUA=OFF",
  ]

proc onOff(value: bool): string =
  if value: "ON" else: "OFF"

proc fastfetchCacheVars*(dbus, wayland, drm, gio, sqlite,
                         flashfetch: bool): seq[string] =
  ## The CMake cache entries for one choice of the configurables.
  result = @FastfetchFixedCacheVars
  result.add("ENABLE_DBUS=" & onOff(dbus))
  result.add("ENABLE_WAYLAND=" & onOff(wayland))
  result.add("ENABLE_DRM=" & onOff(drm))
  result.add("ENABLE_GIO=" & onOff(gio))
  result.add("ENABLE_SQLITE3=" & onOff(sqlite))
  result.add("BUILD_FLASHFETCH=" & onOff(flashfetch))

package fastfetchSource:
  versions:
    "2.72.0":
      sourceRevision = FastfetchVersion
      sourceUrl = FastfetchSourceRepository
      sourceRepository = FastfetchSourceRepository

  fetch:
    gitUrl: FastfetchSourceRepository
    gitRevision: FastfetchCommit
    sha256: FastfetchArchiveSha256
    # `git archive` has no top-level directory: the tree lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    "cmake >=3.21"
    "ninja >=1.10"
    ## The sources are C23 (`CMAKE_C_STANDARD 23`).
    "gcc >=13"
    "pkg-config"
    ## Generates the man page and the minified built-in help.
    "python3"

  buildDeps:
    ## `linux/version.h` and the other UAPI headers the Linux detection
    ## code includes; configure fails without them.
    "linux-headers >=4.19"
    ## Headers and pkg-config files only: fastfetch dlopens each library.
    "dbus"
    "wayland"
    "libdrm"
    "glib2"
    "sqlite"
    "zlib"

  config:
    ## Media player, Bluetooth and other D-Bus based detection (`dbus-1`).
    dbusSupport: bool = true
    ## Display detection on Wayland compositors (`wayland-client`).
    waylandSupport: bool = true
    ## GPU and display detection through libdrm.
    drmSupport: bool = true
    ## GNOME settings (theme, icons, fonts) through GIO.
    gioSupport: bool = true
    ## Package counts read from SQLite package databases.
    sqliteSupport: bool = true
    ## Also build `flashfetch`, the configuration-free variant.
    flashfetchSupport: bool = false

  executable fastfetch:
    ## `usr/bin/fastfetch`; the install also places its man page, shell
    ## completions and presets under `usr/share`.
    discard

  build:
    setCurrentOwningPackageOverride("fastfetchSource")
    try:
      let pkg = cmake_package(srcDir = "./src", generator = "Ninja",
        cacheVars = fastfetchCacheVars(
          readConfigurable[bool](FastfetchDbusSupportKey),
          readConfigurable[bool](FastfetchWaylandSupportKey),
          readConfigurable[bool](FastfetchDrmSupportKey),
          readConfigurable[bool](FastfetchGioSupportKey),
          readConfigurable[bool](FastfetchSqliteSupportKey),
          readConfigurable[bool](FastfetchFlashfetchKey)))
      discard pkg.executable("fastfetch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "dbus"
    "wayland"
    "libdrm"
    "glib2"
    "sqlite"
    "zlib"
