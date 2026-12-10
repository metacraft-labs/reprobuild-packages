## Interface and graph-shape tests for the libxml2 Python binding recipe.

import std/[sequtils, strutils, unittest]

when defined(reproProviderMode):
  import std/os
  import repro_core

import repro_project_dsl

import ./repro

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let text = action.call.arguments.mapIt(it.encodedValue).join(" ")
    if "/configure" in text and "--prefix=" in text:
      result.add(text)

suite "pythonLibxml2Source source recipe":
  test "pins the libxml2 release tarball":
    let spec = registeredFetchSpec("pythonLibxml2Source")
    check spec.url == PythonLibxml2SourceUrl
    check spec.hashHex == PythonLibxml2SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonLibxml2Source")
    check versions.len == 1
    check versions[0].version == PythonLibxml2Version
    check versions[0].sourceRevision == "v" & PythonLibxml2Version
    check versions[0].sourceUrl == PythonLibxml2SourceUrl
    check versions[0].sourceRepository == PythonLibxml2SourceRepository

  test "declares the interpreter it builds the module for":
    check registeredAuthoredNativeBuildDeps("pythonLibxml2Source") ==
      @PythonLibxml2NativeBuildDeps
    check registeredBuildDeps("pythonLibxml2Source") == @PythonLibxml2BuildDeps
    check registeredRuntimeDeps("pythonLibxml2Source") ==
      @PythonLibxml2RuntimeDeps

  test "configures libxml2 with its Python binding":
    resetBuildActionRegistry()
    buildPythonLibxml2SourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    check "--with-python" in scripts[0]
    check "--without-python" notin scripts[0]

  test "byte-compiles at install time with hash-based pyc files":
    resetBuildActionRegistry()
    buildPythonLibxml2SourcePackage()
    var makeEdges = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      inc makeEdges
      check ("SOURCE_DATE_EPOCH", "315532800") in action.env
    check makeEdges > 0

  test "publishes the module as a files collection":
    let artifacts = registeredArtifacts("pythonLibxml2Source")
    check artifacts.mapIt(it.artifactName) == @["pythonLibxml2Modules"]
    check artifacts[0].packageName == "pythonLibxml2Source"

  when defined(reproProviderMode):
    proc dummyRequest(projectRoot: string): ProviderGraphRequest =
      ProviderGraphRequest(
        kind: prkGraphInvocation,
        providerArtifactId: "test-provider",
        entryPointId: "pythonLibxml2Source.root",
        entryPointBodyHash: "test-body",
        reason: girExplicitUserRequest,
        arguments: projectRoot,
        namespace: "project")

    test "mirrors the install tree, which itstool reads the module from":
      let projectRoot = currentSourcePath.parentDir
      let pkg = PackageDef(
        packageName: "pythonLibxml2Source",
        sourceFile: projectRoot / "repro.nim",
        hasDevEnv: false,
        devEnvBodyHash: "",
        toolUses: @[])
      let fragment = buildPackageFragment(
        pkg,
        dummyRequest(projectRoot),
        proc() = buildPythonLibxml2SourcePackage(),
        includeDefault = false)
      var mirrors = 0
      for node in fragment.nodes:
        if node.kind == gnkAction:
          let action = decodeBuildActionPayload(toBytes(node.payload))
          if action.id == "install-mirror-pythonLibxml2Source":
            inc mirrors
      check mirrors == 1
