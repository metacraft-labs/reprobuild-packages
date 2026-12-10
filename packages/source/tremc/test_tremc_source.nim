## Contract tests for the tremc source recipe: the pinned git archive of the
## 0.9.6 tag and the layout of upstream's `make install`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  registeredShellActions("tremcSource").mapIt(it.command)

suite "tremcSource source recipe":
  test "pins the commit of the 0.9.6 tag as a git archive":
    let spec = registeredFetchSpec("tremcSource")
    check spec.packageName == "tremcSource"
    check spec.kind == dfkGitArchive
    check spec.url == TremcGitUrl
    check spec.url == "https://github.com/tremc/tremc"
    check spec.gitRevision == TremcCommit
    check spec.gitRevision.len == 40
    check spec.hashAlg == dshaSha256
    check spec.hashHex == TremcArchiveSha256
    check spec.hashHex ==
      "52508dcb0d5bfa68b30d3ebb552b2ab3ca256dc8055676ccd503510c8bd1b912"
    check spec.extractStrip == 0

    let versions = registeredVersions("tremcSource")
    check versions.len == 1
    check versions[0].version == TremcVersion
    check versions[0].sourceRevision == "0.9.6"
    check versions[0].sourceRepository == TremcGitUrl

  test "installs a stdlib-only script that runs on the catalog's python3":
    check registeredAuthoredNativeBuildDeps("tremcSource") == @TremcNativeBuildDeps
    check registeredRuntimeDeps("tremcSource") == @TremcRuntimeDeps
    # The optional IPy, pyperclip and geoip2 modules are not in the
    # catalog; the plain script is what this recipe realizes.
    for dep in registeredNativeBuildDeps("tremcSource") &
        registeredRuntimeDeps("tremcSource"):
      check not dep.startsWith("gcc")
      check "pyperclip" notin dep
      check "xclip" notin dep

  test "follows upstream's make install layout":
    let artifacts = registeredArtifacts("tremcSource")
    check artifacts.mapIt(it.artifactName) == @["tremc"]
    check artifacts[0].kind == dakExecutable

    let commands = buildCommands()
    check "cp $extracted/tremc $out/bin/tremc && chmod 755 $out/bin/tremc" in commands
    check "cp $extracted/tremc.1 $out/share/man/man1/tremc.1" in commands
    for path in [
      "$out/share/bash-completion/completions/tremc",
      "$out/share/zsh/site-functions/_tremc",
    ]:
      check commands.anyIt(it.startsWith("cp $extracted/completion/") and
        it.endsWith(" " & path))
      check commands[^1].contains(path)
    check commands[^1].startsWith("chmod 644 ")
    check commands.allIt("cd $extracted" notin it)

    let rows = registeredShellActions("tremcSource")
    for index, row in rows:
      check row.packageName == "tremcSource"
      check row.artifactName == "tremc"
      check row.id == "tremcSource-tremc-" & $(index + 1)
