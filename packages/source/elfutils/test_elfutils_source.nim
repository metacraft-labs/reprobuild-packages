## Contract tests for the elfutils source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argvValues(): seq[string] =
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.name == "argv":
        result.add(arg.encodedValue)

proc configureScript(): string =
  for value in argvValues():
    if value.contains("/configure "):
      return value

suite "elfutilsSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("elfutilsSource")
    check spec.url == ElfutilsSourceUrl
    check spec.url ==
      "https://sourceware.org/elfutils/ftp/0.197/elfutils-0.197.tar.bz2"
    check spec.hashHex == ElfutilsSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("elfutilsSource")
    check versions.len == 1
    check versions[0].version == ElfutilsVersion
    check versions[0].sourceRevision == "elfutils-0.197"
    check versions[0].sourceUrl == ElfutilsSourceUrl
    check versions[0].sourceRepository == ElfutilsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("elfutilsSource") ==
      @ElfutilsNativeBuildDeps
    check registeredBuildDeps("elfutilsSource") == @ElfutilsBuildDeps
    check registeredRuntimeDeps("elfutilsSource") == @ElfutilsBuildDeps
    # glibc supplies argp, fts and obstack; the musl stand-ins are not
    # dependencies of this recipe.
    for name in ["argp-standalone", "musl-fts", "musl-obstack", "pkgconf"]:
      check registeredBuildDeps("elfutilsSource").allIt(
        not it.startsWith(name))

  test "configurables default to Spack's and Nixpkgs' defaults":
    check ElfutilsNlsConfigKey in registeredConfigKeys()
    check ElfutilsDeterministicArchivesConfigKey in registeredConfigKeys()
    check elfutilsNlsRequested()
    check elfutilsDeterministicArchivesRequested()

  test "configure flags: debuginfod off, compression forced on":
    let flags = elfutilsConfigureOptions()
    for flag in ["--program-prefix=eu-", "--with-zlib=yes",
                 "--with-bzlib=yes", "--with-lzma=yes", "--with-zstd=yes",
                 "--disable-debuginfod", "--disable-libdebuginfod",
                 "--enable-deterministic-archives", "--libdir=/usr/lib"]:
      check flag in flags
    check "--disable-nls" notin flags
    check "--disable-nls" in elfutilsConfigureOptions(nls = false)
    check "--enable-deterministic-archives" notin
      elfutilsConfigureOptions(deterministicArchives = false)
    check flags.allIt(not it.startsWith("--enable-debuginfod") and
      not it.startsWith("--enable-libdebuginfod"))

  test "the configure action carries the flags and the -Werror patch":
    resetBuildActionRegistry()
    buildElfutilsSourcePackage()
    let script = configureScript()
    check script.len > 0
    for flag in elfutilsConfigureOptions():
      check script.contains(flag)
    check script.contains("--prefix=/usr")
    for patch in ElfutilsSourcePatches:
      check script.contains(patch)
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes libelf, libdw, libasm and eu-readelf":
    let artifacts = registeredArtifacts("elfutilsSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libElf", "libDw", "libAsm", "eu-readelf"]
    for artifact in artifacts:
      check artifact.packageName == "elfutilsSource"
    check artifacts[0].kind == dakLibrary
    check artifacts[3].kind == dakExecutable
