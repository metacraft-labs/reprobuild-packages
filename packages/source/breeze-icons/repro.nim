## breeze-icons built from the KDE Frameworks release tarball.
##
## breeze-icons is KDE's icon theme: the `breeze` and `breeze-dark` trees
## under `share/icons`, which KDE applications look icons up in by name, and
## `libKF6BreezeIcons`, the same icons compiled into a Qt resource for
## applications that embed them (kiconthemes' `USE_BreezeIcons`).
##
## ## Version and digest
##
## 6.10.0, the KDE Frameworks release the catalog's `extra-cmake-modules`,
## `kiconthemes` and the other KF6 recipes are pinned to. Newer breeze-icons
## releases call `find_package(ECM <same version>)` and need Qt 6.10, so the
## version moves together with the rest of the frameworks.
##
## sha256 = fe458eb957be655ea801d41f1dd3c4cfa829e7ba6040b38d69d09f6b69c31e2a
## (upstream SHA256 from download.kde.org/stable/frameworks/6.10/
##  breeze-icons-6.10.0.tar.xz.sha256; a download of the tarball matches it).
##
## Built in the cloud sandbox: no (V1 only). The from-source closure needs
## qt6-base built from source, which does not fit that sandbox's budget.
##
## ## Build shape
##
## CMake with extra-cmake-modules. It needs Qt6 Core and Gui (`rcc` compiles
## the resource library) and a Python 3 interpreter: `create-app-symlinks.py`
## runs at build time and uses only the standard library.
##
## Prior art: nixpkgs `pkgs/kde/frameworks/breeze-icons/default.nix` adds
## Python with lxml so the 24 px and dark symbolic icons are generated
## (`WITH_ICON_GENERATION`). The catalog has no lxml recipe, so generation
## is off here; 6.10 then installs the icons the tarball ships, which include
## a complete `icons-dark` tree. Spack has no breeze-icons package.
##
## `gtk-update-icon-cache` runs from the install step only when `DESTDIR` is
## unset; the recipe installs into a staging `DESTDIR`, and the cache variable
## is also cleared so no host binary writes an icon cache whose timestamps
## would differ from build to build.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BreezeIconsVersion* = "6.10.0"
  BreezeIconsSourceUrl* =
    "https://download.kde.org/stable/frameworks/6.10/breeze-icons-6.10.0.tar.xz"
  BreezeIconsSourceHash* =
    "fe458eb957be655ea801d41f1dd3c4cfa829e7ba6040b38d69d09f6b69c31e2a"
  BreezeIconsSourceRepository* = "https://invent.kde.org/frameworks/breeze-icons"
  BreezeIconsCacheVars* = [
    "BUILD_TESTING=OFF",
    "CMAKE_BUILD_TYPE=Release",
    "WITH_ICON_GENERATION=OFF",
    "BINARY_ICONS_RESOURCE=OFF",
    "SKIP_INSTALL_ICONS=OFF",
    "GTK_UPDATE_ICON_CACHE_EXECUTABLE=GTK_UPDATE_ICON_CACHE_EXECUTABLE-NOTFOUND",
  ]
  BreezeIconsNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "python3 >=3.8",
  ]
  BreezeIconsBuildDeps* = [
    "extra-cmake-modules >=6.10",
    "qt6-base >=6.6",
  ]

package breezeIconsSource:
  versions:
    "6.10.0":
      sourceRevision = "v6.10.0"
      sourceUrl = BreezeIconsSourceUrl
      sourceRepository = BreezeIconsSourceRepository

  fetch:
    url: BreezeIconsSourceUrl
    sha256: BreezeIconsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    ## `qrcAlias` and `generate-symbolic-dark` are small C++ build tools.
    "gcc >=11"
    ## `icons/CMakeLists.txt` runs `create-app-symlinks.py` (standard
    ## library only).
    "python3 >=3.8"

  buildDeps:
    ## `find_package(ECM 6.10.0 REQUIRED NO_MODULE)`.
    "extra-cmake-modules >=6.10"
    ## Qt6 Core and Gui; `rcc` builds the embedded resource.
    "qt6-base >=6.6"

  config:
    discard

  library libKF6BreezeIcons:
    ## `libKF6BreezeIcons.so.6` with its CMake package; the icon trees
    ## `share/icons/breeze` and `share/icons/breeze-dark` come with the
    ## same install tree.
    discard

  build:
    setCurrentOwningPackageOverride("breezeIconsSource")
    try:
      let pkg = cmake_package(srcDir = "./src",
                              cacheVars = @BreezeIconsCacheVars,
                              allowSourceWrites = true)
      discard pkg.library("libKF6BreezeIcons")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.6"
