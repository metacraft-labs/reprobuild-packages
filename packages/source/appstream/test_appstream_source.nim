## Contract test for the from-source `appstreamSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "appstreamSource from-source recipe":
  test "pins the AppStream 1.0.6 release tarball with extractStrip=2":
    let spec = registeredFetchSpec("appstreamSource")
    check spec.packageName == "appstreamSource"
    check spec.kind == dfkTarball
    check spec.url == AppstreamSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == AppstreamSourceHash
    check spec.extractStrip == 2

  test "declares core metadata deps and artifacts":
    for dep in ["glib2 >=2.62", "curl >=7.62", "libxml2", "libyaml >=0.2",
                "libxmlb >=0.3.14", "zstd"]:
      check dep in registeredBuildDeps("appstreamSource")
    let arts = registeredArtifacts("appstreamSource")
    check arts.len == 2
