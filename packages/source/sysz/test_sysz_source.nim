## The `sysz` from-source recipe, and the interface it realizes.
##
## sysz is one bash script, so the recipe is a pinned single-file fetch and
## an install. What a bump could silently break: the URL and the digest
## drifting apart (the URL names a commit, the digest is of that commit's
## script), the file being unpacked as if it were an archive, the command
## being installed under another name (the script prints its own file name
## in `--version`), and fzf, without which the script refuses to start,
## dropping out of the runtime dependencies.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/sysz/repro as syszInterface

suite "sysz source recipe":
  test "pins the 1.4.3 script by commit and digest":
    let spec = registeredFetchSpec("syszSource")
    check spec.url == SyszScriptUrl
    check spec.url.startsWith(
      "https://raw.githubusercontent.com/joehillen/sysz/")
    check SyszCommit in spec.url
    check SyszCommit.len == 40
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SyszScriptSha256
    check spec.hashHex.len == 64

  test "keeps the script as one file instead of unpacking it":
    check registeredFetchSpec("syszSource").kind == dfkDataFile

  test "records the upstream release":
    let versions = registeredVersions("syszSource")
    check versions.len == 1
    check versions[0].version == SyszVersion
    check versions[0].sourceRevision == "1.4.3"
    check versions[0].sourceUrl == SyszScriptUrl
    check versions[0].sourceRepository == SyszRepository

  test "installs the script as an executable named sysz":
    let artifacts = registeredArtifacts("syszSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "syszSource"
    check artifacts[0].artifactName == "sysz"
    check artifacts[0].kind == dakExecutable

    let rows = registeredShellActions("syszSource")
    check rows.len == 1
    check rows[0].artifactName == "sysz"
    check rows[0].command == SyszInstallCommand
    check "$out/bin/sysz" in rows[0].command
    check "chmod 0755" in rows[0].command
    # Upstream's Makefile rewrites the script's version line in place; the
    # released script already carries it, so nothing runs make.
    check "make" notin rows[0].command

  test "needs no compiler or build system":
    check registeredAuthoredNativeBuildDeps("syszSource") ==
      @["sh", "mkdir", "cp", "chmod"]

  test "depends on bash and fzf at run time":
    let deps = registeredRuntimeDeps("syszSource")
    check "bash" in deps
    check "fzf" in deps
    check SyszMinimumFzf == "0.27.1"

suite "sysz interface":
  test "publishes the sysz command and its Nix realization":
    discard syszInterface.sysz
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "sysz":
        found = true
        check pkg.executables.len == 1
        check pkg.executables[0].binaryName == "sysz"
        check pkg.nixProvisioning.len == 1
        check pkg.nixProvisioning[0].executablePath == "bin/sysz"
        # Upstream publishes no compiled binary to pin.
        check pkg.tarballProvisioning.len == 0
    check found
