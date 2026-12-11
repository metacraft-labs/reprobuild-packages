## Contract test for the from-source `libportalSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libportalSource from-source recipe":
  test "pins the libportal 0.9.1 release tarball":
    let spec = registeredFetchSpec("libportalSource")
    check spec.packageName == "libportalSource"
    check spec.kind == dfkTarball
    check spec.url == LibportalSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibportalSourceHash
    check spec.extractStrip == 1

  test "declares glib2 and gtk4 deps":
    for dep in ["glib2 >=2.58", "gtk4 >=4.12"]:
      check dep in registeredBuildDeps("libportalSource")
    let arts = registeredArtifacts("libportalSource")
    check arts.len == 1
    check arts[0].artifactName == "libPortal"
    check arts[0].kind == dakLibrary
