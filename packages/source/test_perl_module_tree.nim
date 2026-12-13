## Tests for the steps the CPAN distribution recipes share
## (`perl_module_tree.nim`), run against fixture distributions in paths with
## spaces in them.

import std/[os, strutils, unittest]

when defined(reproProviderMode) and defined(linux):
  import repro_core/ambient_execution

import repro_project_dsl

import ./perl_module_tree

suite "perl module tree steps":
  test "the steps declare the tools they run":
    let commands = perlModuleTreeCommands("perl-fixture", ["Fixture.pm"])
    check commands.len == 4
    for command in commands:
      check command.startsWith("set -e; ")
    for pattern in PerlModuleUnbuildablePatterns:
      check ("-name '" & pattern & "'") in commands[0]
    for tool in ["find", "rm", "mkdir", "cp", "chmod"]:
      check tool in PerlModuleTreeTools
      check (tool & " ") in commands.join("\n")
    # The published command runs on `sh` alone.
    check "dirname" notin commands[3]

  test "every entry module is checked":
    let commands = perlModuleTreeCommands("perl-fixture",
      ["Fixture.pm", "Fixture/Deep.pm"])
    check "'Fixture.pm' 'Fixture/Deep.pm'" in commands[2]

  when defined(reproProviderMode) and defined(linux):
    var fixtureNumber = 0

    type Published = tuple[code: int, diagnostic: string, modules: bool,
      staleRemoved: bool, stampPreserved: bool, printsTree: bool]

    proc publish(layout: string; runs = 1): Published =
      ## Publishes a fixture distribution with the shared steps, the way a
      ## distribution recipe's build runs them.
      inc fixtureNumber
      let root = getTempDir() / ("repro-perl-module-tree-" &
        $getCurrentProcessId() & "-" & $fixtureNumber)
      doAssert not dirExists(root)
      let extracted = root / "fixture dist"
      let outDir = root / "output prefix"
      let lib = extracted / "lib"
      createDir(outDir / ".stamps")
      writeFile(outDir / ".stamps/keep", "keep\n")
      createDir(outDir / PerlModuleLibDir)
      writeFile(outDir / PerlModuleLibDir / "Stale.pm", "1;\n")
      if layout != "no-lib":
        createDir(lib / "Fixture")
        writeFile(lib / "Fixture.pm", "package Fixture; 1;\n")
        writeFile(lib / "Fixture/Deep.pm", "package Fixture::Deep; 1;\n")
        # CPAN tarballs often ship read-only files.
        setFilePermissions(lib / "Fixture.pm", {fpUserRead, fpGroupRead,
          fpOthersRead})
      case layout
      of "xs": writeFile(lib / "Fixture/Fast.xs", "/* XS */\n")
      of "generator": writeFile(lib / "Fixture/Gen.pm.PL", "print 1;\n")
      of "c-source": writeFile(lib / "fixture.c", "int x;\n")
      of "missing-entry": removeFile(lib / "Fixture/Deep.pm")
      else: discard
      defer: removeDir(root)
      let shellPath = uncontrolledFindExe("sh")
      doAssert shellPath.len > 0
      block publishing:
        for _ in 1 .. runs:
          for command in perlModuleTreeCommands("perl-fixture",
              ["Fixture.pm", "Fixture/Deep.pm"]):
            let substituted = dslPortSubstituteShellPlaceholders(
              command, "", extracted, outDir)
            let execution = uncontrolledExecCmdEx(quoteShellCommand(
              @[shellPath, "-ec", substituted]), workingDir = root)
            result.code = execution.exitCode
            result.diagnostic = execution.output
            if result.code != 0:
              break publishing
      result.modules = fileExists(outDir / PerlModuleLibDir / "Fixture.pm") and
        fileExists(outDir / PerlModuleLibDir / "Fixture/Deep.pm")
      result.staleRemoved = not fileExists(outDir / PerlModuleLibDir /
        "Stale.pm")
      result.stampPreserved = fileExists(outDir / ".stamps/keep")
      if result.code == 0:
        # Run the published command by its path, as a consumer finds it on
        # PATH, from an unrelated directory.
        let printed = uncontrolledExecCmdEx(quoteShellCommand(
          @[outDir / "bin" / "perl-fixture"]), workingDir = extracted)
        doAssert printed.exitCode == 0, printed.output
        result.printsTree = sameFile(printed.output.strip(),
          outDir / PerlModuleLibDir)

    test "publishes lib/ under lib/perl5 and a command that prints it":
      let published = publish("plain")
      check published.code == 0
      check published.modules
      check published.staleRemoved
      check published.stampPreserved
      check published.printsTree

    test "publishing again over a read-only tree succeeds":
      let published = publish("plain", runs = 2)
      check published.code == 0
      check published.modules

    test "refuses a lib/ tree with an XS source":
      let published = publish("xs")
      check published.code != 0
      check "only a MakeMaker build can compile or generate" in
        published.diagnostic
      check "Fast.xs" in published.diagnostic
      check not published.staleRemoved

    test "refuses a lib/ tree with a module generator":
      let published = publish("generator")
      check published.code != 0
      check "Gen.pm.PL" in published.diagnostic

    test "refuses a lib/ tree with C sources":
      let published = publish("c-source")
      check published.code != 0
      check "fixture.c" in published.diagnostic

    test "refuses a distribution without lib/":
      let published = publish("no-lib")
      check published.code != 0
      check "the distribution has no lib/ directory" in published.diagnostic

    test "refuses a tree without an entry module":
      let published = publish("missing-entry")
      check published.code != 0
      check "Fixture/Deep.pm is not in the distribution's lib/" in
        published.diagnostic
