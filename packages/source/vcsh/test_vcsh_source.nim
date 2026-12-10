## The `vcsh` from-source recipe: the release's generated configure and
## Makefile, with the tool names configure would otherwise resolve to
## absolute build-host paths set to bare names.
##
## The graph tests read back the pins and the configure command. The last
## suite runs a present build output: it creates a repository whose work tree
## is a temporary home directory and commits a fixture file to it.

import std/[os, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

proc actionWithPrefix(prefix: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id.startsWith(prefix):
      return action
  raise newException(ValueError, "no action id starts with " & prefix)

suite "vcshSource recipe":
  test "pins upstream's release archive":
    let spec = registeredFetchSpec("vcshSource")
    check spec.url == "https://github.com/RichiH/vcsh/releases/download/" &
      "v2.0.10/vcsh-2.0.10.tar.zst"
    check spec.url == VcshSourceUrl
    check spec.url.endsWith("/v" & VcshVersion & "/vcsh-" & VcshVersion &
      ".tar.zst")
    check spec.hashHex == VcshSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The archive wraps its tree in `vcsh-2.0.10/`.
    check spec.extractStrip == 1
    check VcshCommit.len == 40

    let versions = registeredVersions("vcshSource")
    check versions.len == 1
    check versions[0].version == VcshVersion
    check versions[0].sourceRevision == "v" & VcshVersion
    check versions[0].sourceUrl == VcshSourceUrl
    check versions[0].sourceRepository == VcshSourceRepository

  test "publishes the vcsh command and needs git to run it":
    let artifacts = registeredArtifacts("vcshSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "vcshSource"
    check artifacts[0].artifactName == "vcsh"
    check artifacts[0].kind == dakExecutable
    check registeredRuntimeDeps("vcshSource") ==
      @["sh", "git", "sed", "grep", "coreutils"]

  test "configure names the tools by name and runs without autoreconf":
    resetBuildActionRegistry()
    buildVcshSourcePackage()
    let configure = configureAction()
    let script = configure.argValues("argv")[2]
    check script.endsWith("../src/configure --prefix=/usr " &
      "GIT=git SED=sed GREP=grep COMM=comm WC=wc CMP=cmp && " &
      ": > .repro-configure.stamp")
    check "autoreconf" notin script
    for action in [configure,
                   actionWithPrefix("autotools-make-build-vcshSource-"),
                   actionWithPrefix("autotools-make-install-vcshSource-")]:
      check ("CONFIG_SHELL", "/bin/sh") in action.env
    let install = actionWithPrefix("autotools-make-install-vcshSource-")
    check install.argValues("targets") == @["install"]

suite "vcsh build output":
  test "a present build output tracks a fixture file in a home directory":
    let usr = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr"
    let built = usr / "bin" / "vcsh"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/vcsh` first")
    elif uncontrolledFindExe("git").len == 0:
      skip("no git on PATH; vcsh runs git")
    else:
      let script = readFile(built)
      check script.startsWith("#!/bin/sh\n")
      check ("VCSH_VERSION='" & VcshVersion & "'") in script
      check fileExists(usr / "share" / "bash-completion" / "completions" /
        "vcsh")
      check fileExists(usr / "share" / "zsh" / "site-functions" / "_vcsh")

      let version = uncontrolledExecArgvEx([built, "version"])
      check version.exitCode == 0
      check ("vcsh " & VcshVersion) in version.output

      let home = createTempDir("vcsh-home-", "")
      try:
        writeFile(home / ".fixturerc", "export FIXTURE=1\n")
        let env = "HOME=" & quoteShell(home) &
          " XDG_CONFIG_HOME=" & quoteShell(home / ".config") &
          " GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=fixture" &
          " GIT_AUTHOR_EMAIL=fixture@example.invalid" &
          " GIT_COMMITTER_NAME=fixture" &
          " GIT_COMMITTER_EMAIL=fixture@example.invalid "
        let vcsh = env & quoteShell(built) & " "
        let created = uncontrolledExecCmdEx(vcsh & "init fixture")
        check created.exitCode == 0
        check dirExists(home / ".config" / "vcsh" / "repo.d" / "fixture.git")
        let added = uncontrolledExecCmdEx(vcsh & "fixture add .fixturerc")
        check added.exitCode == 0
        let committed = uncontrolledExecCmdEx(vcsh &
          "fixture commit --quiet -m fixture")
        check committed.exitCode == 0
        let listed = uncontrolledExecCmdEx(vcsh & "list-tracked")
        check listed.exitCode == 0
        check ".fixturerc" in listed.output
        let repos = uncontrolledExecCmdEx(vcsh & "list")
        check repos.exitCode == 0
        check repos.output.strip() == "fixture"
      finally:
        removeDir(home)
