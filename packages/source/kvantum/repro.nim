## Kvantum built from its upstream release tarball.
##
## Kvantum is an SVG-based theme engine for Qt: the `styles/libkvantum.so`
## style plugin, the themes under `share/Kvantum`, and two applications,
## `kvantummanager` (installs, selects and configures themes) and
## `kvantumpreview`. With qt6ct (`QT_STYLE_OVERRIDE=kvantum`) Qt applications
## outside KDE Plasma follow the desktop theme.
##
## ## Version and digest
##
## 1.1.9, the latest release. Upstream uploads `Kvantum-1.1.9.tar.xz` with a
## detached PGP signature to the GitHub release.
##
## sha256 = a9ca7d108b73e932227c10e435dc6c46b53306d752a8720f91813039770513df
## (computed over the downloaded release asset, whose `.asc` signature
##  verifies with upstream's key 19DFDF3A579BD509DBB572D8BE793007AD22DF7E;
##  FreeBSD's x11-themes/Kvantum distinfo publishes the same SHA256.)
##
## Built in the cloud sandbox: no (V1 only). The from-source closure needs
## qt6-base built from source, which does not fit that sandbox's budget.
##
## ## Build shape
##
## CMake, from the `Kvantum/` subdirectory of the tarball. It needs Qt6
## Core, Gui, Widgets and Svg; Qt6 LinguistTools (qt6-tools) compiles the
## translations. The style plugin's install directory comes from
## `qmake -query QT_INSTALL_PLUGINS`, i.e. qt6-base's own prefix, and
## upstream has no variable to override it, so the recipe rewrites it to
## the package's own `lib/plugins` (the layout the catalog's breeze recipe
## uses), as nixpkgs rewrites it to its output.
##
## ## Options
##
## Upstream's `WITHOUT_KF` and `WITHOUT_X11` switches are exposed as two
## variants, both on by default as in upstream and nixpkgs:
##
## * `withKWindowSystem` -- link KF6WindowSystem, which Kvantum uses for
##   translucency blur behind menus and tooltips;
## * `withX11` -- link libX11 and libXext for the X11-only features. Off
##   gives a Wayland-only build.
##
## Prior art: nixpkgs `pkgs/development/libraries/qtstyleplugin-kvantum/
## default.nix` (cmake, qmake, qttools; qtbase, qtsvg, libx11, libxext,
## kwindowsystem and qtwayland; the plugin directory rewritten in
## `style/CMakeLists.txt`). nixpkgs also applies an unmerged upstream commit
## that searches the XDG data directories for themes; it is not in any
## upstream release, so it is not applied here. Spack has no Kvantum.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KvantumVersion* = "1.1.9"
  KvantumSourceUrl* =
    "https://github.com/tsujan/Kvantum/releases/download/V" & KvantumVersion &
      "/Kvantum-" & KvantumVersion & ".tar.xz"
  KvantumSourceHash* =
    "a9ca7d108b73e932227c10e435dc6c46b53306d752a8720f91813039770513df"
  KvantumSourceRepository* = "https://github.com/tsujan/Kvantum"
  KvantumBaseCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "ENABLE_QT4=OFF",
    "ENABLE_QT5=OFF",
  ]
  ## Rewrites the style plugin's destination from qt6-base's plugin
  ## directory to this package's own prefix.
  KvantumPluginDirPatch* =
    "sed -i 's|\"${_Qt6_PLUGIN_INSTALL_DIR}/styles/\"|" &
      "\"${CMAKE_INSTALL_PREFIX}/lib/plugins/styles/\"|' " &
      "src/Kvantum/style/CMakeLists.txt"
  KvantumNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "sed",
  ]
  KvantumBuildDeps* = [
    "qt6-base >=6.6",
    "qt6-svg >=6.6",
    "qt6-tools >=6.6",
  ]

package kvantumSource:
  versions:
    "1.1.9":
      sourceRevision = "V" & KvantumVersion
      sourceUrl = KvantumSourceUrl
      sourceRepository = KvantumSourceRepository

  fetch:
    url: KvantumSourceUrl
    sha256: KvantumSourceHash
    extractStrip: 1

  config:
    ## Link KF6WindowSystem for blur behind translucent menus and tooltips
    ## (upstream `WITHOUT_KF=OFF`).
    withKWindowSystem: variant bool = true
    ## Link libX11 and libXext for the X11-only features (upstream
    ## `WITHOUT_X11=OFF`); off gives a Wayland-only build.
    withX11: variant bool = true

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## Rewrites the style plugin's install directory.
    "sed"

  buildDeps:
    ## Qt6 Core, Gui, Widgets and the `qmake` the plugin-directory probe
    ## runs.
    "qt6-base >=6.6"
    "qt6-svg >=6.6"
    ## Qt6 LinguistTools for the manager's and preview's translations.
    "qt6-tools >=6.6"
    if withKWindowSystem:
      "kwindowsystem >=6.0"
    if withX11:
      "libx11"
      "libxext"

  executable kvantummanager:
    ## `bin/kvantummanager`; `kvantumpreview`, the style plugin and the
    ## themes come with the same install tree.
    discard

  build:
    setCurrentOwningPackageOverride("kvantumSource")
    try:
      var cacheVars = @KvantumBaseCacheVars
      cacheVars.add(if withKWindowSystem.value: "WITHOUT_KF=OFF"
                    else: "WITHOUT_KF=ON")
      cacheVars.add(if withX11.value: "WITHOUT_X11=OFF"
                    else: "WITHOUT_X11=ON")
      let pkg = cmake_package(srcDir = "./src/Kvantum",
                              cacheVars = cacheVars,
                              srcPatches = @[KvantumPluginDirPatch],
                              allowSourceWrites = true)
      discard pkg.executable("kvantummanager")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.6"
    "qt6-svg >=6.6"
    ## The Wayland platform plugin, for Wayland sessions such as Sway.
    "qt6-wayland >=6.6"
    if withKWindowSystem:
      "kwindowsystem >=6.0"
    if withX11:
      "libx11"
      "libxext"
