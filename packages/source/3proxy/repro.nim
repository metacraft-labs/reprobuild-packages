## 3proxy built from its upstream source release with CMake.
##
## 3proxy is a small proxy server suite: HTTP, SOCKS, port mappers and a TLS
## SNI proxy, run as services of one configured daemon or as standalone
## programs.
##
## The archive is the source tarball upstream attaches to its GitHub release.
## Its SHA-256 is the one upstream publishes in the release's
## `SHA256SUMS-src`, which is signed with the 3proxy release key; the bytes
## downloaded here (2026-12-10) hash to the same value. Nixpkgs fetches the
## GitHub tag archive instead, which is a different file.
##
## Build: upstream's CMake project, as Nixpkgs builds 1.0.5. Upstream also
## ships `Makefile.Linux`, which Spack uses for 0.8.x; that makefile
## installs a chroot layout under `/usr/local/3proxy` and chooses TLS, PCRE2
## and PAM by test-compiling against whatever is installed, while the CMake
## project has a switch for each. Nixpkgs' postPatch turns the absolute
## `/etc`, `/opt`, `/usr` and `/Library` install destinations into relative
## ones because Nix installs into `$out` without DESTDIR. This install is
## DESTDIR-staged, so those destinations land inside the staged tree as they
## are, and no patch is needed.
##
## The cache variables pin what upstream otherwise detects: OpenSSL and
## PCRE2 on, wolfSSL, PAM and ODBC off, which is what the Nixpkgs build gets
## from its inputs (openssl and pcre2). The build therefore does not change
## with what else is installed. `CMAKE_INSTALL_SYSCONFDIR=/etc` puts the
## configuration in `/etc/3proxy`, the directory the installed configuration
## names; with the default the file would land in `/usr/etc`.
##
## Prior art: Nixpkgs `pkgs/by-name/_3/_3proxy/package.nix` (1.0.5: cmake,
## pkg-config, openssl, pcre2) and Spack `_3proxy` (0.8.13, `make -f
## Makefile.Linux`). Neither has options, so none are mirrored.
##
## Build status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ThreeProxyVersion* = "1.0.5"
  ThreeProxySourceRepository* = "https://github.com/3proxy/3proxy"
  ThreeProxySourceUrl* =
    ThreeProxySourceRepository & "/releases/download/" & ThreeProxyVersion &
      "/3proxy-" & ThreeProxyVersion & ".tar.gz"
  ThreeProxySourceSha256* =
    "e9d2ba3d2511e3d992368b6ce107788eede14ad5a33093cafb61811bcc459d94"
  ThreeProxyBuildDir* = ".repro/build/3proxy"
  ThreeProxyCmakeOptions* = [
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_INSTALL_SYSCONFDIR=/etc",
    "3PROXY_USE_OPENSSL=ON",
    "3PROXY_USE_PCRE2=ON",
    "3PROXY_USE_WOLFSSL=OFF",
    "3PROXY_USE_PAM=OFF",
    "3PROXY_USE_ODBC=OFF",
  ]
  ThreeProxyNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja",
    "gcc >=11",
    "pkg-config",
  ]
  ThreeProxyLibraryDeps* = ["openssl", "pcre2"]
  ThreeProxyExecutables* = [
    "3proxy",
    "3proxy_crypt",
    "3proxy_proxy",
    "3proxy_socks",
    "3proxy_tcppm",
    "3proxy_udppm",
    "3proxy_tlspr",
  ]

package threeProxySource:
  versions:
    "1.0.5":
      sourceRevision = ThreeProxyVersion
      sourceUrl = ThreeProxySourceUrl
      sourceRepository = ThreeProxySourceRepository

  fetch:
    url: ThreeProxySourceUrl
    sha256: ThreeProxySourceSha256
    # The tarball's single top-level directory is `3proxy-1.0.5/`.
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja"
    "gcc >=11"
    ## Upstream's FindPCRE2 asks pkg-config for libpcre2-8 first.
    "pkg-config"

  buildDeps:
    ## TLS for the SSL plugin and `tlspr`, through `3PROXY_USE_OPENSSL`.
    "openssl"
    ## Regular-expression filtering (`libpcre2-8`), through `3PROXY_USE_PCRE2`.
    "pcre2"

  config:
    discard

  executable "3proxy":
    ## The daemon, driven by a configuration file (`3proxy <config>`).
    discard

  executable "3proxy_crypt":
    ## Hashes a password for the configuration's `users` lines.
    discard

  executable "3proxy_proxy":
    ## The standalone HTTP proxy service.
    discard

  executable "3proxy_socks":
    ## The standalone SOCKS 4/5 proxy service.
    discard

  executable "3proxy_tcppm":
    ## The standalone TCP port mapper.
    discard

  executable "3proxy_udppm":
    ## The standalone UDP port mapper.
    discard

  executable "3proxy_tlspr":
    ## The standalone TLS proxy that routes by SNI.
    discard

  build:
    setCurrentOwningPackageOverride("threeProxySource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = ThreeProxyBuildDir,
        generator = "Ninja",
        cacheVars = @ThreeProxyCmakeOptions)
      for name in ThreeProxyExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl"
    "pcre2"
