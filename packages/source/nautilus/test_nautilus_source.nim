## Contract test for the from-source `nautilusSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "nautilusSource from-source recipe":
  test "pins the Nautilus 47.6 release tarball":
    let spec = registeredFetchSpec("nautilusSource")
    check spec.packageName == "nautilusSource"
    check spec.kind == dfkTarball
    check spec.url == NautilusSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == NautilusSourceHash
    check spec.extractStrip == 1

  test "declares gtk4, libadwaita, gnome-autoar, libportal, tinysparql deps":
    for dep in ["gtk4 >=4.15.2", "libadwaita >=1.6", "gnome-desktop >=44",
                "gnome-autoar >=0.4.4", "libportal >=0.7", "tinysparql >=3.8"]:
      check dep in registeredBuildDeps("nautilusSource")
    let arts = registeredArtifacts("nautilusSource")
    check arts.len == 1
    check arts[0].artifactName == "nautilus"
    check arts[0].kind == dakExecutable
