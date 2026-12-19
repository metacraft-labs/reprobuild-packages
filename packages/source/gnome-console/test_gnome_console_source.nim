## Contract test for the from-source `gnomeConsoleSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "gnomeConsoleSource from-source recipe":
  test "pins the gnome-console 47.2.1 release tarball":
    let spec = registeredFetchSpec("gnomeConsoleSource")
    check spec.packageName == "gnomeConsoleSource"
    check spec.kind == dfkTarball
    check spec.url == GnomeConsoleSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GnomeConsoleSourceHash
    check spec.extractStrip == 1

  test "declares libadwaita, vte, libgtop deps and kgx executable":
    for dep in ["gtk4 >=4.14", "libadwaita >=1.6", "vte >=0.77",
                "libgtop >=2.40", "gsettings-desktop-schemas >=47"]:
      check dep in registeredBuildDeps("gnomeConsoleSource")
    let arts = registeredArtifacts("gnomeConsoleSource")
    check arts.len == 1
    check arts[0].artifactName == "kgx"
    check arts[0].kind == dakExecutable
