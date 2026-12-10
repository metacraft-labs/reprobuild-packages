## Interface and build-step tests for the prompt_toolkit source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonPromptToolkitSource")
  buildPythonPromptToolkitSourcePackage()
  registeredShellActions("pythonPromptToolkitSource").mapIt(it.command)

suite "pythonPromptToolkitSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonPromptToolkitSource")
    check spec.url == PromptToolkitSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/prompt_toolkit-" & PromptToolkitVersion &
      ".tar.gz")
    check spec.hashHex == PromptToolkitSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonPromptToolkitSource")
    check versions.len == 1
    check versions[0].version == PromptToolkitVersion
    check versions[0].sourceRevision == PromptToolkitVersion
    check versions[0].sourceUrl == PromptToolkitSourceUrl
    check versions[0].sourceRepository == PromptToolkitSourceRepository

  test "declares its copy tools and wcwidth as its only runtime dependency":
    check registeredAuthoredNativeBuildDeps("pythonPromptToolkitSource") ==
      @PromptToolkitNativeBuildDeps
    check registeredBuildDeps("pythonPromptToolkitSource").len == 0
    check registeredRuntimeDeps("pythonPromptToolkitSource") ==
      @PromptToolkitRuntimeDeps

  test "copies the package from the src layout":
    let commands = buildCommands()
    check commands.anyIt(it == "cp -a $extracted/src/prompt_toolkit $out/" &
      PromptToolkitModuleRoot & "/")
    # The egg-info stays behind, so nothing else holds the version.
    check commands.allIt("egg-info" notin it)
    check commands.allIt("setup.py" notin it and "pip" notin it)

  test "replaces the metadata lookup of the version with the literal":
    let commands = buildCommands()
    let init = "$out/" & PromptToolkitModuleRoot &
      "/prompt_toolkit/__init__.py"
    let probe = commands.filterIt(it.startsWith("grep -qF '" &
      PromptToolkitVersionLookup & "' "))
    check probe.len == 1
    check probe[0].contains(init)
    check probe[0].contains("exit 1")
    check commands.anyIt(it == "sed -i 's|" & PromptToolkitVersionLookup &
      "|\"" & PromptToolkitVersion & "\"|' " & init)
    check commands.anyIt(it == "grep -qF 'version = \"" &
      PromptToolkitVersion & "\"' " & init)
    # The probe runs before the substitution, the check after it.
    let probeAt = commands.find(probe[0])
    let sedAt = commands.mapIt(it.startsWith("sed -i ")).find(true)
    check probeAt >= 0
    check sedAt > probeAt

  test "publishes the module-root command":
    let commands = buildCommands()
    check commands.anyIt("> $out/bin/python-prompt-toolkit" in it and
      "../share/python-modules" in it)
    check commands.anyIt(it == "chmod +x $out/bin/python-prompt-toolkit")
    let artifacts = registeredArtifacts("pythonPromptToolkitSource")
    check artifacts.mapIt(it.artifactName) == @["python-prompt-toolkit"]
    check artifacts[0].kind == dakExecutable
