## `libevent` built from the upstream 2.1.13-stable release source
## distribution.
##
## The event-notification library tmux is written against. It is a library
## of its own rather than a part of the tmux recipe because tmux is one of
## many consumers (memcached, Tor, ntp and transmission link it too), and a
## second copy inside each of them would be a second version to keep
## patched.
##
## ## Where the digest comes from
##
## libevent publishes a detached OpenPGP signature for its release tarballs
## but no checksum file, so the sha256 below was computed over the bytes
## downloaded from the release URL. It agrees with the digest Spack's
## `libevent` package pins for 2.1.13 and with the one nixpkgs pins (as an
## SRI hash) for the same tarball.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Prior art, and where this differs
##
## nixpkgs (`pkgs/by-name/li/libevent/package.nix`) and Spack's builtin
## `libevent` package both configure the tarball with no flags beyond the
## OpenSSL switch, which both default on. This recipe keeps that default as
## the `openssl` option. What it adds:
##
## * `--disable-samples` and `--disable-libevent-regress`: both are
##   `noinst_PROGRAMS` that `make all` compiles and `make install` never
##   installs -- about thirty programs, one of which links OpenSSL again --
##   and nixpkgs does not run them either (`doCheck = false`).
## * `--disable-static`, the nixpkgs default for every autotools package.
##   Spack keeps the archives; nothing in this catalog links libevent
##   statically.
##
## nixpkgs carries one patch, which stops libevent redefining
## `BIO_get_init()` for LibreSSL. The OpenSSL this catalog builds defines it
## itself, so the patch has nothing to fix here.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibeventVersion* = "2.1.13"
  LibeventReleaseTag* = "release-" & LibeventVersion & "-stable"
  LibeventSourceUrl* =
    "https://github.com/libevent/libevent/releases/download/" &
    LibeventReleaseTag & "/libevent-" & LibeventVersion & "-stable.tar.gz"
  LibeventSourceSha256* =
    "f7e9383b8c0baa81b687e5b5eecc01beefaf1b19b64151d95ed61647fe7a315c"

  LibeventOpensslConfigKey* = "package.libeventSource.openssl"
    ## The key of the `openssl` option the `config:` block declares.

  LibeventBaseConfigureOptions* = [
    # The tarball carries a generated `configure`; a timestamp skew after
    # extraction must not send make looking for `autoreconf`.
    "--disable-dependency-tracking",
    "--disable-static",
    "--disable-samples",
    "--disable-libevent-regress",
  ]

func libeventConfigureOptions*(openssl: bool = true): seq[string] =
  ## The configure options for one setting of the `openssl` option. A pure
  ## function, so the build and the tests render the same flags.
  ##
  ## With OpenSSL on, `libevent_openssl` is built and a missing OpenSSL is a
  ## configure error ("openssl is a must but can not be found") rather than
  ## a quietly smaller library. Off, the flag removes it explicitly instead
  ## of relying on detection.
  result = @LibeventBaseConfigureOptions
  if not openssl:
    result.add("--disable-openssl")

proc libeventOpensslRequested*(): bool =
  ## The `openssl` option as this build sees it: `true` unless overridden.
  readConfigurable[bool](LibeventOpensslConfigKey)

package libeventSource:
  versions:
    "2.1.13":
      sourceRevision = LibeventReleaseTag
      sourceUrl = LibeventSourceUrl
      sourceRepository = "https://github.com/libevent/libevent.git"

  fetch:
    url: LibeventSourceUrl
    sha256: LibeventSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # configure asks pkg-config for `openssl.pc` first; Spack declares it
    # for the same reason.
    "pkg-config"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # `libevent_openssl`'s TLS bufferevents. Declared whatever the
    # `openssl` option says, because a dependency list cannot depend on an
    # option; with the option off it goes unused.
    "openssl"

  config:
    ## Build `libevent_openssl`, the TLS bufferevent layer. On by default,
    ## as in nixpkgs (`sslSupport`) and Spack (`+openssl`).
    openssl: bool = true

  library libEvent:
    ## `libevent.so`: the core plus the extra protocols (DNS, HTTP, RPC),
    ## for consumers that link the historical all-in-one library.
    discard

  library libEventCore:
    ## `libevent_core.so`: the event loop and buffers alone. tmux links
    ## this one.
    discard

  library libEventExtra:
    ## `libevent_extra.so`: the DNS, HTTP and RPC protocol layers.
    discard

  library libEventPthreads:
    ## `libevent_pthreads.so`: the pthread-based locking hooks.
    ##
    ## `libevent_openssl.so` is installed beside these when the `openssl`
    ## option is on, with its `libevent_openssl.pc`, but it is not declared
    ## here: an artifact list cannot depend on an option, and a build with
    ## the option off would fail staging an artifact it never produced.
    discard

  build:
    setCurrentOwningPackageOverride("libeventSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = libeventConfigureOptions(
          openssl = libeventOpensslRequested()))
      discard pkg.library("libEvent")
      discard pkg.library("libEventCore")
      discard pkg.library("libEventExtra")
      discard pkg.library("libEventPthreads")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl"
