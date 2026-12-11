## Contract test for the from-source `libadwaitaSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libadwaitaSource from-source recipe":
  test "pins the libadwaita 1.6.10 release tarball":
    let spec = registeredFetchSpec("libadwaitaSource")
    check spec.packageName == "libadwaitaSource"
    check spec.kind == dfkTarball
    check spec.url == LibadwaitaSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibadwaitaSourceHash
    check spec.extractStrip == 1

  test "declares gtk4, fribidi, appstream build deps and library artifact":
    for dep in ["glib2 >=2.76", "gtk4 >=4.15.2", "fribidi", "appstream >=1.0"]:
      check dep in registeredBuildDeps("libadwaitaSource")
    let arts = registeredArtifacts("libadwaitaSource")
    check arts.len == 1
    check arts[0].artifactName == "libAdwaita"
    check arts[0].kind == dakLibrary
