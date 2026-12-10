## Contract test for the from-source ``bisonSource`` recipe: the pinned
## archive, the configure flags and their configurable, the build and run
## dependencies and the exported executable.

import std/[unittest]

import repro_project_dsl

import ./repro

suite "bisonSource — from-source recipe contract":

  test "fetch spec pins the upstream tarball":
    let spec = registeredFetchSpec("bisonSource")
    check spec.packageName == "bisonSource"
    check spec.url == BisonUrl
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    check spec.hashAlg == dshaSha256
    check spec.hashHex == BisonSha256

  test "versions block records the release":
    let vs = registeredVersions("bisonSource")
    check vs.len == 1
    check vs[0].version == BisonVersion
    check vs[0].sourceRevision == "v" & BisonVersion
    check vs[0].sourceUrl == BisonUrl
    check vs[0].sourceRepository ==
      "https://git.savannah.gnu.org/git/bison.git"

  test "configure records a PATH m4 and a relocatable install":
    check BisonYaccConfigKey in registeredConfigKeys()
    check bisonYaccRequested()
    check bisonConfigureOptions(bisonYaccRequested()) ==
      @["M4=m4", "--enable-relocatable"]

  test "turning yacc off adds --disable-yacc":
    setConfigurable[bool](BisonYaccConfigKey, false)
    try:
      check bisonConfigureOptions(bisonYaccRequested()) ==
        @["M4=m4", "--enable-relocatable", "--disable-yacc"]
    finally:
      resetConfigurable(BisonYaccConfigKey)
    check bisonYaccRequested()

  test "declares m4 and perl for the build and m4 for the run":
    let native = registeredNativeBuildDeps("bisonSource")
    for dep in ["make", "gcc >=11", "m4", "perl >=5.32"]:
      check dep in native
    check "m4" in registeredRuntimeDeps("bisonSource")

  test "exports the bison executable":
    let arts = registeredArtifacts("bisonSource")
    check arts.len == 1
    check arts[0].packageName == "bisonSource"
    check arts[0].artifactName == "bison"
    check arts[0].kind == dakExecutable
