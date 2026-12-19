## Source-from-tarball lz4 1.10.0 recipe (upstream Meson build under build/meson).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Lz4Version* = "1.10.0"
  Lz4SourceUrl* =
    "https://github.com/lz4/lz4/releases/download/v" &
      Lz4Version & "/lz4-" & Lz4Version & ".tar.gz"
  Lz4SourceHash* =
    "537512904744b35e232912055ccf8ec66d768639ff3abe5788d90d792ec5f48b"
  Lz4SourceRepository* = "https://github.com/lz4/lz4"

package lz4Source:
  versions:
    "1.10.0":
      sourceRevision = "v" & Lz4Version
      sourceUrl = Lz4SourceUrl
      sourceRepository = Lz4SourceRepository

  fetch:
    url: Lz4SourceUrl
    sha256: Lz4SourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"

  buildDeps:
    discard

  config:
    discard

  library libLz4:
    discard

  executable lz4:
    discard

  build:
    setCurrentOwningPackageOverride("lz4Source")
    try:
      let pkg = meson_package(
        srcDir = "./src/build/meson",
        configureOptions = @[
          "libdir=lib",
          "programs=true",
          "tests=false",
          "examples=false",
          "ossfuzz=false",
        ])
      discard pkg.library("libLz4")
      discard pkg.executable("lz4")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
