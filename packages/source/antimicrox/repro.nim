## AntiMicroX, which maps game controller buttons and axes to keyboard and
## mouse events, from its upstream release.
##
## A Qt 6 application that reads controllers through SDL2's game controller
## API and simulates key presses and mouse movement for programs without
## controller support. It simulates events through `/dev/uinput`, which
## works under Wayland and X11 alike; `antimicrox --list` prints the
## controllers SDL sees without opening a window.
##
## Source: tag `3.6.2` (2026-11-13), the newest release. Upstream's only
## archive is GitHub's tag archive; the fetch takes the same bytes from
## Fedora's source cache, whose URL is keyed by the archive's SHA-512 (the
## one Fedora and Gentoo record for it). The SHA-256 is of those bytes,
## downloaded for this recipe from both. Status: not built.
##
## Build, as nixpkgs: Qt 6 (`USE_QT6_BY_DEFAULT`), no update check (it
## would query GitHub's API), `ANTIMICROX_PKG_VERSION` set so the About tab
## shows the version instead of the build time, the AppStream metadata
## (gettext and itstool) and the man page built. Upstream writes
## `CHANGELOG.md` into its source tree at configure time for its Qt
## resource file, so the source tree is writable for this build.
##
## uinput access: antimicrox needs write access to `/dev/uinput`. Upstream
## installs `60-antimicrox-uinput.rules`, which tags `/dev/uinput`
## `uaccess` so logind grants it to the user at the active seat, as
## game-devices-udev's uinput rule does. It is installed (upstream's
## default, as in nixpkgs) to `usr/lib/udev/rules.d`: upstream names the
## absolute `/usr/lib/udev/rules.d/`, which would bypass the staged install
## prefix, so the destination is patched to the prefix-relative
## `lib/udev/rules.d`, as nixpkgs points it at its output. Without that
## rule and a logind applying it, antimicrox reads controllers but cannot
## send events.
##
## Differences from nixpkgs' `antimicrox`:
##
## * No X11 support (`WITH_X11=OFF`, so no XTest either): nixpkgs links
##   libX11, libXi and libXtst for XTest event simulation and the
##   active-window profile switching. The catalog has no libXi or libXtst,
##   and uinput covers event simulation on both display servers, as
##   upstream's Flatpak build does. Profile switching by active window
##   only ever worked on X11.
## * SDL2 is the catalog's `sdl2-compat` (SDL2's API on SDL3), where
##   nixpkgs links its `SDL2` attribute, which is also sdl2-compat.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AntimicroxVersion* = "3.6.2"
  AntimicroxCommit* = "eacfcd8c01659da939fc4280bcdea6e3c871237d"
  AntimicroxSourceSha512* =
    "462721d95d66700363869d80eb1ee0b08ad28e8ea1ec5f781d9003838e261a0c" &
      "cb91fa72259a8e3adae0067ae04835b278d0d58099411e7af26d38b8523ca60b"
  AntimicroxSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/rpms/antimicrox/" &
      "antimicrox-" & AntimicroxVersion & ".tar.gz/sha512/" &
      AntimicroxSourceSha512 & "/antimicrox-" & AntimicroxVersion & ".tar.gz"
  AntimicroxSourceHash* =
    "02c4f918ee4ed8b48c24939ac44d6b733dac2b413ea547599146dd427dd51e4d"
  AntimicroxSourceRepository* = "https://github.com/AntiMicroX/antimicrox"
  AntimicroxCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "USE_QT6_BY_DEFAULT=ON",
    "CHECK_FOR_UPDATES=OFF",
    "ANTIMICROX_PKG_VERSION=" & AntimicroxVersion,
    "WITH_UINPUT=ON",
    "INSTALL_UINPUT_UDEV_RULES=ON",
    "WITH_X11=OFF",
    "WITH_XTEST=OFF",
    "APPDATA=ON",
    "BUILD_DOCS=OFF",
    "WITH_TESTS=OFF",
  ]
  AntimicroxNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "gettext",
    "itstool",
    "gzip",
  ]
  AntimicroxBuildDeps* = [
    "qt6-base >=6.6",
    "qt6-tools >=6.6",
    "extra-cmake-modules >=6.0",
    "sdl2-compat",
  ]
  AntimicroxRuntimeDeps* = [
    "qt6-base >=6.6",
    "sdl2-compat",
  ]
  ## Installs the uinput udev rule under the install prefix instead of the
  ## absolute `/usr/lib/udev/rules.d/` upstream names.
  AntimicroxUdevDirPatch* =
    "sed -i 's|DESTINATION \"/usr/lib/udev/rules.d/\"|" &
      "DESTINATION \"lib/udev/rules.d\"|' src/CMakeLists.txt"

package antimicroxSource:
  versions:
    "3.6.2":
      sourceRevision = AntimicroxVersion
      sourceUrl = AntimicroxSourceUrl
      sourceRepository = AntimicroxSourceRepository

  fetch:
    url: AntimicroxSourceUrl
    sha256: AntimicroxSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## `msgfmt` and `itstool` build the AppStream metadata.
    "gettext"
    "itstool"
    ## Compresses the man page.
    "gzip"

  buildDeps:
    ## Core, Gui, Widgets, Network, Concurrent and DBus.
    "qt6-base >=6.6"
    ## LinguistTools, for the translations.
    "qt6-tools >=6.6"
    ## Installs the icons (`ECMInstallIcons`).
    "extra-cmake-modules >=6.0"
    ## SDL2's game controller API.
    "sdl2-compat"

  config:
    discard

  executable antimicrox:
    ## `antimicrox --version`; `antimicrox --list` lists the controllers.
    discard

  build:
    setCurrentOwningPackageOverride("antimicroxSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @AntimicroxCacheVars,
        allowSourceWrites = true,
        srcPatches = @[AntimicroxUdevDirPatch])
      discard pkg.executable("antimicrox")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.6"
    "sdl2-compat"
