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
    check registeredRuntimeDeps("itstoolSource") == @ItstoolRuntimeDeps

  test "configure finds the binding and the regex fix runs first":
    resetBuildActionRegistry()
    buildItstoolSourcePackage()
    let scripts = configureScripts()
    check scripts.len == 1
    check scripts[0].find(ItstoolRawRegexPatch) >= 0
    check scripts[0].find(ItstoolRawRegexPatch) < scripts[0].find("/configure")
    var sawPythonPath = false
    for (name, value) in itstoolBuildEnvironment():
      if name == "PYTHONPATH":
        sawPythonPath = true
        check "python-libxml2" in value
        check value.endsWith("/usr/lib/python" & ItstoolPythonSeries &
          "/site-packages")
    check sawPythonPath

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
