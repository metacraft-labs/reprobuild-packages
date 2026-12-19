## Contract test for the from-source `upowerSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "upowerSource from-source recipe":
  test "pins the UPower 1.90.7 release tarball":
    let spec = registeredFetchSpec("upowerSource")
    check spec.packageName == "upowerSource"
    check spec.kind == dfkTarball
    check spec.url == UpowerSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == UpowerSourceHash
    check spec.extractStrip == 1

  test "declares libgudev, polkit, systemd deps and artifacts":
    for dep in ["glib2 >=2.66", "libgudev >=238", "polkit >=0.120", "systemd"]:
      check dep in registeredBuildDeps("upowerSource")
    let arts = registeredArtifacts("upowerSource")
    check arts.len == 2
