## Contract test for the from-source `libyamlSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libyamlSource from-source recipe":
  test "pins the libyaml 0.2.5 release tarball":
    let spec = registeredFetchSpec("libyamlSource")
    check spec.packageName == "libyamlSource"
    check spec.kind == dfkTarball
    check spec.url == LibyamlSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibyamlSourceHash
    check spec.extractStrip == 1

  test "declares shared library artifact":
    let arts = registeredArtifacts("libyamlSource")
    check arts.len == 1
    check arts[0].artifactName == "libYaml"
    check arts[0].kind == dakLibrary
