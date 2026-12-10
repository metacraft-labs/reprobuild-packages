## Contract tests for the speedtest-cli source recipe: the PyPI source
## distribution it pins, the setuptools build it runs on a copy of that
## source with the catalog's build modules, and the relocatable launcher it
## publishes for each of upstream's two entry points.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("speedtestCliSource")
  buildSpeedtestCliSourcePackage()
  registeredShellActions("speedtestCliSource").mapIt(it.command)

suite "speedtestCliSource source recipe":
  test "pins the PyPI 2.1.3 source distribution":
    let spec = registeredFetchSpec("speedtestCliSource")
    check spec.url == SpeedtestCliSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("/speedtest-cli-2.1.3.tar.gz")
    # The digest PyPI publishes for the file.
    check spec.hashHex ==
      "5e2773233cedb5fa3d8120eb7f97bcc4974b5221b254d33ff16e2f1d413d90f0"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The source distribution wraps its tree in `speedtest-cli-2.1.3/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("speedtestCliSource")
    check versions.len == 1
    check versions[0].version == SpeedtestCliVersion
    check versions[0].version == "2.1.3"
    check versions[0].sourceRevision == "v2.1.3"
    check versions[0].sourceRepository ==
      "https://github.com/sivel/speedtest-cli"

  test "builds with the catalog's python3, setuptools and packaging":
    let deps = registeredAuthoredNativeBuildDeps("speedtestCliSource")
    check deps == @SpeedtestCliNativeBuildDeps
    for dep in ["python3 >=3.9", "python-setuptools", "python-packaging"]:
      check dep in deps
    # One pure-Python module: no compiler, no Cython, nothing to link.
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("python-cython")
    check registeredBuildDeps("speedtestCliSource").len == 0
    check registeredRuntimeDeps("speedtestCliSource") ==
      @SpeedtestCliRuntimeDeps

  test "runs upstream's setup.py on a copy of the source":
    let commands = buildCommands()
    let build = commands.filterIt("setup.py" in it)
    check build.len == 1
    check "python3 setup.py --quiet build " in build[0]
    check "PYTHONPATH=\"$(python-setuptools):$(python-packaging)\"" in build[0]
    check "--build-lib $out/" & SpeedtestCliModuleRoot in build[0]
    check "cd $out/.speedtest-cli-build/src && " in build[0]
    check commands.anyIt(it == "cp -a $extracted/. $out/.speedtest-cli-build/src/")
    # The fetched tree stays read-only: nothing runs inside it.
    check commands.allIt("cd $extracted" notin it)
    check commands.anyIt(it == "rm -rf $out/.speedtest-cli-build")
    check commands.anyIt("expected setuptools to build exactly speedtest.py" in it)

  test "publishes both entry points as one relocatable launcher":
    let commands = buildCommands()
    check commands.anyIt(it == SpeedtestCliLauncherCommand &
      " > $out/bin/speedtest-cli")
    check commands.anyIt(it == "cp $out/bin/speedtest-cli $out/bin/speedtest")
    check commands.anyIt(it ==
      "chmod 755 $out/bin/speedtest-cli $out/bin/speedtest")
    let launcher = SpeedtestCliLauncherLines.join("\n")
    check launcher.startsWith("#!/bin/sh\n")
    # The runtime python3 from PATH, never the build's interpreter, and
    # never the working directory on `sys.path`.
    check "exec python3 -P -c " in launcher
    check "speedtest.main()" in launcher
    check "\"$BIN_DIR/../" & SpeedtestCliModuleRoot & "\"" in launcher
    check "/nix/store" notin launcher
    check SpeedtestCliLauncherCommand.startsWith("printf '%s\\n' '#!/bin/sh' ")
    let artifacts = registeredArtifacts("speedtestCliSource")
    check artifacts.mapIt(it.artifactName) == @SpeedtestCliCommands
    for artifact in artifacts:
      check artifact.packageName == "speedtestCliSource"
      check artifact.kind == dakExecutable
