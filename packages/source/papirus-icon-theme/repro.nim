## papirus-icon-theme installed from its upstream tagged source.
##
## Papirus is a large freedesktop icon theme in three variants, `Papirus`,
## `Papirus-Dark` and `Papirus-Light`, under `share/icons`. It covers many
## applications the hicolor and Adwaita themes lack. Its `index.theme`
## inherits `breeze` (`breeze-dark` for Papirus-Dark) and then `hicolor`.
##
## ## Version and digest
##
## 20260801, the latest release. Upstream publishes tags only, so the fetch
## pins the GitHub tag archive.
##
## sha256 = 646f622e9e7e9e65eef9d0ab58999d4920ddb33d98e6a75232627cfe3bd508f9
## (the Checksums-Sha256 of Debian's `papirus-icon-theme_20260801.orig.tar.gz`,
##  the unmodified tag archive; a download of that tarball matches it, and
##  `git archive --prefix=papirus-icon-theme-20260801/ 20260801 | gzip -n`
##  over the upstream tag reproduces the same bytes.)
##
## Built in the cloud sandbox (V2): a path-mode `repro build` installed
## the three themes with all 51,655 symlinks intact (none dangling) and no
## icon cache. That run took the archive from a local copy of the same
## bytes, and left out the breeze-icons runtime dependency, which path mode
## would look for on PATH.
##
## ## Build shape
##
## Nothing is compiled: upstream's Makefile `install` target copies every
## directory holding an `index.theme` into `$(DESTDIR)$(PREFIX)/share/icons`
## with `cp -R`, which keeps the theme's ~51,000 relative symlinks (scaled
## directories such as `32x32@2x -> 32x32` and per-icon aliases).
## Dereferencing them would grow the 112 MiB tree to about 2.4 GiB, so the
## recipe does not copy the source tree into the build directory. Upstream
## ships no `configure`; a two-line stub, added before configuring, writes a
## build-directory Makefile whose `install` target runs upstream's
## `install` in the unpacked source.
##
## With `DESTDIR` set, upstream's Makefile skips `gtk-update-icon-cache`
## ("skip building icon caches when packaging"), as the catalog's
## adwaita-icon-theme does, so no `icon-theme.cache` is installed and GTK
## reads the theme directories directly.
##
## Prior art: nixpkgs `pkgs/by-name/pa/papirus-icon-theme/package.nix`
## moves the themes into place, propagates breeze-icons and
## hicolor-icon-theme, and runs `gtk-update-icon-cache` on each theme
## (`dontDropIconThemeCache`). Its one option, `color`, recolors the folder
## icons with papirus-folders, which the catalog does not have, so it is not
## offered here. This recipe follows its breeze-icons runtime dependency;
## the catalog has no hicolor-icon-theme package. Spack has no Papirus.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PapirusVersion* = "20260801"
  PapirusSourceUrl* =
    "https://github.com/PapirusDevelopmentTeam/papirus-icon-theme/archive/" &
      "refs/tags/" & PapirusVersion & ".tar.gz"
  PapirusSourceHash* =
    "646f622e9e7e9e65eef9d0ab58999d4920ddb33d98e6a75232627cfe3bd508f9"
  PapirusSourceRepository* =
    "https://github.com/PapirusDevelopmentTeam/papirus-icon-theme"
  ## Writes `src/configure`: it generates a Makefile in the build
  ## directory whose `install` target runs upstream's Makefile in place.
  ## `DESTDIR` and `PREFIX` reach the inner make as command-line variables.
  PapirusConfigureStub* =
    "printf '%s\\n' '#!/bin/sh' " &
      "'src=$(cd \"$(dirname \"$0\")\" && pwd)' " &
      "'printf \"all:\\n\\ninstall:\\n\\t\\$(MAKE) -C %s install\\n\" " &
      "\"$src\" > Makefile' " &
      "> src/configure && chmod +x src/configure"
  PapirusInstallMakeVars* = ["PREFIX=/usr"]
  PapirusNativeBuildDeps* = [
    "make",
    "cp",
    "mkdir",
  ]
  PapirusRuntimeDeps* = [
    "breeze-icons >=6.0",
  ]

package papirusIconThemeSource:
  versions:
    "20260801":
      sourceRevision = PapirusVersion
      sourceUrl = PapirusSourceUrl
      sourceRepository = PapirusSourceRepository

  fetch:
    url: PapirusSourceUrl
    sha256: PapirusSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## Upstream's `install` target: `mkdir -p` and `cp -R`.
    "cp"
    "mkdir"

  buildDeps:
    discard

  config:
    discard

  files iconThemes:
    ## `share/icons/Papirus`, `share/icons/Papirus-Dark` and
    ## `share/icons/Papirus-Light`.
    discard

  build:
    setCurrentOwningPackageOverride("papirusIconThemeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        prefixFlagFormat = "",
        installMakeVars = @PapirusInstallMakeVars,
        srcPatches = @[PapirusConfigureStub],
        allowSourceWrites = true)
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `Inherits=breeze,hicolor` (Papirus-Dark: `breeze-dark,hicolor`):
    ## icons Papirus lacks fall back to Breeze.
    "breeze-icons >=6.0"
