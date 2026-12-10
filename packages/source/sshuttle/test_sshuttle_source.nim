## Interface and build-step tests for the sshuttle source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("sshuttleSource")
  buildSshuttleSourcePackage()
  registeredShellActions("sshuttleSource").mapIt(it.command)

suite "sshuttleSource source recipe":
  test "pins the PyPI 2.0.0 source distribution":
    let spec = registeredFetchSpec("sshuttleSource")
    check spec.url == SshuttleSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/sshuttle-" & SshuttleVersion & ".tar.gz")
    check spec.hashHex == SshuttleSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sshuttleSource")
    check versions.len == 1
    check versions[0].version == SshuttleVersion
    check versions[0].sourceRevision == "v" & SshuttleVersion
    check versions[0].sourceRepository == SshuttleSourceRepository

  test "declares the interpreter and ssh as its whole runtime":
    check registeredAuthoredNativeBuildDeps("sshuttleSource") ==
      @SshuttleNativeBuildDeps
    check registeredBuildDeps("sshuttleSource").len == 0
    check registeredRuntimeDeps("sshuttleSource") == @SshuttleRuntimeDeps

  test "installs the package directory without a wheel build":
    let commands = buildCommands()
    check commands.anyIt(it ==
      "cp -a $extracted/sshuttle $out/" & SshuttleModuleRoot & "/")
    check commands.allIt("setup.py" notin it and "pip" notin it and
      "hatch" notin it)

  test "the launcher runs the package with -m so the firewall helper can re-run it":
    let commands = buildCommands()
    let launcher = commands.filterIt("> $out/bin/sshuttle" in it)
    check launcher.len == 1
    check "exec python3 -m sshuttle \"$@\"" in launcher[0]
    check "PYTHONPATH=\"$SSHUTTLE_ROOT" in launcher[0]
    check "/../" & SshuttleModuleRoot & "\" && pwd" in launcher[0]
    check commands.anyIt(it == "chmod +x $out/bin/sshuttle")

  test "the build checks the installed version without writing bytecode":
    let commands = buildCommands()
    let probe = commands.filterIt("--version" in it)
    check probe.len == 1
    check "PYTHONDONTWRITEBYTECODE=1 $out/bin/sshuttle --version" in probe[0]
    check "grep -qx '" & SshuttleVersion & "'" in probe[0]

  test "publishes the sshuttle command":
    let artifacts = registeredArtifacts("sshuttleSource")
    check artifacts.mapIt(it.artifactName) == @["sshuttle"]
    check artifacts[0].kind == dakExecutable
