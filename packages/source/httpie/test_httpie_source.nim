## The `httpie` recipe: the PyPI sdist's `httpie` package and man pages,
## installed with every module HTTPie imports into one prefix, checked by
## importing them, and run through `sh` launchers of upstream's console
## scripts.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

proc buildCommands(): seq[string] =
  resetDslPortShellStateForPackage("httpieSource")
  buildHttpieSourcePackage()
  for action in registeredShellActions("httpieSource"):
    result.add(action.command)

suite "httpie source recipe":
  test "pins the PyPI sdist of the newest release":
    let spec = registeredFetchSpec("httpieSource")
    check spec.kind == dfkTarball
    check spec.url == "https://files.pythonhosted.org/packages/3e/bb/aefb0abbdbadeb9e8e7f04fb0f1942bc084f4215bf8dc729236153d09e1e/httpie-3.2.4.tar.gz"
    check spec.url.endsWith("/httpie-" & HttpieVersion & ".tar.gz")
    check spec.hashHex ==
      "302ad436c3dc14fd0d1b19d4572ef8d62b146bcd94b505f3c2521f701e2e7a2a"
    check spec.extractStrip == 1

  test "publishes upstream's three console scripts":
    var names: seq[string]
    for artifact in registeredArtifacts("httpieSource"):
      check artifact.kind == dakExecutable
      names.add(artifact.artifactName)
    check names == @["http", "https", "httpie"]
    for (command, module) in HttpieConsoleScripts:
      check command in names
      check module in ["httpie.__main__", "httpie.manager.__main__"]

  test "needs only the interpreter at build time: no setuptools, no compiler":
    let deps = registeredNativeBuildDeps("httpieSource")
    # The catalog's setuptools cannot build HTTPie (no entry points), and
    # HTTPie's wheel is only files of the sdist, so the recipe copies them.
    check "python-setuptools" notin deps
    check "python-packaging" notin deps
    var interpreters = 0
    for dep in deps:
      if dep.startsWith("python3"):
        inc interpreters
        check dep == "python3 >=3.11"
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check interpreters == 1

  test "every bundled module is a declared build dependency":
    let deps = registeredNativeBuildDeps("httpieSource")
    check HttpieBundledModules.len == 13
    for module in HttpieBundledModules:
      check module in deps
    # HTTPie's own requirements, SOCKS support (requests' `socks` extra)
    # included, and what requests and rich import in turn.
    for required in ["python-defusedxml", "python-requests-toolbelt",
                     "python-multidict", "python-pysocks", "python-requests",
                     "python-charset-normalizer", "python-pygments",
                     "python-rich", "python-urllib3", "python-idna",
                     "python-certifi", "python-markdown-it-py",
                     "python-mdurl"]:
      check required in HttpieBundledModules
    # Run by `httpie cli plugins` only, or not imported at all: not bundled.
    check "python-pip" notin deps
    check "python-setuptools" notin HttpieBundledModules

  test "installs upstream's package and man pages and assembles one prefix":
    let commands = buildCommands().join("\n")
    check "cp -a $extracted/httpie $out/share/python-modules/" in commands
    check "cd $extracted/extras/man && cp http.1 https.1 httpie.1 $out/share/man/man1/" in commands
    check "for dep in " & HttpieBundledModules.join(" ") & "; do" in commands
    check "setup.py" notin commands
    check "pip" notin commands

  test "imports HTTPie and its lazily imported modules from the prefix":
    let commands = buildCommands()
    var checks = 0
    for command in commands:
      if "python3 -s -c 'import " in command:
        inc checks
        check "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " in command
        check "PYTHONPATH=$out/share/python-modules " in command
        # Not from the sdist: `-c` puts the working directory on sys.path.
        check command.startsWith("cd $out && ")
        for module in ["httpie.core", "httpie.manager.__main__",
                       "requests_toolbelt.multipart.encoder",
                       "defusedxml.minidom", "socks"]:
          check module in HttpieImportCheck
        check "import " & HttpieImportCheck.join(", ") & "'" in command
    check checks == 1

  test "the launchers run upstream's entry points from the prefix":
    let commands = buildCommands().join("\n")
    for (command, module) in HttpieConsoleScripts:
      let launcher = httpieLauncher(module)
      check launcher.startsWith("#!/bin/sh\n")
      check "from " & module & " import main; sys.exit(main())" in launcher
      check "PYTHONPATH=\"$PREFIX/share/python-modules${PYTHONPATH:+:$PYTHONPATH}\"" in launcher
      check "exec python3 -s -c " in launcher
      # The program name reaches httpie as sys.argv[0]; `https` depends on it.
      check "del sys.argv[0]" in launcher
      check launcher.endsWith("\"$0\" \"$@\"\n")
      # Shell actions substitute these tokens; a launcher must not carry them.
      for token in ["$out", "$extracted", "$fetch"]:
        check token notin launcher
      check "> $out/bin/" & command & " && chmod +x $out/bin/" & command in commands

  test "runs under the python3 on PATH, 3.11 or newer":
    check registeredRuntimeDeps("httpieSource") == @["python3 >=3.11"]
