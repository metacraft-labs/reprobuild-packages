## The `source-highlight` recipe: GNU Source-highlight 3.1.9 from the GNU
## release tarball, built with Autotools against the catalog's Boost.Regex.

import std/[options, os, sequtils, strtabs, strutils, tempfiles, unittest]

import repro_core/ambient_execution
import repro_project_dsl
import ../source_recipe_paths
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

proc postInstallAction(): BuildActionDef =
  ## The step that runs after `make install`, over the staged tree.
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "export REPRO_AUTOTOOLS_INSTALL_ROOT=" in argv[2]:
      return action
  raise newException(ValueError, "post-install action not found")

when defined(posix):
  type StartVia = enum
    ## How the test starts an installed program.
    svDirect      ## by its path
    svLinkChain   ## through an absolute link to a relative link in a
                  ## profile-style `bin` directory
    svPathLookup  ## by name, from a `bin` directory first on PATH that
                  ## holds only a relative link to it
    svShByName    ## as `sh <name>` from the directory holding it

  # Stands in for an installed program: prints the path it was started by,
  # the data directory it was given and its arguments.
  const StubProgram =
    "#!/bin/sh\n" &
    "printf 'self=%s\\n' \"$0\"\n" &
    "printf 'datadir=%s\\n' \"${SOURCE_HIGHLIGHT_DATADIR-}\"\n" &
    "printf 'arg=%s\\n' \"$@\"\n"

  proc installAndStart(program: string; via: StartVia;
                       dataDir = none(string); installs = 1):
      tuple[code: int, output, expected: string] =
    ## Runs the recipe's post-install step `installs` times over a stub
    ## install tree, then starts the installed `bin/<program>` as `via`
    ## says, with `--version`, and SOURCE_HIGHLIGHT_DATADIR set only to
    ## `dataDir`. `expected` is the tree's own data directory.
    let root = createTempDir("repro-source-highlight-", "")
    defer: removeDir(root)
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = postInstallAction().argValues("argv")[2]
    let marker = "export REPRO_AUTOTOOLS_INSTALL_ROOT=\""
    let start = script.find(marker) + marker.len
    let installRoot = script[start ..< script.find('"', start)]
    doAssert installRoot.len > 0 and not installRoot.isAbsolute, installRoot
    let usr = root / installRoot / "usr"
    createDir(usr / "bin")
    createDir(usr / "share" / "source-highlight")
    writeFile(usr / "share" / "source-highlight" / "outlang.map", "")
    for name in ["source-highlight", "source-highlight-settings",
                 "check-regexp"]:
      writeFile(usr / "bin" / name, StubProgram)
      setFilePermissions(usr / "bin" / name, {fpUserRead, fpUserWrite,
        fpUserExec, fpGroupRead, fpGroupExec, fpOthersRead, fpOthersExec})
    let shell = uncontrolledFindExe("sh")
    doAssert shell.len > 0, "sh is not on PATH"
    for _ in 1 .. installs:
      let install = uncontrolledExecArgvEx([shell, "-ec", script],
        workingDir = root)
      doAssert install.exitCode == 0, install.output

    let installed = usr / "bin" / program
    let fromRoot = relativePath(installed, root)
    for dir in ["profile" / "bin", "lone" / "bin", "shortcuts"]:
      createDir(root / dir)
    createSymlink(".." / ".." / fromRoot, root / "profile" / "bin" / program)
    createSymlink(root / "profile" / "bin" / program,
      root / "shortcuts" / program)
    createSymlink(".." / ".." / fromRoot, root / "lone" / "bin" / program)

    var env = newStringTable(modeCaseSensitive)
    for key, value in envPairs():
      if key != "SOURCE_HIGHLIGHT_DATADIR":
        env[key] = value
    if dataDir.isSome:
      env["SOURCE_HIGHLIGHT_DATADIR"] = dataDir.get
    var argv: seq[string]
    var workingDir = root
    case via
    of svDirect: argv = @[installed]
    of svLinkChain: argv = @[root / "shortcuts" / program]
    of svPathLookup:
      argv = @[shell, "-c", "exec " & program & " \"$@\"", "sh"]
      env["PATH"] = root / "lone" / "bin" & ":" & env.getOrDefault("PATH")
    of svShByName:
      argv = @[shell, program]
      workingDir = usr / "bin"
    let run = uncontrolledExecArgvEx(argv & @["--version"], env = env,
      workingDir = workingDir)
    (run.exitCode, run.output,
     expandFilename(usr / "share" / "source-highlight"))

suite "source-highlight source recipe":
  test "pins the signed GNU release tarball":
    let spec = registeredFetchSpec("sourceHighlightSource")
    check spec.url ==
      "https://ftp.gnu.org/gnu/src-highlite/source-highlight-3.1.9.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "3a7fd28378cb5416f8de2c9e77196ec915145d44e30ff4e0ee8beb3fe6211c91"
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("sourceHighlightSource")
    check versions.len == 1
    check versions[0].version == SourceHighlightVersion

  test "links Boost.Regex from the catalog's boost":
    check registeredBuildDeps("sourceHighlightSource") == @["boost >=1.33.1"]
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = configureAction().argValues("argv")[2]
    # Configure takes Boost's headers and library directory from the
    # catalog Boost's install prefix and links -lboost_regex from there,
    # so a Boost on the environment's library path is not linked instead.
    check (" --with-boost=" & sourcePackageInstallPath("boost", "usr") &
      " ") in script
    check "--with-boost-regex=boost_regex" in script

  test "removes the throw specification C++17 rejects before configure":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = configureAction().argValues("argv")[2]
    check script.startsWith("set -e; sed -i 's/ throw (IOException)//' " &
      "./src/lib/srchilite/fileutil.h ./src/lib/srchilite/fileutil.cc; ")
    check "sed" in registeredAuthoredNativeBuildDeps("sourceHighlightSource")
    check "sed" in configureAction().toolIdentityRefs

  test "keeps configure off a Boost installed on the build host":
    # Configure searches /usr, /usr/local, /opt and /opt/local for a Boost
    # only when it is given no prefix; it is given the catalog Boost's.
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    let script = configureAction().argValues("argv")[2]
    let prefix = sourcePackageInstallPath("boost", "usr")
    check prefix.isAbsolute
    check prefix.endsWith("/usr")
    check script.count(" --with-boost=") == 1
    check (" --with-boost=" & prefix & " ") in script

  test "keeps the configure flags":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    check configureAction().argValues("argv")[2].endsWith(
      "../src/configure --prefix=/usr --disable-static " &
      "--with-boost=" & sourcePackageInstallPath("boost", "usr") & " " &
      "--with-boost-regex=boost_regex " &
      "--with-bash-completion=/usr/share/bash-completion/completions" &
      " && : > .repro-configure.stamp")

  test "declares the utilities libtool and config.status run":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    for tool in ["awk", "diff"]:
      check tool in registeredAuthoredNativeBuildDeps("sourceHighlightSource")
      check tool in configureAction().toolIdentityRefs

  test "publishes the library and the three programs":
    let artifacts = registeredArtifacts("sourceHighlightSource")
    let names = artifacts.mapIt(it.artifactName)
    check names.len == 4
    for name in ["libsourceHighlight", "source-highlight",
        "source-highlight-settings", "check-regexp"]:
      check name in names
    for artifact in artifacts:
      if artifact.artifactName == "libsourceHighlight":
        check artifact.kind == dakLibrary
      else:
        check artifact.kind == dakExecutable

  test "the post-install step declares the tools it runs":
    resetBuildActionRegistry()
    buildSourceHighlightSourcePackage()
    for tool in ["mkdir", "mv", "chmod"]:
      check tool in registeredAuthoredNativeBuildDeps("sourceHighlightSource")
      check tool in postInstallAction().toolIdentityRefs

  test "writes each wrapper with lines the shell can quote":
    # The post-install command passes each line to printf in single quotes.
    for program in SourceHighlightWrappedPrograms:
      let lines = sourceHighlightWrapperLines(program)
      check lines[0] == "#!/bin/sh"
      for line in lines:
        check '\'' notin line
        check '\n' notin line

  when defined(posix):
    test "the installed programs find their data however they are started":
      # Configure's --prefix=/usr compiles /usr/share/source-highlight in as
      # the data directory, and the catalog installs elsewhere. Started by
      # name, the program gets no path to look beside either.
      for program in ["source-highlight", "source-highlight-settings"]:
        for via in [svDirect, svLinkChain, svPathLookup]:
          checkpoint program & " started via " & $via
          let run = installAndStart(program, via)
          check run.code == 0
          check ("datadir=" & run.expected & "\n") in run.output
          check "arg=--version\n" in run.output
          # By its path, so upstream's own look beside the executable finds
          # the same tree.
          check ("self=" & run.expected.parentDir.parentDir / "libexec" /
            program & "\n") in run.output

    test "a data directory the caller sets is kept":
      let run = installAndStart("source-highlight", svLinkChain,
        dataDir = some("/elsewhere/share/source-highlight"))
      check run.code == 0
      check "datadir=/elsewhere/share/source-highlight\n" in run.output

    test "running the post-install step again keeps the program":
      # The step runs again over a staged tree it has wrapped when only the
      # step changes; it must not move the wrapper over the program.
      let run = installAndStart("source-highlight", svDirect, installs = 2)
      check run.code == 0
      check ("datadir=" & run.expected & "\n") in run.output
      check "arg=--version\n" in run.output

    test "started by a bare name, a wrapper exits":
      # `sh source-highlight` gives the wrapper no path to resolve.
      let run = installAndStart("source-highlight", svShByName)
      check run.code == 127
      check "datadir=" notin run.output

    test "check-regexp reads no data files and is not wrapped":
      let run = installAndStart("check-regexp", svDirect)
      check run.code == 0
      check "datadir=\n" in run.output

  test "needs Boost, the C++ runtime and readlink at run time":
    check registeredRuntimeDeps("sourceHighlightSource") ==
      @["boost >=1.33.1", "gcc >=11", "readlink"]
