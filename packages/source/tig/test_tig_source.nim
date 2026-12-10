## Contract test for the tig source recipe: what it pins, what it publishes
## and what it depends on. It does not build tig.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "tig source recipe":
  test "pins upstream's release tarball and its published digest":
    let spec = registeredFetchSpec("tigSource")
    check spec.packageName == "tigSource"
    check spec.url ==
      "https://github.com/jonas/tig/releases/download/tig-2.6.1/tig-2.6.1.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "5adeabdcd93aa0423d618da8b878b53482bef6e0e9e1fe224acc0f18031fe91e"
    check spec.extractStrip == 1
    # The constants the header documents are the ones the fetch uses.
    check spec.url == TigUrl
    check spec.hashHex == TigSha256

  test "publishes the tig command":
    let artifacts = registeredArtifacts("tigSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "tigSource"
    check artifacts[0].artifactName == "tig"
    check artifacts[0].kind == dakExecutable

  test "links ncurses and readline, and runs git":
    let build = registeredBuildDeps("tigSource")
    check "ncurses >=6.0" in build
    check "readline >=6.3" in build
    let runtime = registeredRuntimeDeps("tigSource")
    check "git" in runtime
    check "ncurses >=6.0" in runtime
    check "readline >=6.3" in runtime

  test "needs a C compiler and make, not asciidoc or autoreconf":
    let native = registeredNativeBuildDeps("tigSource")
    check "make" in native
    check "gcc >=11" in native
    for dep in native:
      check not dep.startsWith("asciidoc")
      check not dep.startsWith("autoconf")
      check not dep.startsWith("automake")

  test "leaves PCRE out, as Nixpkgs and Spack do":
    check "--without-pcre" in TigConfigureOptions

  test "installs the shipped manual pages, not rebuilt ones":
    check "repro_install: install" in TigInstallRule
    for page in ["doc/tig.1", "doc/tigrc.5", "doc/tigmanual.7"]:
      check page in TigInstallRule
    check "bash-completion/completions/tig" in TigInstallRule
    check "doc-man" notin TigInstallRule
