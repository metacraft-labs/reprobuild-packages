## The `stow` from-source recipe: GNU Stow's generated configure and
## Makefile, with the installed scripts relocated after `make install`.
##
## The graph tests read back the pins and the flags. The relocation test runs
## the recipe's Perl program over fixture scripts shaped like the two that
## `make install` writes, then runs the result through a symlink, which is
## what makes the install tree relocatable. The last suite runs a present
## build output: it stows a fixture package into a temporary home directory
## and unstows it again.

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

suite "stowSource recipe":
  test "pins the GNU release tarball":
    let spec = registeredFetchSpec("stowSource")
    check spec.url == "https://ftp.gnu.org/gnu/stow/stow-2.4.1.tar.bz2"
    check spec.url == StowSourceUrl
    check spec.url.endsWith("/stow-" & StowVersion & ".tar.bz2")
    check spec.hashHex == StowSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tarball wraps its tree in `stow-2.4.1/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("stowSource")
    check versions.len == 1
    check versions[0].version == StowVersion
    check versions[0].sourceRevision == "v" & StowVersion
    check versions[0].sourceUrl == StowSourceUrl
    check versions[0].sourceRepository == StowSourceRepository

  test "publishes stow and chkstow":
    let artifacts = registeredArtifacts("stowSource")
    check artifacts.len == 2
    for artifact in artifacts:
      check artifact.packageName == "stowSource"
      check artifact.kind == dakExecutable
      check artifact.artifactName in StowCommands

  test "builds with Perl and runs on Perl through env":
    let native = registeredNativeBuildDeps("stowSource")
    check "perl >=5.8.9" in native
    check "make" in native
    let runtime = registeredRuntimeDeps("stowSource")
    check runtime == @["perl >=5.8.9", "env"]

  test "configure installs the modules under share/perl5":
    resetBuildActionRegistry()
    buildStowSourcePackage()
    let argv = configureAction().argValues("argv")
    check argv[2].endsWith("../src/configure --prefix=/usr " &
      "--with-pmdir=/usr/share/perl5 && : > .repro-configure.stamp")

  test "install leaves the shared info index out":
    resetBuildActionRegistry()
    buildStowSourcePackage()
    let install = actionWithPrefix("autotools-make-install-stowSource-")
    check install.argValues("targets") == @["install"]
    check "AM_UPDATE_INFO_DIR=no" in install.argValues("vars")

  test "configure first rewrites the Makefile's racing mkdir rules":
    resetBuildActionRegistry()
    buildStowSourcePackage()
    let script = configureAction().argValues("argv")[2]
    let patchAt = script.find(StowVpathMkdirPatch)
    check patchAt >= 0
    check patchAt < script.find("../src/configure ")

  test "the rewrite makes every vpath mkdir rule race-free, and fails on none":
    let root = createTempDir("stow-vpath-mkdir-", "")
    try:
      let makefileIn = root / "src" / "Makefile.in"
      createDir(makefileIn.parentDir)
      # The rules of upstream's Makefile.in, reduced to their mkdir lines.
      let rules =
        "bin/stow:\n\t[ -d bin ] || mkdir bin # required in vpath mode\n" &
        "bin/chkstow:\n\t@[ -d bin ] || mkdir bin # required in vpath mode\n" &
        "lib/Stow.pm:\n\t@[ -d lib ] || mkdir lib # required in vpath mode\n" &
        "lib/Stow/Util.pm:\n" &
        "\t@[ -d lib/Stow ] || mkdir -p lib/Stow # required in vpath mode\n"
      writeFile(makefileIn, rules)
      # Twice: a configure step that runs again finds nothing more to do.
      for _ in 1 .. 2:
        let patched = uncontrolledExecCmdEx(
          "set -e; " & StowVpathMkdirPatch, workingDir = root)
        check patched.exitCode == 0
      check readFile(makefileIn) ==
        "bin/stow:\n\t$(MKDIR_P) bin # required in vpath mode\n" &
        "bin/chkstow:\n\t@$(MKDIR_P) bin # required in vpath mode\n" &
        "lib/Stow.pm:\n\t@$(MKDIR_P) lib # required in vpath mode\n" &
        "lib/Stow/Util.pm:\n" &
        "\t@[ -d lib/Stow ] || mkdir -p lib/Stow # required in vpath mode\n"

      writeFile(makefileIn, "bin/stow:\n\tmkdir -p bin\n")
      let unmatched = uncontrolledExecCmdEx(
        "set -e; " & StowVpathMkdirPatch & "; echo continued",
        workingDir = root)
      check unmatched.exitCode != 0
      check "continued" notin unmatched.output
      check "were not rewritten" in unmatched.output
    finally:
      removeDir(root)

  test "the post-install step runs the relocation program":
    resetBuildActionRegistry()
    buildStowSourcePackage()
    let cleanup = actionWithPrefix("autotools-la-cleanup-stowSource-")
    let argv = cleanup.argValues("argv")
    check argv.len == 3
    check stowRelocationCommand() in argv[2]
    check "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin\"" in argv[2]

  test "relocation rewrites both scripts and loads the modules beside them":
    let perl = uncontrolledFindExe("perl")
    if perl.len == 0:
      skip("no perl on PATH to run the relocation program with")
    else:
      let root = createTempDir("stow-relocate-", "")
      try:
        let bin = root / "usr" / "bin"
        # `make install` writes the building Perl's absolute path into both
        # shebangs, and a `use lib` line naming the module directory when
        # that directory is not in the building Perl's own @INC.
        writeExecutable(bin / "stow",
          "#!/build/perl/bin/perl\n\nuse strict;\nuse warnings;\n\n" &
          "use lib \"/usr/share/perl5\";\nuse Stow;\n" &
          "use Stow::Util qw(parent error);\n" &
          "print \"stow loaded \", Stow::where(), \"\\n\";\n")
        writeExecutable(bin / "chkstow",
          "#!/build/perl/bin/perl\n\nuse strict;\nuse warnings;\n" &
          "print \"chkstow ran\\n\";\n")
        let modules = root / "usr" / "share" / "perl5"
        createDir(modules / "Stow")
        writeFile(modules / "Stow.pm",
          "package Stow;\nsub where { 'beside the script' }\n1;\n")
        writeFile(modules / "Stow" / "Util.pm",
          "package Stow::Util;\nsub import {}\n1;\n")

        let run = uncontrolledExecArgvEx(["sh", "-c",
          "REPRO_AUTOTOOLS_INSTALL_ROOT=\"$1\"; " & stowRelocationCommand(),
          "sh", root])
        check run.exitCode == 0
        check run.output == ""

        let stowText = readFile(bin / "stow")
        check stowText.startsWith("#!/usr/bin/env perl\n")
        check "use lib \"/usr/share/perl5\";" notin stowText
        check ("use FindBin;\nuse lib \"$FindBin::RealBin/../share/perl5\";" &
          "\nuse Stow;\n") in stowText
        check readFile(bin / "chkstow").startsWith("#!/usr/bin/env perl\n")
        check fpUserExec in getFilePermissions(bin / "stow")

        # Through a symlink in another directory, as a profile links it.
        let links = root / "links"
        createDir(links)
        createSymlink(bin / "stow", links / "stow")
        let stowRun = uncontrolledExecArgvEx([links / "stow"])
        check stowRun.exitCode == 0
        check stowRun.output == "stow loaded beside the script\n"
        let chkstowRun = uncontrolledExecArgvEx([bin / "chkstow"])
        check chkstowRun.exitCode == 0
        check chkstowRun.output == "chkstow ran\n"
      finally:
        removeDir(root)

  test "relocation also handles a script without a use lib line":
    # A building Perl whose @INC already holds the module directory (a
    # distribution Perl and /usr/share/perl5) gets an empty line instead.
    let perl = uncontrolledFindExe("perl")
    if perl.len == 0:
      skip("no perl on PATH to run the relocation program with")
    else:
      let root = createTempDir("stow-relocate-", "")
      try:
        let bin = root / "usr" / "bin"
        writeExecutable(bin / "stow",
          "#!/usr/bin/perl\nuse strict;\n\nuse Stow;\n")
        writeExecutable(bin / "chkstow", "#!/usr/bin/perl\nuse strict;\n")
        let run = uncontrolledExecArgvEx(["sh", "-c",
          "REPRO_AUTOTOOLS_INSTALL_ROOT=\"$1\"; " & stowRelocationCommand(),
          "sh", root])
        check run.exitCode == 0
        check readFile(bin / "stow") ==
          "#!/usr/bin/env perl\nuse strict;\n\nuse FindBin;\n" &
          "use lib \"$FindBin::RealBin/../share/perl5\";\nuse Stow;\n"
      finally:
        removeDir(root)

suite "stow build output":
  test "a present build output stows a fixture package into a home directory":
    let built = currentSourcePath.parentDir / ".repro" / "output" /
      "install" / "usr" / "bin" / "stow"
    if not fileExists(built):
      skip("no build output in this checkout; run `repro build packages/source/stow` first")
    else:
      let version = uncontrolledExecArgvEx([built, "--version"])
      check version.exitCode == 0
      check ("stow (GNU Stow) version " & StowVersion) in version.output

      let root = createTempDir("stow-home-", "")
      try:
        let stowDir = root / "dotfiles"
        let home = root / "home"
        createDir(home)
        createDir(stowDir / "shell" / ".config" / "fixture")
        writeFile(stowDir / "shell" / ".fixturerc", "export FIXTURE=1\n")
        writeFile(stowDir / "shell" / ".config" / "fixture" / "settings",
          "answer = 42\n")

        let stowed = uncontrolledExecArgvEx([built, "--verbose=1", "-d",
          stowDir, "-t", home, "shell"])
        check stowed.exitCode == 0
        check symlinkExists(home / ".fixturerc")
        check symlinkExists(home / ".config")
        check readFile(home / ".fixturerc") == "export FIXTURE=1\n"
        check readFile(home / ".config" / "fixture" / "settings") ==
          "answer = 42\n"

        let checked = uncontrolledExecArgvEx([built.parentDir / "chkstow",
          "--target=" & home, "--badlinks"])
        check checked.exitCode == 0
        check checked.output.strip() == ""

        let unstowed = uncontrolledExecArgvEx([built, "-D", "-d", stowDir,
          "-t", home, "shell"])
        check unstowed.exitCode == 0
        check not symlinkExists(home / ".fixturerc")
        check not symlinkExists(home / ".config")
        check fileExists(stowDir / "shell" / ".fixturerc")
      finally:
        removeDir(root)
