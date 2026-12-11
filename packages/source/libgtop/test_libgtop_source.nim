## Contract test for the from-source `libgtopSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libgtopSource from-source recipe":
  test "pins the libgtop 2.41.5 release tarball":
    let spec = registeredFetchSpec("libgtopSource")
    check spec.packageName == "libgtopSource"
    check spec.kind == dfkTarball
    check spec.url == LibgtopSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibgtopSourceHash
    check spec.extractStrip == 1

  test "declares glib2 dependency and shared library artifact":
    check "glib2 >=2.56" in registeredBuildDeps("libgtopSource")
    let arts = registeredArtifacts("libgtopSource")
    check arts.len == 1
    check arts[0].artifactName == "libGtop"
    check arts[0].kind == dakLibrary
