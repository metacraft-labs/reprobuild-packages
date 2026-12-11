## OpenSFX, the free base sound set for OpenTTD, installed from its upstream
## release.
##
## OpenSFX replaces the original Transport Tycoon Deluxe sound effects, so
## OpenTTD runs without the original game's data files.
##
## Source: upstream's release archive `opensfx-1.0.3-all.zip` on
## cdn.openttd.org. Its SHA-256 is the one upstream publishes beside it
## (`opensfx-1.0.3-all.zip.sha256sum`, and the release's `manifest.yaml`); the
## bytes downloaded on 2026-12-10 matched it. The zip holds a single
## uncompressed tar, `opensfx-1.0.3.tar`. The build checks that tar against
## the SHA-256 computed over the bytes extracted on the same day, so what is
## installed is pinned as well as what is fetched.
## Verification: built from this recipe with `repro build`; the install holds
## `usr/share/games/openttd/baseset/opensfx-1.0.3.tar`.
##
## Why the release and not a source build: the sound container `opensfx.cat`
## is packed from the WAV sources by catcodec, which the catalog does not
## build. The release tar is upstream's packed set, and it is installed
## unmodified.
##
## Install: `usr/share/games/openttd/baseset/opensfx-1.0.3.tar`. That is
## OpenTTD's data directory on Linux (`GLOBAL_DIR`, `<datadir>/openttd` with
## the data directory `share/games`), and OpenTTD reads sound sets from
## uncompressed tars in its `baseset/` subdirectory. Upstream's own
## `make install` still defaults to the legacy `~/.openttd/data`.
##
## The zip is fetched whole (`dataFile`), because the fetch step extracts
## only tar archives; the build unpacks it with the interpreter's `zipfile`
## module, as `packages/source/python-msgspec` does for a wheel.
##
## Prior art: Nixpkgs `pkgs/by-name/op/openttd-opensfx/package.nix` builds
## 1.0.3 from the tagged source tree with catcodec; its openttd copies the
## set's tar into its own base-set directory when `withOpenSFX` (default true)
## is set. Here the set stays a package of its own that an openttd recipe
## can name as a run-time dependency. Spack has no package.
##
## License: CC-BY-SA-3.0 for the sounds; the other files are GPL-2.0-or-later
## or CDDL-1.1 (upstream readme, section 1.1).

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpensfxVersion* = "1.0.3"
  OpensfxSourceUrl* = "https://cdn.openttd.org/opensfx-releases/" &
    OpensfxVersion & "/opensfx-" & OpensfxVersion & "-all.zip"
  OpensfxSourceHash* =
    "e0a218b7dd9438e701503b0f84c25a97c1c11b7c2f025323fb19d6db16ef3759"
  OpensfxSourceRepository* = "https://github.com/OpenTTD/OpenSFX"
  OpensfxTar* = "opensfx-" & OpensfxVersion & ".tar"
  OpensfxTarHash* =
    "531a243c5f0742e34d53704263302bbb847a3dc1e618831097ee940088b7b879"
  OpensfxBasesetDir* = "usr/share/games/openttd/baseset"
  OpensfxMakefile* = [
    "all: " & OpensfxTar,
    OpensfxTar & ": source",
    "\tpython3 -I -m zipfile -e source .",
    "\techo \"" & OpensfxTarHash & "  " & OpensfxTar & "\" | sha256sum -c -",
    "install: " & OpensfxTar,
    "\tmkdir -p $(DESTDIR)/" & OpensfxBasesetDir,
    "\tcp " & OpensfxTar & " $(DESTDIR)/" & OpensfxBasesetDir & "/" & OpensfxTar,
  ]
  OpensfxNativeBuildDeps* = [
    "make",
    "python3 >=3.8",
    "sha256sum",
    "mkdir",
    "cp",
  ]

func shellQuoted(text: string): string =
  "'" & text.replace("'", "'\\''") & "'"

func writeMakefileCommand*(lines: openArray[string]; path: string): string =
  ## The shell command that writes `lines` to `path`, one per line. The
  ## fetched tree holds only the zip, so the recipe supplies the Makefile.
  result = "printf '%s\\n'"
  for line in lines:
    result.add(" " & shellQuoted(line))
  result.add(" > " & path)

package openttdOpensfxSource:
  versions:
    "1.0.3":
      sourceRevision = OpensfxVersion
      sourceUrl = OpensfxSourceUrl
      sourceRepository = OpensfxSourceRepository

  fetch:
    url: OpensfxSourceUrl
    sha256: OpensfxSourceHash
    dataFile: true

  nativeBuildDeps:
    "make"
    ## Unpacks the release zip (`python3 -m zipfile`).
    "python3 >=3.8"
    ## Checks the unpacked tar against its pinned digest.
    "sha256sum"
    "mkdir"
    "cp"

  config:
    discard

  files baseset:
    ## `usr/share/games/openttd/baseset/opensfx-1.0.3.tar`.
    discard

  build:
    setCurrentOwningPackageOverride("openttdOpensfxSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[],
        skipConfigure = true,
        srcPatches = @[writeMakefileCommand(OpensfxMakefile, "src/Makefile")])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
