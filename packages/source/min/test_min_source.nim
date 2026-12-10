## The `min` recipe: the release and its nimble closure are pinned to
## verifiable digests, the vendored prebuilt archives and their link flags
## are removed from a copy of the tree before the compile, and PCRE and
## OpenSSL come from the catalog.

import std/[os, strutils, unittest]

import repro_project_dsl

import ../nimble_vendor
import ./repro

let closure = parseNimbleVendorManifest(
  readFile(currentSourcePath().parentDir / NimbleVendorManifestName))

suite "minSource":
  test "pins release 0.48.1 from sourcehut by commit and archive digest":
    check MinSource.version == "v0.48.1"
    check MinSource.url == "https://git.sr.ht/~h3rald/min"
    check MinSource.commit.len == 40
    check MinSource.sha256.len == 64
    check MinTreeId.len == 40
    validateNimbleSource(MinSource)

  test "the manifest pins the required packages the compile imports":
    var names: seq[string]
    for dep in closure:
      names.add(dep.name)
    check names == @["htmlparser", "minline", "nimquery", "zippy"]
    # Imported only without link-time OpenSSL; not fetched.
    check "checksums" notin names
    check closure[1].url == "https://git.sr.ht/~h3rald/minline"
    check closure[3].version == "0.5.14"

  test "declares the toolchain, the patch tools and the linked libraries":
    let nativeDeps = registeredNativeBuildDeps("minSource")
    for tool in ["nim >=2.3", "gcc >=11", "find", "sed", "grep", "git",
                 "sha256sum", "tar", "mv"]:
      check tool in nativeDeps
    let buildDeps = registeredBuildDeps("minSource")
    let runtimeDeps = registeredRuntimeDeps("minSource")
    for lib in ["pcre", "openssl >=3.0"]:
      check lib in buildDeps
      check lib in runtimeDeps

  test "patches a copy of the tree, never the fetched one":
    let script = nimApplicationScript("/r", "/r/b", MinApplication, closure,
      @[])
    let copyAt = script.find("cp -a '/r/" & NimbleSourcesSubdir &
      "/min/.' '/r/b/tree/'")
    let patchAt = script.find("(cd '/r/b/tree' && find . -name '*.a' -delete")
    let compileAt = script.find("'nim' 'c'")
    check copyAt >= 0
    check patchAt > copyAt
    check compileAt > patchAt
    check "sed -i 's|{\\.passL:.*\\.}|discard|g'" in script
    check "if grep -rn --include='*.nim' 'passL' .; then" in script
    check "'/r/b/tree/min.nim'" in script
    check "'/r/" & NimbleSourcesSubdir & "/min/min.nim'" notin script

  test "links the catalog's PCRE and OpenSSL at build time":
    var app = MinApplication
    app.nimArgs.add(minLinkArgs("/p/usr", "/o/usr"))
    let script = nimApplicationScript("/r", "/r/b", app, closure, @[])
    for word in ["'-d:release'", "'-d:ssl'", "'-d:static'",
                 "'-d:useOpenSsl3'", "'--dynlibOverride:pcre'",
                 "'--dynlibOverride:ssl'", "'--dynlibOverride:crypto'",
                 "'--gcc.exe:gcc'", "'--gcc.linkerexe:gcc'",
                 "'--passL:-L/p/usr/lib'", "'--passL:-lpcre'",
                 "'--passL:-L/o/usr/lib64'", "'--passL:-L/o/usr/lib'",
                 "'--passL:-lssl'", "'--passL:-lcrypto'",
                 "'--noNimblePath'", "'--out:/r/b/min'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/minline'",
                 "'--path:/r/" & NimbleSourcesSubdir & "/zippy/src'"]:
      check word in script
    check script.find("'--passL:-L/p/usr/lib'") <
      script.find("'--passL:-lpcre'")
    check "cp '/r/b/min' '/r/b/destdir/usr/bin/min'" in script
