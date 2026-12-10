## The `rcm` from-source recipe: the release's generated configure and
## Makefile, with the installed commands relocated after `make install`.
##
## The graph tests read back the pins, the configure command and its shell.
## The relocation tests run the recipe's post-install command over fixture
## commands and then run one through a symlink, which is what makes the
## install tree relocatable. The last suite runs a present build output: it
## links a fixture dotfiles directory into a temporary home directory.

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

proc writeExecutable(path, text: string) =
  createDir(path.parentDir)
  writeFile(path, text)
  setFilePermissions(path, {fpUserRead, fpUserWrite, fpUserExec})

proc relocate(root: string): tuple[output: string, exitCode: int] =
  uncontrolledExecArgvEx(["sh", "-c",
    "REPRO_AUTOTOOLS_INSTALL_ROOT=\"$1\"; " & rcmRelocationCommand(),
    "sh", root])

suite "rcmSource recipe":
  test "pins the release tarball":
    let spec = registeredFetchSpec("rcmSource")
    check spec.url == "https://thoughtbot.github.io/rcm/dist/rcm-1.3.6.tar.gz"
    check spec.url == RcmSourceUrl
    check spec.url.endsWith("/rcm-" & RcmVersion & ".tar.gz")
    check spec.hashHex == RcmSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("rcmSource")
    check versions.len == 1
    check versions[0].version == RcmVersion
    check versions[0].sourceRevision == "v" & RcmVersion
    check versions[0].sourceUrl == RcmSourceUrl
    check versions[0].sourceRepository == RcmSourceRepository

  test "publishes the four commands":
    let artifacts = registeredArtifacts("rcmSource")
    check artifacts.len == RcmCommands.len
    for artifact in artifacts:
      check artifact.packageName == "rcmSource"
      check artifact.kind == dakExecutable
      check artifact.artifactName in RcmCommands

  test "runs on a POSIX shell and the base tools":
    check registeredRuntimeDeps("rcmSource") ==
      @["sh", "coreutils", "sed", "grep", "find", "diff"]
    check "make" in registeredNativeBuildDeps("rcmSource")

  test "configure takes no flags and writes /bin/sh into the shebangs":
    resetBuildActionRegistry()
    buildRcmSourcePackage()
    let configure = configureAction()
    check configure.argValues("argv")[2].endsWith(
      "../src/configure --prefix=/usr && : > .repro-configure.stamp")
    for action in [configure,
                   actionWithPrefix("autotools-make-build-rcmSource-"),
                   actionWithPrefix("autotools-make-install-rcmSource-")]:
      check ("CONFIG_SHELL", "/bin/sh") in action.env

  test "the post-install step relocates the commands":
    resetBuildActionRegistry()
    buildRcmSourcePackage()
    let cleanup = actionWithPrefix("autotools-la-cleanup-rcmSource-")
    check rcmRelocationCommand() in cleanup.argValues("argv")[2]

  test "relocated commands find rcm.sh through a symlink":
    let root = createTempDir("rcm-relocate-", "")
    try:
      let bin = root / "usr" / "bin"
      for command in RcmCommands:
        writeExecutable(bin / command,
          "#!/bin/sh\n\n" & RcmLibLine & "\n. \"$RCM_LIB/rcm.sh\"\n" &
          "echo \"" & command & " $VERSION\"\n")
      createDir(root / "usr" / "share" / "rcm")
      writeFile(root / "usr" / "share" / "rcm" / "rcm.sh",
        "VERSION=\"fixture\"\n")

      let run = relocate(root)
      check run.exitCode == 0
      check run.output == ""
      for command in RcmCommands:
        let text = readFile(bin / command)
        check (RcmLibLine & "\n") notin text
        check text.count(RcmRelocatedLibLine & "\n") == 1

      let links = root / "links"
      createDir(links)
      createSymlink(bin / "rcup", links / "rcup")
      let linked = uncontrolledExecArgvEx([links / "rcup"])
      check linked.exitCode == 0
      check linked.output == "rcup fixture\n"

      # RCM_LIB still overrides the lookup.
      let other = root / "other"
      createDir(other)
      writeFile(other / "rcm.sh", "VERSION=\"override\"\n")
      createSymlink(bin / "lsrc", links / "lsrc")
      let viaOverride = uncontrolledExecCmdEx("RCM_LIB=" & quoteShell(other) &
        " " & quoteShell(links / "lsrc"))
      check viaOverride.exitCode == 0
      check viaOverride.output == "lsrc override\n"
    finally:
      removeDir(root)

  test "relocation fails on a command without the RCM_LIB line":
    let root = createTempDir("rcm-relocate-", "")
    try:
      let bin = root / "usr" / "bin"
      for command in RcmCommands:
        writeExecutable(bin / command, "#!/bin/sh\n\n" & RcmLibLine & "\n")
      writeExecutable(bin / "rcdn", "#!/bin/sh\nRCM_LIB=/somewhere\n")
      let run = relocate(root)
      check run.exitCode != 0
      check "no RCM_LIB line to relocate in rcdn" in run.output
    finally:
      removeDir(root)

suite "rcm build output":
  test "a present build output links a dotfiles directory into a home":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin"
    if not fileExists(built / "rcup"):
      skip("no build output in this checkout; run `repro build packages/source/rcm` first")
    else:
      let version = uncontrolledExecArgvEx([built / "rcup", "-V"])
      check version.exitCode == 0
      check ("rcup (rcm) " & RcmVersion) in version.output
      check readFile(built / "rcup").startsWith("#!/bin/sh\n")

      let root = createTempDir("rcm-home-", "")
      try:
        let home = root / "home"
        let dotfiles = root / "dotfiles"
        createDir(home)
        createDir(dotfiles / "config" / "fixture")
        writeFile(dotfiles / "fixturerc", "export FIXTURE=1\n")
        writeFile(dotfiles / "config" / "fixture" / "settings", "answer = 42\n")
        # Through symlinks in a directory on PATH, as a profile links the
        # commands: `rcup` and `rcdn` run `lsrc` from PATH.
        let links = root / "links"
        createDir(links)
        for command in ["lsrc", "rcup", "rcdn"]:
          createSymlink(built / command, links / command)
        let env = "HOME=" & quoteShell(home) & " RCRC=/dev/null PATH=" &
          quoteShell(links) & ":\"$PATH\" "

        let listed = uncontrolledExecCmdEx(env & quoteShell(links / "lsrc") &
          " -B fixture-host -d " & quoteShell(dotfiles))
        check listed.exitCode == 0
        check (home / ".fixturerc:" & dotfiles / "fixturerc") in listed.output

        let linked = uncontrolledExecCmdEx(env & quoteShell(links / "rcup") &
          " -f -B fixture-host -d " & quoteShell(dotfiles))
        check linked.exitCode == 0
        check symlinkExists(home / ".fixturerc")
        check readFile(home / ".fixturerc") == "export FIXTURE=1\n"
        check readFile(home / ".config" / "fixture" / "settings") ==
          "answer = 42\n"

        let removed = uncontrolledExecCmdEx(env & quoteShell(links / "rcdn") &
          " -B fixture-host -d " & quoteShell(dotfiles))
        check removed.exitCode == 0
        check not symlinkExists(home / ".fixturerc")
        check fileExists(dotfiles / "fixturerc")
      finally:
        removeDir(root)
