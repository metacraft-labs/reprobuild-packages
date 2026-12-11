## OpenGFX, the free base graphics set for OpenTTD, installed from its
## upstream release.
##
## OpenGFX replaces the original Transport Tycoon Deluxe graphics, so OpenTTD
## runs without the original game's data files.
##
## Source: upstream's release archive `opengfx-8.0-all.zip` on
## cdn.openttd.org. Its SHA-256 is the one upstream publishes beside it
## (`opengfx-8.0-all.zip.sha256sum`, and the release's `manifest.yaml`); the
## bytes downloaded on 2026-12-10 matched it. The zip holds a single
## uncompressed tar, `opengfx-8.0.tar`. The build checks that tar against the
## SHA-256 computed over the bytes extracted on the same day, so what is
## installed is pinned as well as what is fetched.
## Verification: built from this recipe with `repro build`; the install holds
## `usr/share/games/openttd/baseset/opengfx-8.0.tar`.
##
## Why the release and not a source build: OpenGFX's sprites are compiled by
## NML (`nmlc`) and its base-set descriptor needs grfcodec's `grfid` for the
## GRF checksums; the catalog builds neither, and upstream's own release job
## also regenerates sprites with GIMP. Upstream stopped publishing source
## tarballs for base sets after 7.1. The release tar is upstream's generated
## GRF set, and it is installed unmodified.
##
## Install: `usr/share/games/openttd/baseset/opengfx-8.0.tar`. That is
## OpenTTD's data directory on Linux (`GLOBAL_DIR`, `<datadir>/openttd` with
## the data directory `share/games`), and OpenTTD reads base sets from
## uncompressed tars in its `baseset/` subdirectory.
##
## The zip is fetched whole (`dataFile`), because the fetch step extracts
## only tar archives; the build unpacks it with the interpreter's `zipfile`
## module, as `packages/source/python-msgspec` does for a wheel.
##
## Prior art: Nixpkgs `pkgs/by-name/op/openttd-opengfx/package.nix` builds
## 8.0 from the tagged source tree with grfcodec and nml and installs the
## extracted set; its openttd copies the set into its own base-set directory
## when `withOpenGFX` (default true) is set. Here the set stays a package of
## its own that an openttd recipe can name as a run-time dependency. Spack has
## no package.
##
## License: GPL-2.0-only.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpengfxVersion* = "8.0"
  OpengfxSourceUrl* = "https://cdn.openttd.org/opengfx-releases/" &
    OpengfxVersion & "/opengfx-" & OpengfxVersion & "-all.zip"
  OpengfxSourceHash* =
    "43a0c1dabf39cb865394f3a6cc36d4da5c10ecfaaf55652043104806810903be"
  OpengfxSourceRepository* = "https://github.com/OpenTTD/OpenGFX"
  OpengfxTar* = "opengfx-" & OpengfxVersion & ".tar"
  OpengfxTarHash* =
    "9389bcb0807058c80bd95121e978f05d9ef86b4b1bc3ac2da8da8bb02456043c"
  OpengfxBasesetDir* = "usr/share/games/openttd/baseset"
  OpengfxMakefile* = [
    "all: " & OpengfxTar,
    OpengfxTar & ": source",
    "\tpython3 -I -m zipfile -e source .",
    "\techo \"" & OpengfxTarHash & "  " & OpengfxTar & "\" | sha256sum -c -",
    "install: " & OpengfxTar,
    "\tmkdir -p $(DESTDIR)/" & OpengfxBasesetDir,
    "\tcp " & OpengfxTar & " $(DESTDIR)/" & OpengfxBasesetDir & "/" & OpengfxTar,
  ]
  OpengfxNativeBuildDeps* = [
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

package openttdOpengfxSource:
  versions:
    "8.0":
      sourceRevision = OpengfxVersion
      sourceUrl = OpengfxSourceUrl
      sourceRepository = OpengfxSourceRepository

  fetch:
    url: OpengfxSourceUrl
    sha256: OpengfxSourceHash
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
    ## `usr/share/games/openttd/baseset/opengfx-8.0.tar`.
    discard

  build:
    setCurrentOwningPackageOverride("openttdOpengfxSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[],
        skipConfigure = true,
        srcPatches = @[writeMakefileCommand(OpengfxMakefile, "src/Makefile")])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
