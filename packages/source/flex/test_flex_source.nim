## Contract test for the from-source ``flexSource`` recipe: the pinned
## archive, the configure flags and their configurables, the ``lex`` links,
## the build and run dependencies and the exported artifacts.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "flexSource — from-source recipe contract":

  test "fetch spec pins the upstream release tarball":
    let spec = registeredFetchSpec("flexSource")
    check spec.packageName == "flexSource"
    check spec.url == FlexUrl
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    check spec.hashAlg == dshaSha256
    check spec.hashHex == FlexSha256

  test "versions block records the release":
    let vs = registeredVersions("flexSource")
    check vs.len == 1
    check vs[0].version == FlexVersion
    check vs[0].sourceRevision == "v" & FlexVersion
    check vs[0].sourceUrl == FlexUrl
    check vs[0].sourceRepository == "https://github.com/westes/flex"

  test "default configure: PATH m4, no host lex, no bootstrap, no NLS":
    check FlexNlsConfigKey in registeredConfigKeys()
    check not flexNlsRequested()
    check flexConfigureOptions(flexNlsRequested()) ==
      @["M4=m4", "LEX=:", "--disable-bootstrap", "--disable-nls"]

  test "turning nls on enables it":
    setConfigurable[bool](FlexNlsConfigKey, true)
    try:
      check flexConfigureOptions(flexNlsRequested()) ==
        @["M4=m4", "LEX=:", "--disable-bootstrap", "--enable-nls"]
    finally:
      resetConfigurable(FlexNlsConfigKey)
    check not flexNlsRequested()

  test "lex links are installed by default and can be turned off":
    check FlexLexConfigKey in registeredConfigKeys()
    check flexLexRequested()
    let links = flexPostInstallCommands(flexLexRequested())
    check links.len == 2
    check "ln -sf flex lex" in links[0]
    check "ln -sf libfl.a libl.a" in links[1]
    setConfigurable[bool](FlexLexConfigKey, false)
    try:
      check flexPostInstallCommands(flexLexRequested()).len == 0
    finally:
      resetConfigurable(FlexLexConfigKey)

  test "declares m4 and bison for the build and m4 for the run":
    let native = registeredNativeBuildDeps("flexSource")
    for dep in ["make", "gcc >=11", "m4", "bison >=3.0"]:
      check dep in native
    check "m4" in registeredRuntimeDeps("flexSource")

  test "exports the flex executable and the libfl library":
    let arts = registeredArtifacts("flexSource")
    check arts.len == 2
    var names: seq[string]
    for art in arts:
      check art.packageName == "flexSource"
      names.add(art.artifactName)
      if art.artifactName == "flex":
        check art.kind == dakExecutable
    check "flex" in names
    check "libfl" in names
