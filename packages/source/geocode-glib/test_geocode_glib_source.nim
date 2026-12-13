## Contract test for the from-source `geocodeGlibSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "geocodeGlibSource from-source recipe":
  test "pins the geocode-glib 3.26.4 release tarball":
    let spec = registeredFetchSpec("geocodeGlibSource")
    check spec.packageName == "geocodeGlibSource"
    check spec.kind == dfkTarball
    check spec.url == GeocodeGlibSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GeocodeGlibSourceHash
    check spec.extractStrip == 1

  test "declares soup3 deps and library artifact":
    for dep in ["glib2 >=2.56", "json-glib >=1.4", "libsoup3 >=3.0"]:
      check dep in registeredBuildDeps("geocodeGlibSource")
    let arts = registeredArtifacts("geocodeGlibSource")
    check arts.len == 1
    check arts[0].artifactName == "libGeocodeGlib"
    check arts[0].kind == dakLibrary
