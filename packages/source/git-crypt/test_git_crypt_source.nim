## Contract test for the git-crypt source recipe: what it pins, what it
## publishes, how it calls make and what it depends on. It does not build
## git-crypt.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "git-crypt source recipe":
  test "pins upstream's release tarball":
    let spec = registeredFetchSpec("gitCryptSource")
    check spec.packageName == "gitCryptSource"
    check spec.url ==
      "https://www.agwa.name/projects/git-crypt/downloads/git-crypt-0.8.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "540d424f87bed7994a4551a8c24b16e50d3248a5b7c3fd8ceffe94bfd4af0ad9"
    check spec.extractStrip == 1
    check spec.url == GitCryptUrl
    check spec.hashHex == GitCryptSha256

  test "publishes the git-crypt command":
    let artifacts = registeredArtifacts("gitCryptSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "gitCryptSource"
    check artifacts[0].artifactName == "git-crypt"
    check artifacts[0].kind == dakExecutable

  test "links OpenSSL and runs git and gpg":
    check "openssl >=3.0" in registeredBuildDeps("gitCryptSource")
    let runtime = registeredRuntimeDeps("gitCryptSource")
    check "openssl >=3.0" in runtime
    check "git" in runtime
    check "gnupg" in runtime

  test "keeps the Makefile's own flags and adds the OpenSSL 3 API level":
    var cxxflags = ""
    for v in GitCryptMakeVars:
      if v.startsWith("CXXFLAGS="): cxxflags = v
    # A command-line CXXFLAGS replaces the Makefile's `+= -std=c++11`, so
    # the assignment has to carry it.
    check "-std=c++11" in cxxflags
    check "-DOPENSSL_API_COMPAT=0x30000000L" in cxxflags
    check "PREFIX=/usr" in GitCryptMakeVars
    # The manual page needs DocBook XSL, which the catalog does not carry.
    check "ENABLE_MAN=no" in GitCryptMakeVars

  test "writes a PATH lookup, not its own install path, into .git/config":
    check "our_exe_path()" in GitCryptFilterPathPatch
    check "= \"git-crypt\"" in GitCryptFilterPathPatch
    # The patch fails the build when it no longer applies, instead of
    # silently leaving the absolute path in.
    check "grep -q" in GitCryptFilterPathPatch
