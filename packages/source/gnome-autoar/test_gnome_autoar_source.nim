## Contract test for the from-source `gnomeAutoarSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "gnomeAutoarSource from-source recipe":
  test "pins the gnome-autoar 0.4.5 release tarball":
    let spec = registeredFetchSpec("gnomeAutoarSource")
    check spec.packageName == "gnomeAutoarSource"
    check spec.kind == dfkTarball
    check spec.url == GnomeAutoarSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GnomeAutoarSourceHash
    check spec.extractStrip == 1

  test "declares glib2 and libarchive deps":
    for dep in ["glib2 >=2.56", "libarchive >=3.4"]:
      check dep in registeredBuildDeps("gnomeAutoarSource")
    let arts = registeredArtifacts("gnomeAutoarSource")
    check arts.len == 1
    check arts[0].artifactName == "libGnomeAutoar"
    check arts[0].kind == dakLibrary
