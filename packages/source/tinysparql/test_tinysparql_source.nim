## Contract test for the from-source `tinysparqlSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "tinysparqlSource from-source recipe":
  test "pins the TinySPARQL 3.8.2 release tarball":
    let spec = registeredFetchSpec("tinysparqlSource")
    check spec.packageName == "tinysparqlSource"
    check spec.kind == dfkTarball
    check spec.url == TinysparqlSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == TinysparqlSourceHash
    check spec.extractStrip == 1

  test "declares sqlite, icu, json-glib, libsoup3 deps and artifacts":
    for dep in ["glib2 >=2.56", "sqlite", "json-glib >=1.4", "libxml2",
                "icu", "dbus", "libsoup3 >=3.0", "systemd"]:
      check dep in registeredBuildDeps("tinysparqlSource")
    let arts = registeredArtifacts("tinysparqlSource")
    check arts.len == 2
