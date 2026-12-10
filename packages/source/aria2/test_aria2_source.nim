## The `aria2` from-source recipe: what it fetches, what it links and which
## configure flags each configurable renders.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro

suite "aria2 source recipe":
  test "pins the release tarball that carries configure":
    let spec = registeredFetchSpec("aria2Source")
    check spec.url == "https://github.com/aria2/aria2/releases/download/" &
      "release-1.37.0/aria2-1.37.0.tar.xz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "60a420ad7085eb616cb6e2bdf0a7206d68ff3d37fb5a956dc44242eb2f79b66b"
    check spec.extractStrip == 1

  test "publishes aria2c":
    let artifacts = registeredArtifacts("aria2Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "aria2c"
    check artifacts[0].kind == dakExecutable

  test "declares the four libraries it links and pkg-config":
    let deps = registeredBuildDeps("aria2Source")
    for lib in ["openssl", "libxml2", "sqlite", "zlib"]:
      check lib in deps
    # c-ares and libssh2 are off; declaring them would install unused
    # libraries into the build.
    check "c-ares" notin deps
    check "libssh2" notin deps
    check "pkg-config" in registeredAuthoredNativeBuildDeps("aria2Source")

  test "selects OpenSSL whatever TLS library the host has":
    let opts = aria2ConfigureOptions()
    check "--with-openssl" in opts
    # configure prefers GnuTLS when it finds one; the recipe must not let
    # the host decide.
    check "--without-gnutls" in opts
    check "--without-libgcrypt" in opts
    check "--without-libnettle" in opts

  test "turns on libxml2, sqlite and zlib, and off c-ares and libssh2":
    let opts = aria2ConfigureOptions()
    for flag in ["--with-libxml2", "--with-sqlite3", "--with-libz",
                 "--without-libexpat", "--without-libcares",
                 "--without-libssh2", "--disable-nls"]:
      check flag in opts

  test "describes Spack's dependency set as Spack declares it":
    # Spack's aria2 declares libgcrypt, c-ares and libssh2 and no TLS
    # library; the header must not credit it with a TLS backend.
    let header = readFile(currentSourcePath.parentDir / "repro.nim")
    check "declares libgcrypt,\n## c-ares and libssh2 and no TLS library" in header
    check "against libgcrypt" notin header

  test "trusts the distribution CA bundle":
    check "--with-ca-bundle=/etc/ssl/certs/ca-certificates.crt" in
      aria2ConfigureOptions()

  test "BitTorrent and Metalink default on, as upstream":
    check readConfigurable[bool](Aria2BittorrentConfigKey)
    check readConfigurable[bool](Aria2MetalinkConfigKey)
    let opts = aria2RequestedOptions()
    check opts == aria2ConfigureOptions()
    check "--disable-bittorrent" notin opts
    check "--disable-metalink" notin opts

  test "each configurable turns its feature off":
    setConfigurable[bool](Aria2BittorrentConfigKey, false)
    try:
      let opts = aria2RequestedOptions()
      check "--disable-bittorrent" in opts
      check "--disable-metalink" notin opts
    finally:
      resetConfigurable(Aria2BittorrentConfigKey)
    setConfigurable[bool](Aria2MetalinkConfigKey, false)
    try:
      let opts = aria2RequestedOptions()
      check "--disable-metalink" in opts
      check "--disable-bittorrent" notin opts
    finally:
      resetConfigurable(Aria2MetalinkConfigKey)
    check aria2RequestedOptions() == aria2ConfigureOptions()
