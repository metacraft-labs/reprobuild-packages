## The `gyp` recipe's launcher, built from the recipe's own step against a
## fixture tree and run the ways a user reaches it.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_project_dsl

import ../python_module_fixture
import ./repro

when defined(linux):
  suite "gyp launcher":
    proc install(fixture: string): string =
      ## Runs the recipe's step over a fixture `pylib`; returns `$out`.
      result = fixture / "output prefix"
      let extracted = fixture / "gyp source"
      writeTree(extracted, {
        "pylib/gyp/__init__.py":
          "import os, random, sys\n" &
          "def script_main():\n" &
          "    print('gyp from ' + os.path.dirname(os.path.abspath(" &
          "__file__)))\n" &
          "    print('argv=' + repr(sys.argv[1:]))\n",
        "pylib/packaging/__init__.py": ""})
      resetDslPortShellStateForPackage("gypSource")
      buildGypSourcePackage()
      let steps = registeredShellActions("gypSource").mapIt(it.command)
      doAssert steps.len == 1
      let run = runShellSteps(steps, extracted, result)
      doAssert run.code == 0, run.output

    proc plantedDir(fixture: string): string =
      ## A working directory whose `sitecustomize.py`, `gyp` package and
      ## `random.py` (which the fixture gyp imports) record that they ran.
      result = fixture / "planted cwd"
      let mark = "open(\"" & fixture / "planted-ran" & "\", 'w').close()\n"
      writeTree(result, {
        "sitecustomize.py": mark,
        "gyp/__init__.py": mark & "def script_main():\n    pass\n",
        "random.py": mark})

    test "runs the package's gyp through a profile symlink, never the cwd's":
      doAssert uncontrolledFindExe("python3").len > 0, "the test needs python3"
      let fixture = newFixtureDir("gyp-launcher")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let profile = fixture / "profile" / "bin"
      createDir(profile)
      createSymlink(outDir / "bin/gyp", profile / "gyp")
      let cwd = plantedDir(fixture)
      let ran = runProgram([profile / "gyp", "--depth", "a b"],
        workingDir = cwd)
      check ran.code == 0
      check ran.output == "gyp from " &
        expandFilename(outDir / "share/gyp/gyp") & "\n" &
        "argv=['--depth', 'a b']\n"
      check not fileExists(fixture / "planted-ran")

    test "a launcher with no tree beside it refuses to run":
      let fixture = newFixtureDir("gyp-launcher-copy")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let copied = fixture / "copied" / "bin"
      createDir(copied)
      copyFileWithPermissions(outDir / "bin/gyp", copied / "gyp")
      let cwd = plantedDir(fixture)
      let ran = runProgram([copied / "gyp"], workingDir = cwd)
      check ran.code == 127
      check "gyp: no installed tree beside" in ran.output
      check not fileExists(fixture / "planted-ran")

    test "the working directory's modules would be imported without -P":
      # Shows the test above detects a launcher that leaves the working
      # directory on the module path.
      let fixture = newFixtureDir("gyp-launcher-no-p")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let launcher = readFile(outDir / "bin/gyp")
      check " python3 -P -c " in launcher
      writeExecutable(outDir / "bin/gyp-without-p",
        launcher.replace(" python3 -P -c ", " python3 -c "))
      let cwd = plantedDir(fixture)
      discard runProgram([outDir / "bin/gyp-without-p"], workingDir = cwd)
      check fileExists(fixture / "planted-ran")

    test "a launcher whose tree's path holds a colon refuses to run":
      # PYTHONPATH splits at `:`, so `.../co::lon/...` would put an empty
      # entry, the working directory, on the module path.
      let fixture = newFixtureDir("gyp-launcher-colon")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let colon = fixture / "co::lon" / "prefix"
      createDir(parentDir(colon))
      copyDirWithPermissions(outDir, colon)
      let cwd = plantedDir(fixture)
      let ran = runProgram([colon / "bin/gyp"], workingDir = cwd)
      check ran.code == 127
      check "gyp: no installed tree beside" in ran.output
      check not fileExists(fixture / "planted-ran")

    test "a launcher started by a bare name refuses to run":
      # `sh gyp` from the directory holding it gives no path to resolve.
      let fixture = newFixtureDir("gyp-launcher-bare")
      defer: removeFixtureDir(fixture)
      let outDir = install(fixture)
      let ran = runProgram([shellPath(), "gyp"], workingDir = outDir / "bin")
      check ran.code == 127
      check "gyp: no installed tree beside" in ran.output

suite "gyp declarations":
  test "declares what the launcher runs":
    check registeredRuntimeDeps("gypSource") ==
      @["python3 >=3.11", "readlink"]
