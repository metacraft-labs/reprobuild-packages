## Interface and build-step tests for the ssh-audit source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("sshAuditSource")
  buildSshAuditSourcePackage()
  registeredShellActions("sshAuditSource").mapIt(it.command)

suite "sshAuditSource source recipe":
  test "pins the PyPI 3.9.0 source distribution":
    let spec = registeredFetchSpec("sshAuditSource")
    check spec.url == SshAuditSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/ssh_audit-" & SshAuditVersion & ".tar.gz")
    check spec.hashHex == SshAuditSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sshAuditSource")
    check versions.len == 1
    check versions[0].version == SshAuditVersion
    check versions[0].sourceRevision == "v" & SshAuditVersion
    check versions[0].sourceRepository == SshAuditSourceRepository

  test "runs on python3 alone":
    check registeredAuthoredNativeBuildDeps("sshAuditSource") ==
      @SshAuditNativeBuildDeps
    check registeredBuildDeps("sshAuditSource").len == 0
    check registeredRuntimeDeps("sshAuditSource") == @SshAuditRuntimeDeps

  test "installs the package directory setup.py would build":
    let commands = buildCommands()
    check commands.anyIt(it ==
      "cp -a $extracted/src/ssh_audit $out/" & SshAuditModuleRoot & "/")
    check commands.allIt("setup.py" notin it and "pip" notin it)

  test "the launcher runs the console-script entry point from a file":
    let commands = buildCommands()
    let entry = commands.filterIt(
      it.endsWith("> $out/" & SshAuditModuleRoot & "/ssh-audit"))
    check entry.len == 1
    check "from ssh_audit.ssh_audit import main" in entry[0]
    check "sys.exit(main())" in entry[0]
    let launcher = commands.filterIt(it.endsWith("> $out/bin/ssh-audit"))
    check launcher.len == 1
    check "exec python3 \"$(CDPATH= cd --" in launcher[0]
    check "/../" & SshAuditModuleRoot & "\" && pwd)/ssh-audit\" \"$@\"" in
      launcher[0]
    check "PYTHONPATH" notin launcher[0]
    check commands.anyIt(it == "chmod +x $out/bin/ssh-audit")

  test "the build checks the installed version banner without writing bytecode":
    let commands = buildCommands()
    let probe = commands.filterIt("--help" in it)
    check probe.len == 1
    check "PYTHONDONTWRITEBYTECODE=1 $out/bin/ssh-audit --help" in probe[0]
    check "# ssh-audit v" & SshAuditVersion & ", " in probe[0]

  test "publishes the ssh-audit command":
    let artifacts = registeredArtifacts("sshAuditSource")
    check artifacts.mapIt(it.artifactName) == @["ssh-audit"]
    check artifacts[0].kind == dakExecutable
