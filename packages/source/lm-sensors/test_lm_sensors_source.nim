## Recipe test for the from-source ``lmSensorsSource`` recipe: the tools its
## build steps run are declared, and the Makefile's tool checks do not need
## ``which``.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.call.executableName == "exec":
      for arg in action.call.arguments:
        if arg.name == "argv" and arg.encodedValue.contains("cp -aL src/. build/"):
          return arg.encodedValue

suite "lmSensorsSource from-source recipe":

  test "build steps declare the tools copy, make and install run":
    # A build step's PATH holds only its package's declared tools, so a
    # tool missing here fails the build.
    var declared: seq[string] = @[]
    for dep in registeredAuthoredNativeBuildDeps("lmSensorsSource"):
      declared.add(dep.split(' ')[0])
    for tool in ["make", "gcc", "bison", "flex", "m4", "sh", "ar", "sed",
                 "grep", "cp", "dirname", "find", "ln", "mkdir", "rm"]:
      check tool in declared

  test "the bison and flex checks use command -v, not which":
    # `which` has no tool identity, so it is not on a build step's PATH:
    # the unpatched check prints "Please install bison" and fails.
    let script = configureScript()
    check script.len > 0
    check script.contains("if ! command -v $(BISON)")
    check script.contains("if ! command -v $(FLEX)")
    # The patch runs before the source is copied into the build tree.
    check script.find("src/Makefile") < script.find("cp -aL src/. build/")

  test "make builds and installs with LIBICONV empty":
    # Module.mk sets LIBICONV from the build host's ld cache (by running
    # /sbin/ldconfig by absolute path); the command line pins it.
    var seen = 0
    for action in registeredBuildActions():
      if action.id in ["autotools-make-build-lmSensorsSource-build",
                       "autotools-make-install-lmSensorsSource-build"]:
        inc seen
        var vars = ""
        for arg in action.call.arguments:
          if arg.name == "vars":
            vars = arg.encodedValue
        check "LIBICONV=" in vars.split('\x1f')
    check seen == 2

  test "perl and bash are runtime dependencies, not build tools":
    # The installed sensors-detect / sensors-conf-convert are perl scripts
    # and fancontrol / pwmconfig are bash scripts; the build runs neither.
    check registeredRuntimeDeps("lmSensorsSource") == @["perl", "bash"]
    var declared: seq[string] = @[]
    for dep in registeredAuthoredNativeBuildDeps("lmSensorsSource"):
      declared.add(dep.split(' ')[0])
    check "perl" notin declared
