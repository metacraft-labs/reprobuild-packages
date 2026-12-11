## Contract test for the from-source `geoclueSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "geoclueSource from-source recipe":
  test "pins the geoclue 2.7.2 release tarball":
    let spec = registeredFetchSpec("geoclueSource")
    check spec.packageName == "geoclueSource"
    check spec.kind == dfkTarball
    check spec.url == GeoclueSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GeoclueSourceHash
    check spec.extractStrip == 1

  test "declares glib2 dep and libGeoclue library artifact":
    check "glib2 >=2.74" in registeredBuildDeps("geoclueSource")
    let arts = registeredArtifacts("geoclueSource")
    check arts.len == 1
    check arts[0].artifactName == "libGeoclue"
    check arts[0].kind == dakLibrary
