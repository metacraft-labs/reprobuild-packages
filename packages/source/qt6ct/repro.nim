## qt6ct built from its upstream release tarball.
##
## qt6ct is the Qt 6 Configuration Tool: a Qt platform-theme plugin
## (`platformthemes/libqt6ct.so`), a proxy style (`styles/libqt6ct-style.so`),
## their shared helper `libqt6ct-common.so` and the `qt6ct` settings
## application. With `QT_QPA_PLATFORMTHEME=qt6ct` Qt 6 applications outside
## KDE Plasma (under Sway, for example) follow the style, icon theme,
## palette and fonts chosen in it.
##
## ## Version and digest
##
## 0.11, the latest release. Upstream uploads the release tarball as a
## generic package on its GitLab instance; the release page links that file.
##
## sha256 = 35ac3c65136c4c5e6e06e477dd0574b128333f050d315bfabc73db2df06a9c14
## (upstream's published SHA256: the `file_sha256` the GitLab package API
##  reports for qt6ct-0.11.tar.xz; a download of the tarball matches it, and
##  so does FreeBSD's misc/qt6ct distinfo.)
##
## Built in the cloud sandbox: no (V1 only). The from-source closure needs
## qt6-base built from source, which does not fit that sandbox's budget.
##
## ## Build shape
##
## CMake. It needs Qt6 BuildInternals, Core and Widgets from qt6-base,
## including the private and QPA headers, and the `qtpaths` tool. Qt6
## LinguistTools (qt6-tools) is optional; when found, configure runs
## `lrelease` and writes the `.qm` files into the source tree, so the source
## tree is writable. `PLUGINDIR` puts the plugins under the package's own
## prefix (`lib/plugins`, the layout the catalog's breeze recipe uses)
## instead of qt6-base's.
##
## Prior art: nixpkgs `pkgs/tools/misc/qt6ct/default.nix` (cmake, qttools;
## qtbase, qtsvg and qtwayland; `PLUGINDIR` under the output). qtsvg and
## qtwayland are only loaded at run time, so they are runtime dependencies
## here. Neither nixpkgs nor Spack exposes options; Spack has no qt6ct.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Qt6ctVersion* = "0.11"
  Qt6ctSourceUrl* =
    "https://www.opencode.net/api/v4/projects/5459/packages/generic/qt6ct/" &
      Qt6ctVersion & "/qt6ct-" & Qt6ctVersion & ".tar.xz"
  Qt6ctSourceHash* =
    "35ac3c65136c4c5e6e06e477dd0574b128333f050d315bfabc73db2df06a9c14"
  Qt6ctSourceRepository* = "https://www.opencode.net/trialuser/qt6ct"
  Qt6ctCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "PLUGINDIR=/usr/lib/plugins",
  ]
  Qt6ctNativeBuildDeps* = [
    "cmake >=3.18",
    "ninja >=1.10",
    "gcc >=11",
  ]
  Qt6ctBuildDeps* = [
    "qt6-base >=6.2",
    "qt6-tools >=6.2",
  ]
  Qt6ctRuntimeDeps* = [
    "qt6-base >=6.2",
    "qt6-svg >=6.2",
    "qt6-wayland >=6.2",
  ]

package qt6ctSource:
  versions:
    "0.11":
      sourceRevision = Qt6ctVersion
      sourceUrl = Qt6ctSourceUrl
      sourceRepository = Qt6ctSourceRepository

  fetch:
    url: Qt6ctSourceUrl
    sha256: Qt6ctSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.18"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    ## Qt6 BuildInternals, Core, Widgets and `qtpaths`, with the private
    ## (`private/qgenericunixtheme_p.h`) and QPA headers.
    "qt6-base >=6.2"
    ## Qt6 LinguistTools: `lrelease` compiles the translations into the
    ## binary's resources.
    "qt6-tools >=6.2"

  config:
    discard

  executable qt6ct:
    ## `bin/qt6ct`, the settings application. The platform-theme and style
    ## plugins and `libqt6ct-common.so` come with the same install tree.
    discard

  build:
    setCurrentOwningPackageOverride("qt6ctSource")
    try:
      let pkg = cmake_package(srcDir = "./src",
                              cacheVars = @Qt6ctCacheVars,
                              allowSourceWrites = true)
      discard pkg.executable("qt6ct")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.2"
    ## The SVG image plugin, for SVG icon themes.
    "qt6-svg >=6.2"
    ## The Wayland platform plugin, for Wayland sessions such as Sway.
    "qt6-wayland >=6.2"
