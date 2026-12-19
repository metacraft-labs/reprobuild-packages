## Contract test for the from-source `libnotifySource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libnotifySource from-source recipe":
  test "pins the libnotify 0.8.9 release tarball":
    let spec = registeredFetchSpec("libnotifySource")
    check spec.packageName == "libnotifySource"
    check spec.kind == dfkTarball
    check spec.url == LibnotifySourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == LibnotifySourceHash
    check spec.extractStrip == 1

  test "declares glib2, gdk-pixbuf deps and artifacts":
    for dep in ["glib2 >=2.62", "gdk-pixbuf >=2.40"]:
      check dep in registeredBuildDeps("libnotifySource")
    let arts = registeredArtifacts("libnotifySource")
    check arts.len == 2
