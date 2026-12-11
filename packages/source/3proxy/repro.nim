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
## project has a switch for each.
##
## Install layout. `cmake_package` installs with `cmake --install --prefix
## <staged tree>/usr` and no DESTDIR, so an absolute install destination
## would write to the build host. Upstream 1.0.5 has several: the counter
## directory `/opt/3proxy` and the service files (`/etc/init.d`, the
## systemd unit directory the build host's pkg-config reports or
## `/lib/systemd/system`, `/usr/local/etc/rc.d`, `/Library/LaunchDaemons`).
## Whether Linux gets a systemd unit or an init.d script depends on whether
## the build host has systemd's pkg-config file. With DESTDIR empty, the
## last install rule also runs `scripts/postinstall.sh`, which creates a
## `proxy` user and chowns `/opt/3proxy` on the build host.
## `ThreeProxySrcPatches` edits `CMakeLists.txt` before configure, like
## Nixpkgs' postPatch:
##
##   * `/opt/3proxy` is not created: it is runtime state for the `counter`
##     command, for the system configuration to provide where it is used.
##   * The systemd unit is always installed, at `usr/lib/systemd/system`.
##     The other platforms' destinations become relative, as in Nixpkgs.
##   * The postinstall rule is removed. The unit runs the daemon as
##     `proxy:proxy`, a user and group the image's declarative user
##     configuration provides.
##   * The sample configuration goes to `etc/3proxy` in the staged tree,
##     `../etc/3proxy` from the `usr` prefix.
##
## The patch step fails if an absolute destination or the postinstall rule
## is left. It then appends `staged-install-check.cmake` as the last install
## rule; that fails the build if any installed file lies outside the staged
## tree.
##
## `CMAKE_INSTALL_PREFIX=/usr` replaces the constructor's staged prefix at
## configure time only, so the files configure writes name the installed
## paths: the unit runs `/usr/bin/3proxy /etc/3proxy/3proxy.cfg`
## (GNUInstallDirs maps `etc` to `/etc` under `/usr`), and the sample
## configuration and `add3proxyuser` name the same paths. The binaries embed
## no install path.
##
## The cache variables pin what upstream otherwise detects: OpenSSL and
## PCRE2 on, wolfSSL, PAM and ODBC off, which is what the Nixpkgs build gets
## from its inputs (openssl and pcre2). The build therefore does not change
## with what else is installed.
##
## `tests/run_upstream_tests.py` runs upstream's own suite (`tests/run.py`
## in the release, 30 cases) against the staged daemon, as Nixpkgs' check
## phase does. Run it after `repro build`:
##
##   python3 packages/source/3proxy/tests/run_upstream_tests.py
##
## The suite runs unprivileged, as in Nixpkgs' build sandbox; started as
## root, the script runs it as uid 65534. The one privileged part, the
## `transparent` case's NAT redirect rule, then skips and leaves the host's
## packet filter alone. Run as root, that part also fails one check in
## 1.0.5: the decoy server's rule `http data * *` serves no path, because
## `*` does not match across `/`, so the request gets a 404 body instead
## of the 13 bytes the check expects. The defect is in upstream's test, not
## in the build.
##
## Prior art: Nixpkgs `pkgs/by-name/_3/_3proxy/package.nix` (1.0.5: cmake,
## pkg-config, openssl, pcre2; its postPatch makes the absolute install
## destinations relative; its check phase runs upstream's `tests/run.py`)
## and Spack `_3proxy` (0.8.13, `make -f Makefile.Linux`). Neither has
## options, so none are mirrored.
##
## Build status: built in the cloud sandbox (V2). CMake found the
## catalog's openssl and pcre2: the daemon links `libssl.so.3`,
## `libcrypto.so.3` and `libpcre2-8.so.0`, `3proxy_crypt` the first two,
## and the standalone services only libc. Upstream's suite passed against
## that build: 498 checks, 4 skipped (the ftppr and smtpp modules are not
## built, the sandbox has no IPv6 loopback, and the redirect needs root).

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
    # Configure-time only: the install still goes to the staged tree.
    "CMAKE_INSTALL_PREFIX=/usr",
    "CMAKE_INSTALL_LIBDIR=lib",
    "3PROXY_USE_OPENSSL=ON",
    "3PROXY_USE_PCRE2=ON",
    "3PROXY_USE_WOLFSSL=OFF",
    "3PROXY_USE_PAM=OFF",
    "3PROXY_USE_ODBC=OFF",
  ]
  # Run in order from the recipe root, after the fetch and before configure
  # (see the header). Each edit is a no-op on a tree it has already edited.
  ThreeProxySrcPatches* = [
    "sed -i '/install(DIRECTORY DESTINATION \\/opt\\/3proxy)/d' " &
      "src/CMakeLists.txt",
    "sed -i 's|if(SYSTEMD_FOUND)|if(TRUE)|; " &
      "s|pkg_get_variable(SYSTEMD_UNIT_DIR systemd systemdsystemunitdir)|" &
      "set(SYSTEMD_UNIT_DIR lib/systemd/system)|' src/CMakeLists.txt",
    "sed -i 's| /etc/init.d| etc/init.d|; s| /Library/| Library/|; " &
      "s|\"/usr/local/etc/rc.d\"|\"usr/local/etc/rc.d\"|; " &
      "s|\"/lib/systemd/system\"|\"lib/systemd/system\"|' src/CMakeLists.txt",
    "sed -i '/# Run postinstall only for direct installs/,/^    \")$/d' " &
      "src/CMakeLists.txt",
    "sed -i 's|DESTINATION ${CMAKE_INSTALL_SYSCONFDIR}/3proxy)|" &
      "DESTINATION ../etc/3proxy)|' src/CMakeLists.txt",
    "if grep -En 'DESTINATION +/|_DIR \"/|postinstall' src/CMakeLists.txt; " &
      "then echo '3proxy: CMakeLists.txt still installs outside the prefix' " &
      ">&2; exit 1; fi",
    "cp staged-install-check.cmake " &
      "src/cmake/repro-staged-install-check.cmake",
    "grep -q repro-staged-install-check src/CMakeLists.txt || " &
      "printf '%s\\n' 'install(SCRIPT \"${CMAKE_CURRENT_SOURCE_DIR}/cmake/" &
      "repro-staged-install-check.cmake\")' >> src/CMakeLists.txt",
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
    ## TLS in the daemon (`ssl_serv`, `ssl_cli`, `ssl_mitm`), through
    ## `3PROXY_USE_OPENSSL`; 1.0.5 builds in what was the SSL plugin.
    "openssl"
    ## Regular-expression filtering in the daemon (`libpcre2-8`), through
    ## `3PROXY_USE_PCRE2`.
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
        cacheVars = @ThreeProxyCmakeOptions,
        srcPatches = @ThreeProxySrcPatches)
      for name in ThreeProxyExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl"
    "pcre2"
