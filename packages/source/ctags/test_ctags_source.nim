import std/[strutils, unittest]

import repro_project_dsl

# Side-effect import: the package macro registers the fetch spec, the
# dependencies, the configurables and the three executables of
# `ctagsSource` at module init time.
import ./repro

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "ctagsSource — Universal Ctags from the release tarball":

  test "fetch spec pins the 6.2.1 release tarball":
    let spec = registeredFetchSpec("ctagsSource")
    check spec.packageName == "ctagsSource"
    check spec.url == CtagsUrl
    check spec.url ==
      "https://github.com/universal-ctags/ctags/releases/download/v6.2.1/universal-ctags-6.2.1.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == CtagsSha256
    check spec.hashHex.len == 64
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the release tag and repository":
    let vs = registeredVersions("ctagsSource")
    check vs.len == 1
    check vs[0].version == CtagsVersion
    check vs[0].sourceRevision == "v" & CtagsVersion
    check vs[0].sourceUrl == CtagsUrl
    check vs[0].sourceRepository == "https://github.com/universal-ctags/ctags"

  test "three executables are published":
    let arts = registeredArtifacts("ctagsSource")
    check arts.len == 3
    var names: seq[string]
    for art in arts:
      check art.kind == dakExecutable
      names.add(art.artifactName)
    check "ctags" in names
    check "readtags" in names
    check "optscript" in names

  test "build tools are declared against catalog identities":
    let native = registeredNativeBuildDeps("ctagsSource")
    check "make" in native
    check "gcc >=11" in native
    check "pkg-config" in native
    check "sed" in native
    for dep in native:
      check "pkgconf" notin dep

  test "libraries are declared against catalog identities":
    let deps = registeredBuildDeps("ctagsSource")
    check "libxml2 >=2.7.7" in deps
    check "pcre2" in deps
    when defined(linux):
      check "libseccomp" in deps
    else:
      check "libseccomp" notin deps

  test "the linked libraries are runtime dependencies":
    when defined(linux):
      check registeredRuntimeDeps("ctagsSource") ==
        @["libxml2", "pcre2", "libseccomp"]
    else:
      check registeredRuntimeDeps("ctagsSource") == @["libxml2", "pcre2"]

  test "the feature configurables default on, as in Nixpkgs":
    let keys = registeredConfigKeys()
    check CtagsXmlConfigKey in keys
    check CtagsPcre2ConfigKey in keys
    check CtagsSeccompConfigKey in keys
    check ctagsXmlRequested()
    check ctagsPcre2Requested()
    check ctagsSeccompRequested()

  test "default configure flags enable every declared library":
    let opts = ctagsConfigureOptions(xml = true, pcre2 = true, seccomp = true)
    check "--enable-xml" in opts
    check "--enable-pcre2" in opts
    check "--enable-seccomp" in opts
    check "--enable-tmpdir=/tmp" in opts
    # No catalog identity for jansson or libyaml: both stay off.
    check "--disable-json" in opts
    check "--disable-yaml" in opts
    # Nothing probed from the build host.
    check "--disable-external-sort" in opts
    check "--without-rst2man" in opts
    check "--without-pegof" in opts
    check "ac_cv_prog_perl_found=no" in opts

  test "turning a configurable off disables that feature only":
    setConfigurable[bool](CtagsXmlConfigKey, false)
    try:
      check not ctagsXmlRequested()
      let opts = ctagsConfigureOptions(xml = ctagsXmlRequested(),
        pcre2 = ctagsPcre2Requested(), seccomp = ctagsSeccompRequested())
      check "--disable-xml" in opts
      check "--enable-xml" notin opts
      check "--enable-pcre2" in opts
      check "--enable-seccomp" in opts
    finally:
      resetConfigurable(CtagsXmlConfigKey)
    check ctagsXmlRequested()
    let off = ctagsConfigureOptions(xml = false, pcre2 = false, seccomp = false)
    check "--disable-pcre2" in off
    check "--disable-seccomp" in off

  test "the build-date patch targets the extracted source":
    check CtagsDropBuildDatePatch.startsWith("sed -i ")
    check "__DATE__, __TIME__" in CtagsDropBuildDatePatch
    check CtagsDropBuildDatePatch.endsWith(" src/main/options.c")

  test "the configure action applies the patch and passes the flags":
    resetBuildActionRegistry()
    buildCtagsSourcePackage()
    let command = configureCommand()
    check CtagsDropBuildDatePatch & ";" in command
    check command.find(CtagsDropBuildDatePatch) < command.find("../src/configure ")
    let expected = ctagsConfigureOptions(xml = true, pcre2 = true,
      seccomp = defined(linux))
    check ("../src/configure --prefix=/usr " & expected.join(" ")) in command
