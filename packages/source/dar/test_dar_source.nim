## Contract tests for the dar source recipe.
##
## dar's configure turns each optional library on when it finds it and
## silently off when it does not, so the recipe's job is to name every one:
## the six compression and crypto libraries it declares are required, every
## other optional library is off, and nothing else configure would pick up
## from the host or PATH is left to chance. These tests hold that list, the
## tarball pin and the artifacts.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc feature(option: string): string =
  ## `--enable-libz-linking` -> `libz-linking`; a cache value stays whole.
  for prefix in ["--enable-", "--disable-"]:
    if option.startsWith(prefix):
      return option[prefix.len .. ^1]
  option

suite "darSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("darSource")
    check spec.packageName == "darSource"
    check spec.url == DarSourceUrl
    check spec.url == "https://downloads.sourceforge.net/project/dar/dar/" &
      "2.8.6/dar-2.8.6.tar.gz"
    check spec.hashHex == DarSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    # The tarball wraps its tree in `dar-2.8.6/`.
    check spec.extractStrip == 1

    let versions = registeredVersions("darSource")
    check versions.len == 1
    check versions[0].version == DarVersion
    check versions[0].sourceRevision == "v" & DarVersion
    check versions[0].sourceUrl == DarSourceUrl
    check versions[0].sourceRepository == DarSourceRepository

  test "declares the six libraries it enables and nothing it disables":
    check registeredAuthoredNativeBuildDeps("darSource") ==
      @DarNativeBuildDeps
    check registeredBuildDeps("darSource") == @DarBuildDeps
    check registeredRuntimeDeps("darSource").len == 0
    let deps = registeredBuildDeps("darSource").mapIt(it.split(' ')[0])
    for library in ["zlib", "bzip2", "xz", "zstd", "lzo", "libgcrypt"]:
      check library in deps
    for absent in ["lz4", "gpgme", "libargon2", "librsync", "curl",
                   "libssh", "libthreadar", "rhash", "e2fsprogs", "attr",
                   "libcap"]:
      check absent notin deps

  test "requires the declared libraries and switches every other one off":
    let options = darConfigureOptions()
    check options.len == DarRequiredLibraryOptions.len +
      DarDisabledLibraryOptions.len + DarFixedOptions.len
    check options.deduplicate().len == options.len
    for option in DarRequiredLibraryOptions:
      check option.startsWith("--enable-")
      check option.endsWith("-linking")
    for option in DarDisabledLibraryOptions:
      check option.startsWith("--disable-")
    # No feature is both required and disabled.
    let enabled = DarRequiredLibraryOptions.mapIt(feature(it))
    for option in options:
      if option.startsWith("--disable-"):
        check feature(option) notin enabled
    # The optional libraries configure would otherwise probe for.
    for name in ["liblz4-linking", "gpgme-linking", "libargon2-linking",
                 "librsync-linking", "libcurl-linking", "libssh-linking",
                 "threadar", "librhash-linking"]:
      check ("--disable-" & name) in options
    # Host headers, PATH tools and the static programs.
    for option in ["--disable-nodump-flag", "ac_cv_lib_cap_cap_get_proc=no",
                   "--disable-upx", "--disable-build-html",
                   "--disable-python-binding", "--disable-dar-static",
                   "--disable-static", "--disable-birthtime"]:
      check option in options
    check "--enable-dar-static" notin options
    check DarReleaseEpoch == "1787097600"

  test "hands configure the options and the release date":
    resetBuildActionRegistry()
    buildDarSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.commandStatsId != "autotools_package.configure":
        continue
      inc configures
      let argv = action.argByName("argv").encodedValues().join(" ")
      check "./src/configure" in argv
      check "--prefix=/usr" in argv
      for option in darConfigureOptions():
        check option in argv
      check action.env.anyIt(it[0] == "SOURCE_DATE_EPOCH" and
        it[1] == DarReleaseEpoch)
    check configures == 1

  test "publishes the dar command and libdar64":
    let artifacts = registeredArtifacts("darSource")
    check artifacts.mapIt(it.artifactName) == @["dar", "libDar64"]
    check artifacts.allIt(it.packageName == "darSource")
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakLibrary
