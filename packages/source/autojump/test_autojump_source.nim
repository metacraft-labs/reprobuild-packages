## Contract test for the `autojumpSource` recipe: the git pin, the declared
## tools and the install steps. It does not replace a real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc installCommands(): seq[string] =
  resetDslPortShellStateForPackage("autojumpSource")
  buildAutojumpSourcePackage()
  registeredShellActions("autojumpSource").mapIt(it.command)

suite "autojumpSource source recipe":
  test "pins the git archive of the release tag's commit":
    let spec = registeredFetchSpec("autojumpSource")
    check spec.packageName == "autojumpSource"
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/wting/autojump.git"
    check spec.gitRevision == "06e082c91805cb022900819b2e0881eeae780d58"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "148bae936cdb4ec81d6d9a8909d2cc84f6f0a60ea6edb9b2fbbeb7bc9f9ae8b4"
    check spec.extractStrip == 0

    let versions = registeredVersions("autojumpSource")
    check versions.len == 1
    check versions[0].version == AutojumpVersion
    check versions[0].sourceRevision == "release-v22.5.3"
    check versions[0].sourceRepository == AutojumpSourceRepository

  test "builds and runs with the catalog's python3":
    check "python3 >=3.9" in registeredAuthoredNativeBuildDeps("autojumpSource")
    check registeredRuntimeDeps("autojumpSource") == @["python3 >=3.9"]
    for tool in ["sh", "mkdir", "cp", "rm", "sed"]:
      check tool in registeredAuthoredNativeBuildDeps("autojumpSource")
      check tool notin registeredRuntimeDeps("autojumpSource")

  test "declares the autojump executable":
    let artifacts = registeredArtifacts("autojumpSource")
    check artifacts.mapIt(it.artifactName) == @["autojump"]
    check artifacts[0].kind == dakExecutable

  test "runs upstream's install.py on a copy of the source":
    let commands = installCommands()
    check commands.anyIt("cp -a $extracted/. $out/.autojump-build/src/" in it)
    let install = commands.filterIt("install.py" in it)
    check install.len == 1
    check install[0].startsWith("cd $out/.autojump-build/src && ")
    check "--force --destdir $out --prefix ''" in install[0]
    check "--zshshare share/zsh/site-functions" in install[0]
    for command in commands:
      check "cd $extracted" notin command

  test "drops the profile script that would name the build directory":
    check installCommands().anyIt(it == "rm -rf $out/etc $out/.autojump-build")

  test "points every script at python3":
    let commands = installCommands()
    let rewrite = commands.filterIt("#!/usr/bin/env python3" in it)
    check rewrite.len == 1
    for file in AutojumpPythonFiles.split(' '):
      check file in rewrite[0]

  test "adds nixpkgs' shell integration copies":
    let commands = installCommands().join("\n")
    check "$out/share/bash-completion/completions/" in commands
    check "autojump.fish $out/share/fish/vendor_conf.d/" in commands
    check "autojump.zsh $out/share/zsh/site-functions/" in commands
