## The `lftp` from-source recipe: what it fetches, what it links and the
## configure flags that point lftp at each dependency.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "lftp source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("lftpSource")
    check spec.url == "https://lftp.yar.ru/ftp/lftp-4.9.3.tar.xz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "96e7199d7935be33cf6b1161e955b2aab40ab77ecdf2a19cea4fc1193f457edc"
    check spec.extractStrip == 1

  test "publishes lftp":
    let artifacts = registeredArtifacts("lftpSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "lftp"
    check artifacts[0].kind == dakExecutable

  test "declares OpenSSL, readline, its terminfo library and zlib":
    let deps = registeredBuildDeps("lftpSource")
    for lib in ["openssl", "readline", "ncurses", "zlib"]:
      check lib in deps
    check "gnutls" notin deps
    check "expat" notin deps

  test "hands configure an explicit prefix for each library":
    # Without a prefix, lftp's configure looks only under /usr/local and
    # /usr, which is the host's, not the declared dependency.
    let opts = lftpConfigureOptions("/o/usr", "/r/usr", "/z/usr")
    check "--with-openssl=/o/usr" in opts
    check "--with-readline=/r/usr" in opts
    check "--with-zlib=/z/usr" in opts

  test "uses OpenSSL, not lftp's default GnuTLS":
    let opts = lftpConfigureOptions("/o", "/r", "/z")
    check "--without-gnutls" in opts
    for opt in opts:
      check not opt.startsWith("--with-gnutls")

  test "links the wide-character terminfo library":
    # The catalog's ncurses builds libtinfow only; lftp's probe would
    # otherwise search for libtinfo, libcurses and libncurses and stop.
    check "LIBS=-ltinfow" in lftpConfigureOptions("/o", "/r", "/z")

  test "leaves out expat, libidn2 and NLS, as nixpkgs":
    let opts = lftpConfigureOptions("/o", "/r", "/z")
    for flag in ["--without-expat", "--without-libidn2", "--disable-nls"]:
      check flag in opts
