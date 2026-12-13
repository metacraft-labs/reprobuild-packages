import std/[os, sequtils, strutils, unittest]
import repro_project_dsl
import ../python_module_fixture
import ./repro

suite "Linux UAPI headers source recipe":
  test "pins the official kernel release archive":
    let spec = registeredFetchSpec("linuxHeadersSource")
    check spec.kind == dfkTarball
    check spec.url == "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.6.142.tar.xz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == "b2f6607a75cd27b2e368cf2d25e1637e1e0da9dfed4cda536658879eee6f2b70"
    check spec.extractStrip == 1

  test "declares the compiler and tools used by headers_install":
    let dependencies = registeredAuthoredNativeBuildDeps("linuxHeadersSource")
    for tool in ["gcc >=11", "make >=4.3", "rsync"]:
      check tool in dependencies

  test "exports the header-prefix discovery tool":
    let artifacts = registeredArtifacts("linuxHeadersSource")
    require artifacts.len == 1
    check artifacts[0].packageName == "linuxHeadersSource"
    check artifacts[0].artifactName == "linux-headers"
    check artifacts[0].kind == dakExecutable

when defined(linux):
  suite "linux-headers command":
    test "prints its own include tree, or nothing and fails":
      let fixture = newFixtureDir("linux-headers-command")
      defer: removeFixtureDir(fixture)
      let outDir = fixture / "output prefix"
      createDir(outDir / "include/linux")
      let steps = registeredShellActions("linuxHeadersSource")
        .mapIt(it.command).filterIt("bin/linux-headers" in it)
      doAssert steps.len == 1
      let run = runShellSteps(steps, fixture / "source", outDir)
      doAssert run.code == 0, run.output
      let expected = expandFilename(outDir / "include") & "\n"
      # Directly, and through a profile symlink.
      let profile = fixture / "profile" / "bin"
      createDir(profile)
      createSymlink(outDir / "bin/linux-headers", profile / "linux-headers")
      # A planted tree beside the link must not be what it prints.
      createDir(fixture / "profile" / "include/linux")
      for command in [outDir / "bin/linux-headers", profile / "linux-headers"]:
        let printed = runProgram([command], mergeStderr = false)
        check printed.code == 0
        check printed.output == expected
      # A copy with no tree beside it prints nothing and fails.
      let copied = fixture / "copied" / "bin"
      createDir(copied)
      copyFileWithPermissions(outDir / "bin/linux-headers",
        copied / "linux-headers")
      let missing = runProgram([copied / "linux-headers"],
        mergeStderr = false)
      check missing.code == 1
      check missing.output == ""

suite "linuxHeadersSource declarations":
  test "declares what the command runs":
    check registeredRuntimeDeps("linuxHeadersSource") == @["readlink"]
