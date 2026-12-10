## Interface and graph-shape tests for the lighttpd source recipe.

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

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

proc optionValue(options: seq[string]; name: string): string =
  for option in options:
    if option.startsWith(name & "="):
      return option[name.len + 1 .. ^1]
  raise newException(ValueError, "no option named '" & name & "'")

suite "lighttpdSource source recipe":
  test "pins upstream's release tarball by its published SHA-256":
    let spec = registeredFetchSpec("lighttpdSource")
    check spec.url == LighttpdSourceUrl
    check spec.url.startsWith(
      "https://download.lighttpd.net/lighttpd/releases-1.4.x/")
    check spec.url.endsWith("/lighttpd-1.4.85.tar.xz")
    check spec.hashHex == LighttpdSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lighttpdSource")
    check versions.len == 1
    check versions[0].version == LighttpdVersion
    check versions[0].sourceRevision == "lighttpd-" & LighttpdVersion
    check versions[0].sourceUrl == LighttpdSourceUrl
    check versions[0].sourceRepository == LighttpdSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lighttpdSource") ==
      @LighttpdNativeBuildDeps
    check registeredBuildDeps("lighttpdSource") == @LighttpdBuildDeps
    check registeredRuntimeDeps("lighttpdSource") == @LighttpdBuildDeps
    let deps = registeredBuildDeps("lighttpdSource")
    for absent in ["lua", "openldap", "libdbi", "libmysqlclient", "pam",
                   "cyrus-sasl", "libxml2", "sqlite", "brotli", "bzip2"]:
      check not deps.anyIt(it.startsWith(absent))

  test "registers the build options with nixpkgs-aligned defaults":
    let keys = registeredConfigKeys()
    for key in [LighttpdTlsKey, LighttpdDeflateGzipKey,
                LighttpdDeflateZstdKey, LighttpdExtendedAttributesKey]:
      check key in keys
    check readConfigurable[bool](LighttpdTlsKey) == true
    check readConfigurable[bool](LighttpdDeflateGzipKey) == true
    check readConfigurable[bool](LighttpdDeflateZstdKey) == true
    check readConfigurable[bool](LighttpdExtendedAttributesKey) == false

  test "renders the default Meson options":
    let options = lighttpdMesonOptions()
    check options.optionValue("with_pcre2") == "true"
    check options.optionValue("with_openssl") == "true"
    check options.optionValue("with_zlib") == "enabled"
    check options.optionValue("with_zstd") == "enabled"
    check options.optionValue("with_xattr") == "false"
    for name in ["with_lua", "with_gnutls", "with_mbedtls", "with_nettle",
                 "with_nss", "with_wolfssl", "with_boringssl"]:
      check options.optionValue(name) == "false"
    for name in ["with_ldap", "with_dbi", "with_mysql", "with_pgsql",
                 "with_pam", "with_sasl", "with_krb5", "with_webdav_props",
                 "with_brotli", "with_bzip", "with_libdeflate",
                 "with_maxminddb", "with_fam", "with_libunwind",
                 "with_xxhash"]:
      check options.optionValue(name) == "disabled"

  test "each configurable flips exactly its own Meson option":
    let defaults = lighttpdMesonOptions()
    proc changed(options: seq[string]): seq[string] =
      for i, option in options:
        if option != defaults[i]:
          result.add(option)
    check changed(lighttpdMesonOptions(tls = false)) == @["with_openssl=false"]
    check changed(lighttpdMesonOptions(deflateGzip = false)) ==
      @["with_zlib=disabled"]
    check changed(lighttpdMesonOptions(deflateZstd = false)) ==
      @["with_zstd=disabled"]
    check changed(lighttpdMesonOptions(extendedAttributes = true)) ==
      @["with_xattr=true"]

  test "configures the Meson build with the default options":
    resetBuildActionRegistry()
    buildLighttpdSourcePackage()
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("options").encodedValues() ==
      @["libdir=lib"] & lighttpdMesonOptions()
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "publishes the server and its supervisor":
    let artifacts = registeredArtifacts("lighttpdSource")
    check artifacts.mapIt(it.artifactName) == @["lighttpd", "lighttpd-angel"]
    for artifact in artifacts:
      check artifact.packageName == "lighttpdSource"
      check artifact.kind == dakExecutable
