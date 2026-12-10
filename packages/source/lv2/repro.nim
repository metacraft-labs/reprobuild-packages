## LV2, the audio plugin specification, from the upstream release.
##
## LV2 is the plugin standard of Linux audio. This package installs its C
## headers (`include/lv2/...`), the Turtle vocabularies every plugin and
## host reads (`lib/lv2/*.lv2`), `lv2.pc` (which also tells plugins where to
## install: `lv2dir`) and the `lv2_validate` script.
##
## Source: the release tarball on lv2plug.in. Upstream publishes only a
## detached OpenPGP signature beside it, no checksum file, so the SHA-256
## below was computed over the bytes downloaded from that URL. It equals the
## hash nixpkgs pins for the same release. 1.18.10 is still the newest
## release.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with Meson from its release-tarball realization.
##
## Meson options follow nixpkgs (`pkgs/by-name/lv/lv2`): the example
## plugins, tests and docs are off. With those off the build needs no
## Python, GTK 2, libsndfile or libsamplerate. The spec bundles go to
## Meson's default `<prefix>/<libdir>/lv2`, which with this catalog's
## `libdir=lib` is `/usr/lib/lv2`, a directory on lilv's default search
## path. `old_headers` keeps upstream's default (the URI-style compatibility
## headers are installed), as nixpkgs does. Spack has no lv2 package, and
## nixpkgs exposes no override arguments, so the recipe offers no
## configurables.
##
## `lv2_validate` runs sord's `sord_validate` when it is used; the headers
## and data need nothing at run time, so no runtime dependency is declared.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Lv2Version* = "1.18.10"
  Lv2SourceUrl* = "https://lv2plug.in/spec/lv2-" & Lv2Version & ".tar.xz"
  Lv2SourceHash* =
    "78c51bcf21b54e58bb6329accbb4dae03b2ed79b520f9a01e734bd9de530953f"
  Lv2SourceRepository* = "https://gitlab.com/lv2/lv2"
  Lv2ConfigureOptions* = [
    "plugins=disabled",
    "tests=disabled",
    "docs=disabled",
  ]
  Lv2NativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "python3",
  ]

package lv2Source:
  versions:
    "1.18.10":
      sourceRevision = "v" & Lv2Version
      sourceUrl = Lv2SourceUrl
      sourceRepository = Lv2SourceRepository

  fetch:
    url: Lv2SourceUrl
    sha256: Lv2SourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    ## The project is C; the build compiles a header check.
    "gcc >=11"
    ## Meson runs on it.
    "python3"

  buildDeps:
    discard

  config:
    discard

  files lv2Specification:
    ## The headers, the spec bundles under `lib/lv2/`, `lv2.pc` and
    ## `bin/lv2_validate`.
    discard

  build:
    setCurrentOwningPackageOverride("lv2Source")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @Lv2ConfigureOptions,
        wrapMode = "nofallback")
      discard pkg.files("lv2Specification")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
