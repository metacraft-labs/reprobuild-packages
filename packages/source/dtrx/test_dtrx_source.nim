## Contract and build-step tests for the dtrx source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "dtrxSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("dtrxSource")
    check spec.url == DtrxSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/dtrx-" & DtrxVersion & ".tar.gz")
    check spec.hashHex == DtrxSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dtrxSource")
    check versions.len == 1
    check versions[0].version == DtrxVersion
    check versions[0].sourceRepository == DtrxSourceRepository

  test "builds a wheel with the catalog's setuptools and packaging":
    let deps = registeredAuthoredNativeBuildDeps("dtrxSource")
    for dep in ["python3 >=3.10", "python-setuptools", "python-packaging"]:
      check dep in deps
    resetDslPortShellStateForPackage("dtrxSource")
    buildDtrxSourcePackage()
    let commands = registeredShellActions("dtrxSource").mapIt(it.command)
    check commands.anyIt("setuptools.build_meta" in it and
      "$(python-setuptools):$(python-packaging)" in it)
    check commands.anyIt("python3 -m zipfile -e" in it and DtrxWheel in it)
    check commands.allIt("setup.py" notin it and "pip " notin it)

  test "keeps the wheel's metadata, which dtrx reads its version from":
    resetDslPortShellStateForPackage("dtrxSource")
    buildDtrxSourcePackage()
    let commands = registeredShellActions("dtrxSource").mapIt(it.command)
    check commands.anyIt(("dtrx-" & DtrxVersion & ".dist-info/METADATA") in it)

  test "writes a relocatable launcher for dtrx.dtrx:main":
    resetDslPortShellStateForPackage("dtrxSource")
    buildDtrxSourcePackage()
    let commands = registeredShellActions("dtrxSource").mapIt(it.command)
    check commands.anyIt("> $out/bin/dtrx" in it and
      "dtrx.dtrx as d" in it and "d.main()" in it and
      ("../" & DtrxModuleRoot) in it)
    check commands.anyIt(it == "chmod +x $out/bin/dtrx")

  test "declares the interpreter and the catalog's archivers for run time":
    check registeredRuntimeDeps("dtrxSource") == @DtrxRuntimeDeps
    check registeredBuildDeps("dtrxSource").len == 0
    check "lhasa" in registeredRuntimeDeps("dtrxSource")

  test "publishes the dtrx command":
    let artifacts = registeredArtifacts("dtrxSource")
    check artifacts.mapIt(it.artifactName) == @["dtrx"]
