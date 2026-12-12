## Interface and build-step tests for the gbinder-python source recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ../python_module_fixture
import ../python_module_root_guard
import ../python_module_root_test_fixture
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("pythonGbinderSource")
  buildPythonGbinderSourcePackage()
  registeredShellActions("pythonGbinderSource").mapIt(it.command)

suite "pythonGbinderSource source recipe":
  test "pins the upstream 1.3 tag archive":
    let spec = registeredFetchSpec("pythonGbinderSource")
    check spec.url == GbinderPythonSourceUrl
    check spec.url ==
      "https://github.com/waydroid/gbinder-python/archive/refs/tags/1.3.0.tar.gz"
    check spec.hashHex == GbinderPythonSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonGbinderSource")
    check versions.len == 1
    check versions[0].version == GbinderPythonVersion
    check versions[0].version.startsWith("1.3.")
    check versions[0].sourceRevision == GbinderPythonVersion
    check versions[0].sourceRepository == GbinderPythonSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonGbinderSource") ==
      @GbinderPythonNativeBuildDeps
    check registeredBuildDeps("pythonGbinderSource") == @GbinderPythonBuildDeps
    check registeredRuntimeDeps("pythonGbinderSource") ==
      @GbinderPythonBuildDeps
    check "libgbinder >=1.1.56" in registeredBuildDeps("pythonGbinderSource")

  test "cythonizes and compiles with the catalog's setuptools and Cython":
    let commands = buildCommands()
    let compile = commands.filterIt("setup.py build_ext" in it)
    check compile.len == 1
    check pythonModuleRootCopy("python-setuptools", ".",
      "$out/.gbinder-build/pydeps", "python-gbinder") in compile[0]
    check pythonModuleRootCopy("python-cython", ".",
      "$out/.gbinder-build/pydeps", "python-gbinder") in compile[0]
    check "PYTHONPATH=\"$out/.gbinder-build/pydeps\"" in compile[0]
    check "$(python-" notin compile[0].split("cd \"$out")[^1]
    check "--build-lib \"$out/" & GbinderPythonModuleRoot & "\"" in compile[0]
    # Cython writes beside the .pyx, so the build runs on a copy.
    check commands.anyIt("cp -a \"$extracted/.\"" in it)
    check commands.allIt("cd $extracted" notin it)

  test "keeps only the extension module and publishes its root":
    let commands = buildCommands()
    check commands.anyIt("rm -rf \"$out/.gbinder-build\"" == it)
    check commands.anyIt("gbinder*.so" in it and
      "expected one gbinder extension module" in it)
    let artifacts = registeredArtifacts("pythonGbinderSource")
    check artifacts.mapIt(it.artifactName) == @["python-gbinder"]
    check artifacts[0].kind == dakExecutable

when defined(linux):
  suite "python-gbinder module-root command":
    test "prints its own tree through symbolic links, and nothing without one":
      let fixture = newFixtureDir("python-gbinder")
      defer: removeFixtureDir(fixture)
      let faults = rootCommandFaults(probePublishedRootCommand(fixture,
        "pythonGbinderSource", "python-gbinder", buildPythonGbinderSourcePackage))
      check faults.len == 0
      if faults.len > 0:
        echo faults.join("\n")

  suite "pythonGbinderSource module roots on PYTHONPATH":
    proc compileWith(fixture: string;
                     stub: proc (dep: string): StubRoot = nil): (StepRun, string) =
      ## Runs the compile step against fixture setuptools and Cython roots,
      ## with a `python3` that records the `PYTHONPATH` it was given.
      let outDir = fixture / "output prefix"
      let extracted = fixture / "gbinder source"
      createDir(outDir / ".gbinder-build/src")
      let roots = rootFixture(fixture, [
        ("python-setuptools", @[("setuptools/__init__.py", "")]),
        ("python-cython", @[("Cython/__init__.py", "")])], stub)
      let recorded = fixture / "pythonpath seen"
      let toolBin = fixture / "tool bin"
      writeExecutable(toolBin / "python3", "#!/bin/sh\nprintf '%s' " &
        "\"$PYTHONPATH\" > " & quoteShell(recorded) & "\n")
      let compile = buildCommands().filterIt("setup.py build_ext" in it)
      doAssert compile.len == 1
      result[0] = runShellSteps(compile, extracted, outDir,
        roots.pathPrefix & @[toolBin])
      result[1] = if fileExists(recorded): readFile(recorded) else: ""
      doAssert not fileExists(roots.refused)

    test "puts each dependency's own tree on PYTHONPATH":
      let fixture = newFixtureDir("python-gbinder-roots")
      defer: removeFixtureDir(fixture)
      let (run, pythonPath) = compileWith(fixture)
      check run.code == 0
      # Both trees, copied into the build directory, and nothing else.
      let pydeps = fixture / "output prefix/.gbinder-build/pydeps"
      check pythonPath == pydeps
      check listTree(pydeps) == @["Cython", "Cython/__init__.py",
        "setuptools", "setuptools/__init__.py"]

    test "a root that is empty, /, elsewhere or missing stops the step":
      for kind in [srEmpty, srSlash, srOtherTree, srFails, srRelative,
                   srTreeLinkedToSlash]:
        let fixture = newFixtureDir("python-gbinder-bad-root")
        defer: removeFixtureDir(fixture)
        let bad = kind
        let (run, pythonPath) = compileWith(fixture,
          proc (dep: string): StubRoot =
            if dep == "python-cython": bad else: srOwnTree)
        checkpoint $bad
        check run.code != 0
        check "python-gbinder: python-cython printed no module root" in
          run.output
        # setup.py never ran.
        check pythonPath == ""
        check not fileExists(fixture / "pythonpath seen")
