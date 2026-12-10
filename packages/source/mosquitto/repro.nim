## `mosquitto` from source: the Eclipse Mosquitto MQTT broker, its client
## library and the `mosquitto_pub` / `mosquitto_sub` / `mosquitto_rr`
## clients.
##
## MQTT is the publish/subscribe protocol of home automation and IoT
## devices; Mosquitto is the broker most of them are tested against, and
## its clients are the everyday way to watch and drive a topic. The build is
## upstream's CMake project.
##
## ## What the version pins, and why not 2.1
##
## 2.0.23, the latest release of the 2.0 line, released on the same day as
## 2.1.4. Mosquitto 2.1 makes cJSON a hard requirement:
## `find_package(cJSON CONFIG REQUIRED)` at the top level, and its
## installed `mosquitto.h` includes `<cjson/cJSON.h>`. This catalog has no
## cJSON package yet. In 2.0, cJSON is an option (`WITH_CJSON`), and with it
## off the broker, `libmosquitto` and the three clients build unchanged;
## only `mosquitto_ctrl` and the dynamic-security plugin, which need it, are
## left out, and `mosquitto_sub -F %j` prints JSON without MQTT v5
## properties. Moving to 2.1 needs a cJSON recipe that installs
## `cJSONConfig.cmake`.
##
## ## Options
##
## The `Mosquitto*` constants below are the build's switches, with the
## defaults this catalog builds. They mirror Spack's variants for the
## package (`+tls`, `~cjson` here, `~static`, `~c-ares`, `~websocket`) and
## Nixpkgs' `withSystemd` (off here: the catalog's broker is started by the
## developer, not by systemd's notify protocol). Turning one on adds its
## library to the build: OpenSSL for TLS (on), cJSON, c-ares or
## libwebsockets for the others, none of which the catalog has today.
## Documentation is always off: the man pages need xsltproc with DocBook
## stylesheets, and upstream's configure step fails without them.
##
## ## Provenance
##
## * Source digest: SHA-256 computed over the tarball downloaded from
##   mosquitto.org (2026-12-10). Upstream publishes an OpenPGP signature
##   (`.asc`, key A0D6EEA1DCAE49A635A3B2F0779B22DFB3E717B7) beside it but no
##   checksum.
## * Build: built in the cloud sandbox (V2), 2026-12-10: a path-mode
##   `repro build` against OpenSSL 3.6, then `mosquitto --version`,
##   `pkg-config --modversion libmosquitto` and one message published and
##   received through the broker on a loopback port.
##
## ## Prior art
##
## Spack (`mosquitto/package.py`) passes `DOCUMENTATION=no` and the
## variant switches above. Nixpkgs (`pkgs/by-name/mo/mosquitto`) packages
## 2.1 with cJSON, c-ares, libwebsockets and SQLite, all of which this
## recipe leaves out as described.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MosquittoVersion* = "2.0.23"
  MosquittoSourceUrl* =
    "https://mosquitto.org/files/source/mosquitto-" & MosquittoVersion &
      ".tar.gz"
  MosquittoSourceSha256* =
    "dc815cbd9f27db2fa7fcb06390f7ec1d65b5300827f4c1c7402e62ce9cfd5660"

  MosquittoWithTls* = true
    ## TLS listeners and clients, through OpenSSL (Spack `+tls`). Also what
    ## builds `mosquitto_passwd`.
  MosquittoWithCjson* = false
    ## cJSON (Spack `+cjson`): `mosquitto_ctrl`, the dynamic-security
    ## plugin and MQTT v5 properties in `mosquitto_sub`'s JSON output.
  MosquittoWithWebsockets* = false
    ## MQTT over WebSockets through libwebsockets (Spack `+websocket`).
  MosquittoWithSrv* = false
    ## DNS SRV lookup for clients, through c-ares (Spack `+c-ares`).
  MosquittoWithSystemd* = false
    ## sd_notify support in the broker (Nixpkgs `withSystemd`).
  MosquittoWithStaticLibraries* = false
    ## Static `libmosquitto.a` beside the shared library (Spack `+static`).

proc onOff(value: bool): string =
  if value: "ON" else: "OFF"

proc mosquittoCacheVars*(): seq[string] =
  ## The CMake cache entries the options above select.
  @[
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "WITH_TLS=" & onOff(MosquittoWithTls),
    "WITH_TLS_PSK=" & onOff(MosquittoWithTls),
    "WITH_CJSON=" & onOff(MosquittoWithCjson),
    "WITH_WEBSOCKETS=" & onOff(MosquittoWithWebsockets),
    "WITH_SRV=" & onOff(MosquittoWithSrv),
    "WITH_SYSTEMD=" & onOff(MosquittoWithSystemd),
    "WITH_STATIC_LIBRARIES=" & onOff(MosquittoWithStaticLibraries),
    "DOCUMENTATION=OFF",
  ]

package mosquittoSource:
  versions:
    "2.0.23":
      sourceRevision = "v" & MosquittoVersion
      sourceUrl = MosquittoSourceUrl
      sourceRepository = "https://github.com/eclipse-mosquitto/mosquitto.git"

  fetch:
    url: MosquittoSourceUrl
    sha256: MosquittoSourceSha256
    # The release tarball wraps its tree in `mosquitto-<version>/`.
    extractStrip: 1

  nativeBuildDeps:
    # 2.0.23 requires CMake 3.18.
    "cmake >=3.18"
    "ninja >=1.10"
    # The project enables C and C++: `libmosquittopp` is the C++ wrapper.
    "gcc >=11"

  buildDeps:
    # TLS (`MosquittoWithTls`), found through CMake's FindOpenSSL.
    "openssl >=1.1"

  config:
    discard

  library libmosquitto:
    discard

  library libmosquittopp:
    discard

  executable mosquitto:
    discard

  executable mosquitto_pub:
    discard

  executable mosquitto_sub:
    discard

  executable mosquitto_rr:
    discard

  executable mosquitto_passwd:
    discard

  build:
    setCurrentOwningPackageOverride("mosquittoSource")
    try:
      let pkg = cmake_package(srcDir = "./src", generator = "Ninja",
        cacheVars = mosquittoCacheVars())
      discard pkg.library("libmosquitto")
      discard pkg.library("libmosquittopp")
      # The broker installs under `sbin/`; the slice finds it there.
      discard pkg.executable("mosquitto")
      discard pkg.executable("mosquitto_pub")
      discard pkg.executable("mosquitto_sub")
      discard pkg.executable("mosquitto_rr")
      discard pkg.executable("mosquitto_passwd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=1.1"
