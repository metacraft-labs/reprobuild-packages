## Contract test for the from-source `gnomeBackgroundsSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "gnomeBackgroundsSource from-source recipe":
  test "pins the GNOME 47.0 release tarball":
    let spec = registeredFetchSpec("gnomeBackgroundsSource")
    check spec.packageName == "gnomeBackgroundsSource"
    check spec.kind == dfkTarball
    check spec.url == GnomeBackgroundsSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GnomeBackgroundsSourceHash
    check spec.extractStrip == 1

  test "records version metadata":
    let vs = registeredVersions("gnomeBackgroundsSource")
    check vs.len == 1
    check vs[0].version == "47.0"
    check vs[0].sourceRepository == GnomeBackgroundsSourceRepository

  test "declares native build tools and asset artifact":
    for tool in ["meson >=0.50", "ninja >=1.10", "gettext"]:
      check tool in registeredAuthoredNativeBuildDeps("gnomeBackgroundsSource")
    check registeredBuildDeps("gnomeBackgroundsSource").len == 0
    let arts = registeredArtifacts("gnomeBackgroundsSource")
    check arts.len == 1
    check arts[0].artifactName == "backgroundAssets"
    check arts[0].kind == dakFiles
