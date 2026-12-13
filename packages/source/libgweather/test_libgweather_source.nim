## Contract test for the from-source `libgweatherSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libgweatherSource from-source recipe":
  test "pins the libgweather 4.4.4 release tarball":
    let spec = registeredFetchSpec("libgweatherSource")
    check spec.packageName == "libgweatherSource"
    check spec.kind == dfkTarball
    check spec.url == LibgweatherSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibgweatherSourceHash
    check spec.extractStrip == 1

  test "declares geocode-glib, libsoup3, libxml2, json-glib deps":
    for dep in ["geocode-glib >=3.26.4", "libsoup3 >=3.0", "libxml2",
                "json-glib >=1.4"]:
      check dep in registeredBuildDeps("libgweatherSource")
    let arts = registeredArtifacts("libgweatherSource")
    check arts.len == 1
    check arts[0].artifactName == "libGweather"
    check arts[0].kind == dakLibrary
