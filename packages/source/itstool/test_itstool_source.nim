## Interface and graph-shape tests for the itstool source recipe.

import std/[os, osproc, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScripts(): seq[string] =
  for action in registeredBuildActions():
    let text = action.call.arguments.mapIt(it.encodedValue).join(" ")
    if "/configure" in text and "--prefix=" in text:
      result.add(text)

suite "itstoolSource source recipe":
  test "pins the release tarball by its published digest":
    let spec = registeredFetchSpec("itstoolSource")
    check spec.url == ItstoolSourceUrl
    check spec.url.startsWith("https://files.itstool.org/itstool/")
    check spec.hashHex == ItstoolSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("itstoolSource")
    check versions.len == 1
    check versions[0].version == ItstoolVersion
    check versions[0].sourceRevision == ItstoolVersion
    check versions[0].sourceUrl == ItstoolSourceUrl
    check versions[0].sourceRepository == ItstoolSourceRepository

  test "declares Python and the libxml2 binding for build and run":
    check registeredAuthoredNativeBuildDeps("itstoolSource") ==
      @ItstoolNativeBuildDeps
    check registeredBuildDeps("itstoolSource").len == 0
    # The source patches run sed.
    check "sed" in registeredAuthoredNativeBuildDeps("itstoolSource")
    check registeredRuntimeDeps("itstoolSource") == @ItstoolRuntimeDeps

  test "configure finds the binding, after the source patches":
    resetBuildActionRegistry()
    buildItstoolSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    let bindingExport = itstoolPythonPathExport(itstoolBindingRoot())
    for patch in [ItstoolRawRegexPatch, ItstoolRelativeDatadirPatch,
        bindingExport]:
      check scripts[0].find(patch) >= 0
      check scripts[0].find(patch) < scripts[0].find("/configure")
    check "python-libxml2" in itstoolBindingRoot()
    check ("LD_LIBRARY_PATH", itstoolBindingRoot() / "usr" / "lib") in
      itstoolBuildEnvironment(itstoolBindingRoot())

  test "the binding path export works for any Python 3 minor version":
    let dir = getTempDir() / "itstool-binding-export-test"
    removeDir(dir)
    let site = dir / "usr" / "lib" / "python3.12" / "site-packages"
    createDir(site)
    writeFile(site / "libxml2.py", "MARK = 'binding'\n")
    let probe = itstoolPythonPathExport(dir) &
      "; python3 -c 'import libxml2; print(libxml2.MARK)'"
    let (output, code) = execCmdEx("env -u PYTHONPATH sh -c " &
      quoteShell(probe))
    check code == 0
    check output.strip == "binding"
    removeDir(dir)

  test "the installed itstool is a wrapper that runs from anywhere":
    let dir = getTempDir() / "itstool-wrapper-test"
    removeDir(dir)
    # A stand-in binding, built for another Python minor version.
    let binding = dir / "binding"
    let site = binding / "usr" / "lib" / "python3.12" / "site-packages"
    createDir(site)
    writeFile(site / "libxml2.py", "MARK = 'binding'\n")
    # A stand-in script with upstream's DATADIR line, patched as the
    # recipe patches the source.
    createDir(dir / "src")
    writeFile(dir / "src" / "itstool.in", [
      "#!/usr/bin/env python3",
      "DATADIR=\"@DATADIR@\"",
      "import os, libxml2",
      "print(libxml2.MARK)",
      "print(os.path.realpath(DATADIR))",
      "print(os.environ.get('XDG_DATA_DIRS', ''))",
    ].join("\n") & "\n")
    for round in 1 .. 2:
      let (output, code) = execCmdEx("sh -c " &
        quoteShell(ItstoolRelativeDatadirPatch), workingDir = dir)
      check code == 0
      if code != 0: echo output
    let install = dir / "install"
    createDir(install / "usr" / "bin")
    createDir(install / "usr" / "share" / "itstool" / "its")
    copyFile(dir / "src" / "itstool.in", install / "usr" / "bin" / "itstool")
    let (wrapOutput, wrapCode) = execCmdEx("env REPRO_AUTOTOOLS_INSTALL_ROOT=" &
      quoteShell(install) & " sh -c " & quoteShell(itstoolWrapCommand(binding)))
    check wrapCode == 0
    if wrapCode != 0: echo wrapOutput
    check fileExists(install / "usr" / "bin" / ItstoolWrappedName)
    check readFile(install / "usr" / "bin" / "itstool").startsWith("#!/bin/sh\n")
    # The consumer sees the tree at another place, as the install mirror
    # does, and has neither path set.
    let moved = dir / "mirror"
    moveDir(install, moved)
    let tool = moved / "usr" / "bin" / "itstool"
    let share = expandFilename(moved / "usr" / "share")
    let (plain, plainCode) = execCmdEx("env -u PYTHONPATH -u XDG_DATA_DIRS " &
      quoteShell(tool))
    check plainCode == 0
    check plain.splitLines()[0] == "binding"
    check plain.splitLines()[1] == share
    check plain.splitLines()[2] == ""
    let (xdg, xdgCode) = execCmdEx("env -u PYTHONPATH XDG_DATA_DIRS=/elsewhere " &
      quoteShell(tool))
    check xdgCode == 0
    let dataDirs = xdg.splitLines()[2].split(':')
    check dataDirs.len == 2
    check expandFilename(dataDirs[0]) == share
    check dataDirs[1] == "/elsewhere"
    removeDir(dir)

  test "the regex fix turns every affected pattern into a raw string":
    let dir = getTempDir() / "itstool-regex-patch-test"
    removeDir(dir)
    createDir(dir / "src")
    let original = [
      "        if re.sub('\\s+', ' ', text).strip() != '':",
      "        regex = re.compile('(.*) \\<(.*)\\>, (.*)')",
      "_locale_pattern = re.compile('([a-zA-Z0-9-]+)(\\.[A-Za-z0-9]+)?')",
      "        x = re.compile('keep')",
    ]
    writeFile(dir / "src" / "itstool.in", original.join("\n") & "\n")
    for round in 1 .. 2:
      let (output, code) = execCmdEx("sh -c " & quoteShell(ItstoolRawRegexPatch),
        workingDir = dir)
      check code == 0
      if code != 0: echo output
    let patched = readFile(dir / "src" / "itstool.in").splitLines()
    check patched[0] == "        if re.sub(r'\\s+', ' ', text).strip() != '':"
    check patched[1] == "        regex = re.compile(r'(.*) \\<(.*)\\>, (.*)')"
    check patched[2] ==
      "_locale_pattern = re.compile(r'([a-zA-Z0-9-]+)(\\.[A-Za-z0-9]+)?')"
    check patched[3] == original[3]
    removeDir(dir)

  test "publishes the itstool executable":
    let artifacts = registeredArtifacts("itstoolSource")
    check artifacts.mapIt(it.artifactName) == @["itstool"]
    check artifacts[0].packageName == "itstoolSource"
    check artifacts[0].kind == dakExecutable
