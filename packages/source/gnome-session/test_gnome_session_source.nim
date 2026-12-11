## Contract test for the from-source `gnomeSessionSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "gnomeSessionSource from-source recipe":
  test "pins the GNOME Session 49.3 release tarball":
    let spec = registeredFetchSpec("gnomeSessionSource")
    check spec.packageName == "gnomeSessionSource"
    check spec.kind == dfkTarball
    check spec.url == GnomeSessionSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GnomeSessionSourceHash
    check spec.extractStrip == 1

  test "records version metadata":
    let vs = registeredVersions("gnomeSessionSource")
    check vs.len == 1
    check vs[0].version == "49.3"
    check vs[0].sourceRepository == GnomeSessionSourceRepository

  test "declares pure-GTK4/systemd dependencies and executable artifact":
    for dep in ["glib2 >=2.76", "gnome-desktop >=44", "systemd"]:
      check dep in registeredBuildDeps("gnomeSessionSource")
    let arts = registeredArtifacts("gnomeSessionSource")
    check arts.len == 1
    check arts[0].artifactName == "gnomeSession"
    check arts[0].kind == dakExecutable
