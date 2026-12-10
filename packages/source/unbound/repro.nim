## unbound built from its upstream release tarball.
##
## unbound is NLnet Labs' validating, recursive and caching DNS resolver.
## This recipe builds the daemon, its tools (`unbound-checkconf`,
## `unbound-control`, `unbound-control-setup`, `unbound-anchor`,
## `unbound-host`) and `libunbound`. Running it as a service belongs to the
## system configuration, not to this package, so the recipe stops at the
## installed files.
##
## ## Source and digest
##
## 1.26.3, the current release. The SHA-256 is the one upstream publishes
## beside the tarball (`unbound-1.26.3.tar.gz.sha256`); it matched the bytes
## downloaded on 2026-12-10, and the tarball's PGP signature verified. Not
## built with `repro`: its configure line and build were run by hand in the
## cloud sandbox, where `unbound-checkconf` accepted a sample configuration.
##
## ## Configuration
##
## Mirrors nixpkgs' `unbound` (Spack has no unbound package), with these
## differences:
##
## * No libevent. unbound's configure defaults to `--without-libevent`,
##   which builds its own select()-based event loop (`util/mini_event.c`);
##   the flag is spelled out here. That loop is bounded by `FD_SETSIZE`, so
##   the outgoing port range is smaller than with libevent; for a desktop's
##   local resolver that is ample.
## * No nettle: nixpkgs' "slim" second libunbound build, linked against
##   nettle instead of OpenSSL, is not reproduced.
##
## Kept from nixpkgs: flex and bison, OpenSSL and expat (all required: the
## release ships its configuration lexer and parser pregenerated, but
## configure looks for them in the build directory, so an out-of-tree build
## like this one generates them again), `--sysconfdir=/etc`,
## `--localstatedir=/var`, the daemon and tools installed under `usr/bin`
## (`--sbindir`), `--enable-pie` and `--enable-relro-now`. The default root
## trust anchor is `/etc/unbound/root.key`, which `unbound-anchor` creates.
##
## configure looks for `<prefix>/include/openssl/ssl.h` and
## `<prefix>/include/expat.h` in a list of directories rather than asking
## pkg-config, so each prefix is read from the library's pkg-config include
## path, falling back to `/usr` where that path is the system one. configure
## records its own command line in `config.h` (`unbound -V` prints it); the
## step after configure removes those two directories from it, as nixpkgs
## does, so the binary does not depend on where its dependencies lay.
##
## Three configuration values mirror nixpkgs' flags that need no further
## dependency, with its defaults: `withLto` (on; off passes
## `--disable-flto`), `enableSubnet` (EDNS client subnet, off) and
## `enableTfo` (TCP Fast Open for client and server, off); nixpkgs calls the
## last two `withECS` and `withTFO`. nixpkgs' systemd,
## DNS-over-HTTPS (nghttp2), DNSCrypt (libsodium), cachedb (hiredis), DNSTAP
## and Python module options are not offered: each needs a library this
## recipe does not declare, and a configuration value cannot add a build
## dependency here.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  UnboundVersion* = "1.26.3"
  UnboundSourceUrl* =
    "https://nlnetlabs.nl/downloads/unbound/unbound-" & UnboundVersion &
      ".tar.gz"
  UnboundSourceHash* =
    "9a5d920d9bfbfda561a9e14fad286f3d76906d037c5a152c75c895539da5df04"
  UnboundSourceRepository* = "https://github.com/NLnetLabs/unbound"
  UnboundWithLtoConfigKey* = "package.unboundSource.withLto"
  UnboundEnableSubnetConfigKey* = "package.unboundSource.enableSubnet"
  UnboundEnableTfoConfigKey* = "package.unboundSource.enableTfo"
  UnboundExecutables* = [
    "unbound",
    "unbound-checkconf",
    "unbound-control",
    "unbound-anchor",
    "unbound-host",
  ]
  UnboundNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "flex",
    "bison",
    "pkg-config",
    "sed",
    "grep",
    "awk",
  ]
  UnboundBuildDeps* = [
    "openssl >=3.0",
    "expat >=2.4",
  ]
  UnboundPrefixScript =
    "\"$(pkg-config --cflags-only-I $1 | " &
      "sed -n 's|^ *-I\\([^ ]*\\)/include.*|\\1|p' | grep . || echo /usr)\""

proc unboundDependencyPrefix*(pkgConfigName: string): string =
  ## A shell word, expanded by the configure step's shell, naming the prefix
  ## that holds `include/` of the pkg-config package `pkgConfigName`.
  UnboundPrefixScript.replace("$1", pkgConfigName)

proc unboundConfigureOptions*(withLto: bool = true;
                              enableSubnet: bool = false;
                              enableTfo: bool = false): seq[string] =
  result = @[
    "--disable-static",
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--sbindir=/usr/bin",
    "--with-ssl=" & unboundDependencyPrefix("openssl"),
    "--with-libexpat=" & unboundDependencyPrefix("expat"),
    "--without-libevent",
    "--with-pthreads",
    "--enable-pie",
    "--enable-relro-now",
  ]
  if not withLto:
    result.add("--disable-flto")
  if enableSubnet:
    result.add("--enable-subnet")
  if enableTfo:
    result.add("--enable-tfo-client")
    result.add("--enable-tfo-server")

const UnboundPostConfigure* =
  "sed -i -E 's#--with-(ssl|libexpat)=[^ \"]*#--with-\\1#g' config.h"
  ## Removes the dependency directories from the configure line recorded
  ## in `config.h` (`CONFCMDLINE`).

package unboundSource:
  versions:
    "1.26.3":
      sourceRevision = "release-" & UnboundVersion
      sourceUrl = UnboundSourceUrl
      sourceRepository = UnboundSourceRepository

  fetch:
    url: UnboundSourceUrl
    sha256: UnboundSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure looks for the pregenerated `util/configlexer.c` in the
    ## build directory, not the source tree, and refuses to go on without a
    ## lexer and a parser generator to make it.
    "flex"
    "bison"
    ## Read for the OpenSSL and expat include directories.
    "pkg-config"
    "sed"
    "grep"
    "awk"

  buildDeps:
    "openssl >=3.0"
    "expat >=2.4"

  config:
    withLto: bool = true
    enableSubnet: bool = false
    enableTfo: bool = false

  library libUnbound:
    ## `libunbound.so.8`, `unbound.h` and `libunbound.pc`.
    discard

  executable unbound:
    discard
  executable `unbound-checkconf`:
    discard
  executable `unbound-control`:
    discard
  executable `unbound-anchor`:
    discard
  executable `unbound-host`:
    discard

  build:
    setCurrentOwningPackageOverride("unboundSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = unboundConfigureOptions(
          withLto = readConfigurable[bool](UnboundWithLtoConfigKey),
          enableSubnet = readConfigurable[bool](UnboundEnableSubnetConfigKey),
          enableTfo = readConfigurable[bool](UnboundEnableTfoConfigKey)),
        postConfigureCommands = @[UnboundPostConfigure],
        configureOutputFiles = @["Makefile", "config.h"])
      discard pkg.library("libUnbound")
      for name in UnboundExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `unbound-control-setup` runs `openssl` to create the control keys.
    "openssl >=3.0"
    "expat >=2.4"
