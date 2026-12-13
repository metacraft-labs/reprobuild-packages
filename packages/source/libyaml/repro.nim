## Source-from-tarball libyaml 0.2.5 recipe.
##
## Required by AppStream for YAML metadata parsing (consumed by libadwaita).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibyamlVersion* = "0.2.5"
  LibyamlSourceUrl* =
    "https://github.com/yaml/libyaml/releases/download/" &
      LibyamlVersion & "/yaml-" & LibyamlVersion & ".tar.gz"
  LibyamlSourceHash* =
    "c642ae9b75fee120b2d96c712538bd2cf283228d2337df2cf2988e3c02678ef4"
  LibyamlSourceRepository* = "https://github.com/yaml/libyaml"

package libyamlSource:
  versions:
    "0.2.5":
      sourceRevision = LibyamlVersion
      sourceUrl = LibyamlSourceUrl
      sourceRepository = LibyamlSourceRepository

  fetch:
    url: LibyamlSourceUrl
    sha256: LibyamlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "gcc >=11"
    "make >=4.0"

  buildDeps:
    discard

  config:
    discard

  library libYaml:
    discard

  build:
    setCurrentOwningPackageOverride("libyamlSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[
          "--libdir=/usr/lib",
          "--disable-static",
        ])
      discard pkg.library("libYaml")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
