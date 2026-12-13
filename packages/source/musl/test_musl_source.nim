import std/[os, strutils, unittest]

import repro_core/ambient_execution
import repro_project_dsl
import ../python_module_fixture
import ./repro

suite "muslSource recipe":
  test "pins the canonical musl 1.2.6 release":
    let spec = registeredFetchSpec("muslSource")
    check spec.url == "https://musl.libc.org/releases/musl-1.2.6.tar.gz"
    check spec.hashHex ==
      "d585fd3b613c66151fc3249e8ed44f77020cb5e6c1e635a616d3f9f82460512a"
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 1

  test "exposes the compiler wrapper":
    let artifacts = registeredArtifacts("muslSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "musl"
    check artifacts[0].kind == dakExecutable

  test "records the upstream version metadata":
    let versions = registeredVersions("muslSource")
    check versions.len == 1
    check versions[0].version == "1.2.6"
    check versions[0].sourceRevision == "v1.2.6"
    check versions[0].sourceRepository ==
      "https://git.musl-libc.org/cgit/musl"

when defined(linux):
  # `env` by its own name: a multi-call coreutils behind a symbolic
  # link reads its applet from argv[0].
  let envProgram = uncontrolledFindExe("env", followSymlinks = false)
  suite "musl-gcc wrapper":
    proc install(fixture: string): string =
      ## Writes the wrapper with the recipe's patch step and installs it as
      ## the recipe's Makefile does, beside a fixture specs file; returns
      ## the install root.
      let source = fixture / "musl source"
      createDir(source / "src/tools")
      let wrote = runProgram([shellPath(), "-c", MuslGccWrapperPatch],
        workingDir = source)
      doAssert wrote.code == 0, wrote.output
      result = fixture / "install root"
      createDir(result / "usr/bin")
      copyFileWithPermissions(source / "src/tools/repro-musl-gcc",
        result / "usr/bin/musl-gcc")
      setFilePermissions(result / "usr/bin/musl-gcc",
        getFilePermissions(result / "usr/bin/musl-gcc") + {fpUserExec})
      writeTree(result, {"usr/lib/musl-gcc.specs": "# fixture specs\n"})

    proc fakeGcc(fixture: string): string =
      ## A `REALGCC` that prints its arguments.
      result = fixture / "tools/gcc"
      writeExecutable(result, "#!/bin/sh\nprintf '%s\\n' \"$@\"\n")

    test "names its own install root through a profile symlink":
      let fixture = newFixtureDir("musl-wrapper")
      defer: removeFixtureDir(fixture)
      let root = install(fixture)
      # A profile links the wrapper and has a specs file of its own.
      let profile = fixture / "profile"
      createDir(profile / "usr/bin")
      createSymlink(root / "usr/bin/musl-gcc", profile / "usr/bin/musl-gcc")
      writeTree(profile, {"usr/lib/musl-gcc.specs": "# planted\n"})
      let ran = runProgram([envProgram, "REALGCC=" & fakeGcc(fixture),
        profile / "usr/bin/musl-gcc", "-c", "x.c"], workingDir = fixture)
      let physical = expandFilename(root)
      check ran.code == 0
      check ran.output == "--sysroot=" & physical & "\n-c\nx.c\n-specs\n" &
        physical & "/usr/lib/musl-gcc.specs\n"

    test "a wrapper with no install root beside it refuses to run":
      let fixture = newFixtureDir("musl-wrapper-copy")
      defer: removeFixtureDir(fixture)
      let root = install(fixture)
      let copied = fixture / "copied/usr/bin"
      createDir(copied)
      copyFileWithPermissions(root / "usr/bin/musl-gcc", copied / "musl-gcc")
      let ran = runProgram([envProgram, "REALGCC=" & fakeGcc(fixture),
        copied / "musl-gcc", "x.c"], workingDir = fixture)
      check ran.code == 127
      check "musl-gcc: no installed tree beside" in ran.output
      check "--sysroot" notin ran.output

suite "muslSource declarations":
  test "declares what the wrapper runs":
    check registeredRuntimeDeps("muslSource") == @["readlink"]
