## Contract test for the from-source `vteSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "vteSource from-source recipe":
  test "pins the VTE 0.78.7 release tarball":
    let spec = registeredFetchSpec("vteSource")
    check spec.packageName == "vteSource"
    check spec.kind == dfkTarball
    check spec.url == VteSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == VteSourceHash
    check spec.extractStrip == 1

  test "declares GTK4 VTE deps and shared library artifact":
    for dep in ["gtk4 >=4.12", "lz4 >=1.9", "pcre2 >=10.21", "fribidi >=1.0",
                "icu", "systemd"]:
      check dep in registeredBuildDeps("vteSource")
    let arts = registeredArtifacts("vteSource")
    check arts.len == 1
    check arts[0].artifactName == "libVte"
    check arts[0].kind == dakLibrary
