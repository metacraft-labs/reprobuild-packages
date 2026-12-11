## Tests for the from-source ``gnutlsSource`` recipe.
##
## The first suite pins the recipe itself: the signed 3.8.14 release
## tarball, the dependency blocks (nettle >= 3.10, GMP, the catalog's
## libtasn1, zlib and brotli), the configure flag sequence and its
## configurables, and the single library artifact.
##
## The second suite checks a present build output (``repro build
## packages/source/gnutls``): the library, its ``gnutls.pc`` and header
## report 3.8.14, a program linked against it gets "3.8.14" from
## ``gnutls_check_version`` and finds TLS 1.0, TLS 1.1 and DTLS 1.0 missing
## from ``gnutls_protocol_list``, zlib and brotli are linked rather than
## loaded with ``dlopen``, and the library names the configured trust store.
## Without a build output it skips.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution
import repro_test_support/reasoned_skip

import repro_project_dsl

# Side-effect import: triggers the package macro which registers the
# fetch spec, dependency blocks, configurables and library artifact under
# ``gnutlsSource`` at module init time.
import ./repro

const ExpectedUrl =
  "https://www.gnupg.org/ftp/gcrypt/gnutls/v3.8/gnutls-3.8.14.tar.xz"

const ExpectedHash =
  "7e2d258071f5db9620aa7ff34259331d004f7beafa3eb18560cfaf60acfbf02a"

const ExpectedConfigureFlags = @[
  "--disable-static",
  "--disable-doc",
  "--without-p11-kit",
  "--disable-tools",
  "--disable-cxx",
  "--disable-tests",
  "--with-included-unistring",
  "--without-idn",
  "--with-system-priority-file=/etc/gnutls/config",
  "--disable-tls11-support",
  "--with-zlib=link",
  "--with-brotli=link",
  "--without-zstd",
  "--with-default-trust-store-file=/etc/ssl/certs/ca-certificates.crt",
  "--disable-libdane",
  "--without-tpm",
  "--without-tpm2",
]

const ExpectedLibraryDeps = @[
  "nettle >=3.10",
  "gmp >=6.2",
  "libtasn1 >=4.20",
  "zlib",
  "brotli >=1.2.1",
]

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  ## The shell command of the configure action the recipe emits.
  resetBuildActionRegistry()
  buildGnutlsSourcePackage()
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

proc configureFlags(): seq[string] =
  ## The ``--`` arguments the configure command passes, in order.
  let command = configureCommand()
  let at = command.find("../src/configure ")
  for word in command[at .. ^1].splitWhitespace()[1 .. ^1]:
    if word.startsWith("--") and not word.startsWith("--prefix="):
      result.add(word)

suite "gnutlsSource — from-source recipe":

  test "fetch spec carries the upstream 3.8.14 URL verbatim":
    let spec = registeredFetchSpec("gnutlsSource")
    check spec.packageName == "gnutlsSource"
    check spec.url == ExpectedUrl
    check spec.url == GnutlsSourceUrl

  test "fetch spec hash is the sha256 of the signed 3.8.14 tarball":
    let spec = registeredFetchSpec("gnutlsSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashHex == GnutlsSourceHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    let spec = registeredFetchSpec("gnutlsSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records 3.8.14 with the upstream tag + URL + repository":
    let vs = registeredVersions("gnutlsSource")
    check vs.len == 1
    check vs[0].version == "3.8.14"
    check vs[0].version == GnutlsVersion
    check vs[0].sourceRevision == "3.8.14"
    check vs[0].sourceUrl == ExpectedUrl
    check vs[0].sourceRepository == "https://gitlab.com/gnutls/gnutls"

  test "build and runtime dependencies are nettle, GMP, libtasn1, zlib and brotli":
    check registeredBuildDeps("gnutlsSource") == ExpectedLibraryDeps
    check registeredRuntimeDeps("gnutlsSource") == ExpectedLibraryDeps
    check registeredBuildDeps("gnutlsSource") == @GnutlsLibraryDeps
    check registeredAuthoredNativeBuildDeps("gnutlsSource") ==
      @GnutlsNativeBuildDeps

  test "configurables are registered with their defaults":
    for key in [GnutlsCxxConfigKey, GnutlsZlibConfigKey,
                GnutlsBrotliConfigKey]:
      check key in registeredConfigKeys()
    check not readConfigurable[bool](GnutlsCxxConfigKey)
    check readConfigurable[bool](GnutlsZlibConfigKey)
    check readConfigurable[bool](GnutlsBrotliConfigKey)

  test "configure registers the exact production flag sequence":
    check gnutlsConfigureOptions() == ExpectedConfigureFlags
    check configureFlags() == ExpectedConfigureFlags
    check configureCommand().contains("../src/configure --prefix=/usr " &
      ExpectedConfigureFlags.join(" ") & " ")

  test "configure no longer asks for the bundled libtasn1":
    # 3.8.14 removed --with-included-libtasn1; the catalog's libtasn1
    # recipe provides the library instead.
    check "--with-included-libtasn1" notin configureCommand()

  test "configure compiles out TLS 1.0, TLS 1.1 and DTLS 1.0":
    # RFC 8996 deprecates them; 3.8.14 still builds them unless told not to.
    let flags = configureFlags()
    check "--disable-tls11-support" in flags
    check "--enable-tls11-support" notin flags

  test "configure links zlib and brotli instead of loading them with dlopen":
    let flags = configureFlags()
    check "--with-zlib=link" in flags
    check "--with-brotli=link" in flags
    check "--without-zstd" in flags
    check flags.filterIt(it.startsWith("--with-zlib") or
      it.startsWith("--with-brotli")).allIt(it.endsWith("=link"))

  test "configure names the trust store and turns off what the catalog lacks":
    # Left to configure, the trust store is the first CA bundle on the
    # build machine, and DANE and both TPM backends follow whatever
    # libraries the build machine has.
    let flags = configureFlags()
    check "--with-default-trust-store-file=/etc/ssl/certs/ca-certificates.crt" in flags
    check flags.filterIt(it.startsWith("--with-default-trust-store")).len == 1
    for off in ["--disable-libdane", "--without-tpm", "--without-tpm2"]:
      check off in flags
    for on in ["--enable-libdane", "--with-tpm", "--with-tpm2"]:
      check flags.filterIt(it == on or it.startsWith(on & "=")).len == 0

  test "the cxx configurable builds the C++ wrapper":
    setConfigurable[bool](GnutlsCxxConfigKey, true)
    try:
      let flags = configureFlags()
      check "--enable-cxx" in flags
      check "--disable-cxx" notin flags
    finally:
      resetConfigurable(GnutlsCxxConfigKey)

  test "the zlib and brotli configurables turn compression off":
    setConfigurable[bool](GnutlsZlibConfigKey, false)
    setConfigurable[bool](GnutlsBrotliConfigKey, false)
    try:
      let flags = configureFlags()
      check "--without-zlib" in flags
      check "--without-brotli" in flags
      check "--with-zlib=link" notin flags
      check "--with-brotli=link" notin flags
    finally:
      resetConfigurable(GnutlsZlibConfigKey)
      resetConfigurable(GnutlsBrotliConfigKey)

  test "artifacts register a single library":
    # ``libGnutls`` is the only artifact and must be tagged ``dakLibrary``;
    # a mis-tagged kind would mis-route the install path (``lib/`` vs
    # ``bin/``).
    resetBuildActionRegistry()
    buildGnutlsSourcePackage()
    let arts = registeredArtifacts("gnutlsSource")
    check arts.len == 1
    check arts[0].packageName == "gnutlsSource"
    check arts[0].artifactName == "libGnutls"
    check arts[0].kind == dakLibrary

proc installUsr(selector: string): string =
  ## The ``usr`` tree of a sibling recipe's build output.
  currentSourcePath.parentDir.parentDir / selector / ".repro" / "output" /
    "install" / "usr"

suite "gnutls build output":
  test "a present build output: 3.8.14, no TLS 1.0/1.1, zlib and brotli linked":
    let usr = installUsr("gnutls")
    let library = usr / "lib" / "libgnutls.so.30"
    if not fileExists(library):
      skip("no build output in this checkout; run `repro build " &
        "packages/source/gnutls` first")
    else:
      let pc = readFile(usr / "lib" / "pkgconfig" / "gnutls.pc")
      check ("\nVersion: " & GnutlsVersion & "\n") in pc
      check readFile(usr / "include" / "gnutls" / "gnutls.h").contains(
        "#define GNUTLS_VERSION \"" & GnutlsVersion & "\"")

      # zlib and brotli are linked: they are DT_NEEDED entries, not
      # libraries the certificate-compression code loads by SONAME.
      let dynamic = uncontrolledExecCmdEx("readelf -d " & quoteShell(library))
      check dynamic.exitCode == 0
      for soname in ["libz.so.1", "libbrotlienc.so.1", "libbrotlidec.so.1",
                     "libtasn1.so.6", "libnettle.so", "libhogweed.so",
                     "libgmp.so"]:
        check ("Shared library: [" & soname) in dynamic.output
      # DANE is a separate library, and the TPM backends would be loaded
      # with dlopen: neither the DANE library nor the TPM code is built.
      check not fileExists(usr / "lib" / "libgnutls-dane.so.0")
      check not fileExists(usr / "lib" / "pkgconfig" / "gnutls-dane.pc")
      let image = readFile(library)
      for absent in ["libtspi", "libtss2"]:
        check absent notin image

      # The library names the configured trust store.
      check image.contains("/etc/ssl/certs/ca-certificates.crt\0")

      # A program linked against the built library reports its version,
      # then the protocols the library supports.
      let work = getTempDir() / "gnutls-version-check-" & $getCurrentProcessId()
      createDir(work)
      try:
        writeFile(work / "version.c", """
#include <stdio.h>
#include <gnutls/gnutls.h>
int main(void) {
  const char *v = gnutls_check_version(NULL);
  const gnutls_protocol_t *p;
  if (v == NULL) return 1;
  puts(v);
  for (p = gnutls_protocol_list(); *p != 0; p++) {
    const char *name = gnutls_protocol_get_name(*p);
    if (name != NULL) puts(name);
  }
  return 0;
}
""")
        var libDirs: seq[string]
        for dep in ["gnutls", "nettle", "gmp", "libtasn1", "zlib", "brotli"]:
          for dir in ["lib", "lib64"]:
            libDirs.add(installUsr(dep) / dir)
        let libPath = libDirs.join(":")
        let compile = uncontrolledExecCmdEx("gcc -o " &
          quoteShell(work / "version") & " " & quoteShell(work / "version.c") &
          " -I" & quoteShell(usr / "include") & " -L" &
          quoteShell(usr / "lib") & " -Wl,-rpath-link," & quoteShell(libPath) &
          " -lgnutls")
        check compile.exitCode == 0
        if compile.exitCode != 0:
          checkpoint(compile.output)
        else:
          let run = uncontrolledExecCmdEx("env LD_LIBRARY_PATH=" &
            quoteShell(libPath) & " " & quoteShell(work / "version"))
          check run.exitCode == 0
          let lines = run.output.strip().splitLines()
          check lines[0] == GnutlsVersion
          # --disable-tls11-support leaves TLS 1.2, TLS 1.3 and DTLS 1.2.
          let protocols = lines[1 .. ^1]
          checkpoint("supported protocols: " & protocols.join(" "))
          for current in ["TLS1.2", "TLS1.3", "DTLS1.2"]:
            check current in protocols
          for legacy in ["TLS1.0", "TLS1.1", "DTLS0.9", "DTLS1.0"]:
            check legacy notin protocols
      finally:
        removeDir(work)
