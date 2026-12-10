## Interface and build-step tests for the git-extras source recipe.
##
## Upstream's Makefile installs as its DEFAULT target and asks questions
## when a git alias clashes with a command, so how the recipe calls it
## matters as much as what it fetches. Both are read back here.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("gitExtrasSource")
  buildGitExtrasSourcePackage()
  registeredShellActions("gitExtrasSource").mapIt(it.command)

suite "gitExtrasSource source recipe":
  test "pins the upstream 7.5.0 tag archive":
    let spec = registeredFetchSpec("gitExtrasSource")
    check spec.url ==
      "https://github.com/tj/git-extras/archive/refs/tags/7.5.0.tar.gz"
    check spec.hashHex ==
      "bcfe0eabdccc806e53a10130fed6fb02373720ddeb670eecc5cc84d041d79880"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The archive wraps its tree in one `git-extras-7.5.0` directory.
    check spec.extractStrip == 1

    let versions = registeredVersions("gitExtrasSource")
    check versions.len == 1
    check versions[0].version == GitExtrasVersion
    check versions[0].sourceRevision == GitExtrasVersion
    check versions[0].sourceRepository == GitExtrasSourceRepository

  test "declares the install's tools and what the scripts run with":
    check registeredAuthoredNativeBuildDeps("gitExtrasSource") ==
      @GitExtrasNativeBuildDeps
    # `sh` selects the custom-shell convention; `column` (util-linux) is
    # what upstream's dependency check refuses to install without.
    check "sh" in GitExtrasNativeBuildDeps
    check "column" in GitExtrasNativeBuildDeps
    # The tool, not the catalog's util-linux identity, which is its
    # libraries and has no realization as a tool.
    check "util-linux" notin GitExtrasNativeBuildDeps
    check registeredRuntimeDeps("gitExtrasSource") == @GitExtrasRuntimeDeps
    # Nothing is compiled.
    for dep in GitExtrasNativeBuildDeps:
      check not dep.startsWith("gcc")

  test "runs upstream's install on a scratch copy, without prompting":
    let commands = buildCommands()
    let install = commands.filterIt("make install" in it)
    check install.len == 1
    check install[0].startsWith("cd " & GitExtrasScratch & "/src && ")
    check "SKIP_CONFLICT_CHECK=yes" in install[0]
    check "TMPDIR=" & GitExtrasScratch & "/tmp" in install[0]
    check "PREFIX=$out" in install[0]
    # Completions under share/, as nixpkgs and Fedora install them.
    check "SYSCONFDIR=$out/share" in install[0]
    # The extracted source stays read-only; the copy is removed.
    check commands.anyIt("cp -a $extracted/. " & GitExtrasScratch & "/src/" in it)
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf " & GitExtrasScratch)

  test "installs the zsh and fish completions upstream only mentions":
    let commands = buildCommands()
    check commands.anyIt(
      "$extracted/etc/git-extras-completion.zsh $out/share/zsh/site-functions/_git_extras" in it)
    check commands.anyIt(
      "$extracted/etc/git-extras.fish $out/share/fish/vendor_completions.d/git-extras.fish" in it)

  test "the build checks the installed scripts report the pinned version":
    let commands = buildCommands()
    let versionCheck = commands.filterIt("--version" in it)
    check versionCheck.len == 1
    check "bash $out/bin/git-extras --version" in versionCheck[0]
    check "= " & GitExtrasVersion in versionCheck[0]

  test "publishes the git-extras command":
    let artifacts = registeredArtifacts("gitExtrasSource")
    check artifacts.mapIt(it.artifactName) == @["git-extras"]
    check artifacts[0].kind == dakExecutable
