## Contract tests for the ddgr source recipe: the pinned git archive of the
## v2.2 tag and the install layout of the script, man page and completions.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  registeredShellActions("ddgrSource").mapIt(it.command)

suite "ddgrSource source recipe":
  test "pins the commit of the v2.2 tag as a git archive":
    let spec = registeredFetchSpec("ddgrSource")
    check spec.packageName == "ddgrSource"
    check spec.kind == dfkGitArchive
    check spec.url == DdgrGitUrl
    check spec.url == "https://github.com/jarun/ddgr"
    # A commit id, not the tag name: a tag can be moved, a commit cannot.
    check spec.gitRevision == DdgrCommit
    check spec.gitRevision.len == 40
    check spec.hashAlg == dshaSha256
    check spec.hashHex == DdgrArchiveSha256
    check spec.hashHex ==
      "490b9110baa138ed39f95014a01989d92f4e4cb84da705c945e11d1988a84e0b"
    check spec.extractStrip == 0

    let versions = registeredVersions("ddgrSource")
    check versions.len == 1
    check versions[0].version == DdgrVersion
    check versions[0].sourceRevision == "v2.2"
    check versions[0].sourceRepository == DdgrGitUrl

  test "installs a stdlib-only script that runs on the catalog's python3":
    check registeredAuthoredNativeBuildDeps("ddgrSource") == @DdgrNativeBuildDeps
    check registeredRuntimeDeps("ddgrSource") == @DdgrRuntimeDeps
    for dep in registeredNativeBuildDeps("ddgrSource"):
      check not dep.startsWith("gcc")
      check not dep.startsWith("python3")

  test "follows upstream's make install and Nixpkgs' completions":
    let artifacts = registeredArtifacts("ddgrSource")
    check artifacts.mapIt(it.artifactName) == @["ddgr"]
    check artifacts[0].kind == dakExecutable

    let commands = buildCommands()
    check "cp $extracted/ddgr $out/bin/ddgr && chmod 755 $out/bin/ddgr" in commands
    check "cp $extracted/ddgr.1 $out/share/man/man1/ddgr.1" in commands
    check "cp $extracted/README.md $out/share/doc/ddgr/README.md" in commands
    # The completion paths `repro home apply` and the shells read.
    for path in [
      "$out/share/bash-completion/completions/ddgr",
      "$out/share/fish/vendor_completions.d/ddgr.fish",
      "$out/share/zsh/site-functions/_ddgr",
    ]:
      check commands.anyIt(it.startsWith("cp $extracted/auto-completion/") and
        it.endsWith(" " & path))
      check commands[^1].contains(path)
    check commands[^1].startsWith("chmod 644 ")
    # Nothing is written into the extracted source.
    check commands.allIt("cd $extracted" notin it)

    let rows = registeredShellActions("ddgrSource")
    for index, row in rows:
      check row.packageName == "ddgrSource"
      check row.artifactName == "ddgr"
      check row.id == "ddgrSource-ddgr-" & $(index + 1)
