## `rbw` from source: the unofficial Bitwarden command-line client and its
## agent.
##
## One crate, two commands. `rbw` is the client; `rbw-agent` is the
## background process `rbw` starts on first use and talks to over a socket.
## The agent holds the unlocked keys in memory and locks again after a
## timeout, the way `ssh-agent` and `gpg-agent` do, so `rbw get <name>`
## works without a session key in the environment. It speaks to Bitwarden
## and to Vaultwarden servers (`packages/source/vaultwarden`). `rbw` starts
## the agent as `$RBW_AGENT` or else `rbw-agent` from `PATH`, and refuses an
## agent of another version, so this recipe publishes both from one build.
##
## ## What the version pins
##
## 1.15.0, the latest release of https://github.com/doy/rbw and of the
## `rbw` crate on crates.io (December 2025; the repository's one later
## commit only moves where its `.deb` packages are published). The source is
## the crates.io archive, which carries upstream's `Cargo.lock`; its
## `.cargo_vcs_info.json` names commit
## `e673049e1fe58a1d266ce64722ea467e2edb9c2a`, the one tag `1.15.0` points
## at, and every file it shares with that commit is identical.
##
## Digest: the `cksum` the crates.io index publishes for `rbw` 1.15.0
## (`https://index.crates.io/3/r/rbw`). The archive downloaded on
## 2026-12-10 (126 940 bytes) hashes to it.
##
## Nixpkgs (`pkgs/by-name/rb/rbw/package.nix`) now builds a fork under this
## name, https://github.com/TimotheFCN/rbw-ng, which calls itself the
## maintained continuation of rbw (same commands, configuration and
## database) and is not published on crates.io. This recipe stays with the
## upstream the package name stands for; moving to the fork is a separate
## decision.
##
## ## The lockfile deviates from upstream's
##
## Upstream's `Cargo.lock` (December 2025) pins crate versions that
## published RustSec advisories cover, among them the TLS stack `rbw-agent`
## talks to the server through. This recipe therefore does NOT build
## against upstream's lockfile as shipped. Before anything compiles, the
## step `emitRbwLockRefreshAction` applies
## `patches/rbw-1.15.0-cargo-lock-refresh.patch` to the extracted
## `Cargo.lock`, and checks the file's SHA-256 before (upstream's,
## `RbwUpstreamLockSha256`) and after (`RbwRefreshedLockSha256`). Every
## change is a semver-compatible update made with `cargo update -p <crate>`
## (`--precise` for tokio), so `Cargo.toml` is untouched and `--locked`
## holds. Drop the patch at the first upstream release whose lockfile
## carries these versions or newer.
##
## Bumped to fix a published advisory:
##
##   - rustls 0.23.35 -> 0.23.49: RUSTSEC-2026-0285, RUSTSEC-2026-0346,
##     RUSTSEC-2026-0348, RUSTSEC-2026-0349.
##   - rustls-webpki 0.103.8 -> 0.103.17: RUSTSEC-2026-0049,
##     RUSTSEC-2026-0098, RUSTSEC-2026-0099, RUSTSEC-2026-0104,
##     RUSTSEC-2026-0382.
##   - bytes 1.11.0 -> 1.12.2: RUSTSEC-2026-0007.
##   - url 2.5.7 -> 2.5.9: RUSTSEC-2026-0592.
##   - serde_json 1.0.147 -> 1.0.157: RUSTSEC-2026-0649, RUSTSEC-2026-0650,
##     RUSTSEC-2026-0659.
##   - anyhow 1.0.100 -> 1.0.105: RUSTSEC-2026-0190.
##   - tokio 1.48.0 -> 1.54.2: RUSTSEC-2026-0386.
##   - rustix 1.1.3 -> 1.1.6: RUSTSEC-2026-0486.
##   - rand 0.8.5 -> 0.8.8 and 0.9.2 -> 0.9.5: RUSTSEC-2026-0097.
##   - quick-xml 0.37.5 -> 0.41.0, through wayland-scanner 0.31.7 -> 0.31.11
##     (the build-time Wayland protocol generator of the clipboard
##     feature): RUSTSEC-2026-0194, RUSTSEC-2026-0195.
##   - quinn-proto 0.11.13 -> 0.11.19: RUSTSEC-2026-0037, RUSTSEC-2026-0185,
##     RUSTSEC-2026-0338, RUSTSEC-2026-0339, RUSTSEC-2026-0340,
##     RUSTSEC-2026-0342, RUSTSEC-2026-0523, RUSTSEC-2026-0524.
##   - quinn-udp 0.5.14 -> 0.5.16: RUSTSEC-2026-0538.
##
## (quinn is in the lockfile through reqwest's optional HTTP/3 support,
## which rbw does not enable, so neither quinn crate is compiled for Linux;
## they are updated so the lockfile carries no advisory it can avoid.)
##
## Moved because one of the updates above requires it:
##
##   - form_urlencoded 1.2.2 -> 1.2.3: required by url 2.5.9.
##   - zmij 0.1.9 -> 1.0.23: required by serde_json 1.0.157.
##   - mio 1.1.1 -> 1.2.6, socket2 0.6.1 -> 0.6.7, tokio-macros
##     2.6.0 -> 2.7.2 and syn 3.0.10 (added; syn 2 stays for the other
##     proc macros): required by tokio 1.54.2.
##   - linux-raw-sys 0.11.0 -> 0.12.1: required by rustix 1.1.6.
##   - libc 0.2.178 -> 0.2.191: required both by tokio 1.54.2 (through
##     mio 1.2.6 and socket2 0.6.7) and by quinn-proto 0.11.19 (through
##     getrandom 0.4).
##   - added chacha20 0.10.2, cpufeatures 0.3.2, getrandom 0.4.4, r-efi
##     7.2.0, rand 0.10.5, rand_core 0.10.1 and rand_pcg 0.10.3: required
##     by quinn-proto 0.11.19.
##
## Moved because the locked version is yanked on crates.io:
##
##   - clipboard-win 5.4.1 -> 5.5.0 (Windows only), pin-project-lite
##     0.2.16 -> 0.2.19, spin 0.9.8 -> 0.9.9.
##
## ## Advisory status of the refreshed closure
##
## Checked against rustsec/advisory-db at commit
## `9af89d8dc6de67777f9d58b78106c8add835ea2b` (2026-12-11). Upstream's lock
## matched 36 advisory entries; the refreshed one matches these six, none of
## which has a semver-compatible fix:
##
##   - rsa 0.9.9, RUSTSEC-2023-0071 (Marvin timing side channel). There is
##     no fixed 0.9.x; the fix is the 0.10 series, which rbw 1.15.0 and
##     ssh-key 0.6 do not accept.
##   - crypto-bigint 0.5.5, RUSTSEC-2026-0387 (constant-time issues),
##     through elliptic-curve 0.13 (ssh-key's ECDSA keys); fixed only in
##     the semver-incompatible 0.7 series, from 0.7.9 (the fix first
##     shipped in 0.7.6, and 0.7.6 to 0.7.8 are yanked).
##   - curve25519-dalek 4.1.3, RUSTSEC-2026-0620. The advisory covers the
##     AVX-512 backend, which 4.1.x selects only when compiled with a
##     nightly rustc; the catalog's rustc is a stable release.
##   - daemonize 0.5.0 (RUSTSEC-2025-0069), humantime 2.3.0
##     (RUSTSEC-2026-0542) and pin-utils 0.1.0 (RUSTSEC-2026-0441): marked
##     unmaintained, no vulnerability.
##
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of the
## REFRESHED `Cargo.lock` (all from crates.io, none from git; every SHA-256
## equals the `cksum` the crates.io index publishes for that version),
## written by
##
##     nim r tools/cargo_vendor_manifest.nim <refreshed>/Cargo.lock \
##       packages/source/rbw/cargo-vendor.manifest
##
## The build is `cargo build --locked --offline` against it.
##
## ## Toolchain
##
## Rust 1.85 or newer. rbw itself declares `rust-version` 1.82, but the
## refreshed closure has crates that declare 1.85 (tokio 1.54.2, rmp
## 0.8.15, rmpv 1.3.1, base64ct 1.8.1, quinn-proto 0.11.19, ...), and
## none declares more. TLS is rustls with the platform's root certificates
## (`reqwest` and `tokio-tungstenite` with `rustls-tls-native-roots`), so
## no OpenSSL is linked; Nixpkgs points `openssl-sys` at OpenSSL because
## the fork it builds needs it, 1.15.0 does not. The one crate that
## compiles C is `ring`, through the `cc` crate, and rustc links through
## `cc` as well, hence `gcc`. The lockfile step applies its patch with
## `git apply`, as `cabal_package` does, and checks digests with
## `sha256sum`.
##
## ## Options
##
## `clipboard` (default on) is upstream's one cargo feature and its
## default: `arboard` with Wayland data-control, pure Rust, for
## `rbw get --clipboard`. Off builds with `--no-default-features`.
##
## Not mirrored from Nixpkgs: `withFzf`, `withRofi` and `withPass` install
## the helper scripts under the crate's `bin/` (`rbw-fzf`, `rbw-rofi`,
## `pass-import`), and Nixpkgs also installs `git-credential-rbw` and
## generated shell completions. Each is a script beside the two commands,
## not part of the cargo build, and the first three need fzf, rofi and pass
## at run time, which this catalog does not realize.
##
## ## Run time
##
## `rbw-agent` asks for the master password through `pinentry` (the program
## name is the configuration's `pinentry`, `pinentry` by default, as in
## upstream's own `.deb`), and TLS verifies servers against the system's CA
## certificates, so both are `runtimeDeps:`. rbw finds the roots at run
## time through rustls-native-certs 0.8.2 and openssl-probe 0.1.6 (the
## usual `/etc/ssl` locations, or `SSL_CERT_FILE` / `SSL_CERT_DIR`), so
## the catalog's `ca-certificates` reaches rbw only when it is installed
## at `/etc/ssl`, as for curl and lftp. `rbw --version` needs neither
## the agent nor pinentry. `rbw add` and `rbw edit` open `$VISUAL` or
## `$EDITOR`; SSO login opens a browser through `xdg-open`.
##
## Spack has no rbw package. The interface `packages/interfaces/rbw`
## declares no archive realization: upstream's prebuilt binaries embed the
## original lockfile's crates and cannot take the refresh above.
##
## ## Build record
##
## Built on 2026-12-13 on x86_64-linux (NixOS, glibc 2.40) with
## `repro build packages/source/rbw --tool-provisioning=path --daemon=off`
## (`CARGO_BUILD_JOBS=4`). The toolchain came from PATH: cargo and rustc
## 1.94.0 (the catalog's 1.94.0 release) and gcc 14.3.0. pinentry was on
## PATH. Path mode resolves a `runtimeDeps:` entry as a program on PATH,
## and `ca-certificates` is a data package, so a tool-profile sidecar
## (`ca-certificates.repro-tool-profile` on PATH) pointed that resolution
## at the host bundle `/etc/ssl/certs/ca-certificates.crt`. No build
## action reads it: the cargo edges set `SSL_CERT_FILE` and `SSL_CERT_DIR`
## to an empty file and an empty directory of their own, and neither
## built binary contains a `BEGIN CERTIFICATE` block. The graph had eight
## actions, among them the crate fetch, the lockfile refresh (the extracted
## `Cargo.lock` then hashed to `RbwRefreshedLockSha256`, with rustls
## 0.23.49 and rustls-webpki 0.103.17), the vendoring, `cargo build`
## and `cargo install`. The build wrote `.repro/output/install/usr/bin/rbw`
## (9 836 960 bytes) and `.../rbw-agent` (12 169 040 bytes), both dynamic
## against glibc and libgcc_s. `rbw --version` printed `rbw 1.15.0`.
## `rbw-agent --no-daemonize`, run with its directories in a scratch
## `HOME`, started and listened on its sockets until it was stopped after
## five seconds.
##
## rbw's own test suite is not an action of this recipe. It was run once,
## on 2026-12-13, to verify the refreshed lockfile: `cargo test --locked
## --offline` against the refreshed `Cargo.lock` and the vendored closure
## of the build above (cargo 1.94.0, `RUST_TEST_THREADS=2`) passed 14
## tests (3 in the library and 11 in the `rbw` binary), none failed, none
## ignored.

import std/[os, strutils]

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RbwVersion* = "1.15.0"
  RbwCrateUrl* =
    "https://static.crates.io/crates/rbw/rbw-" & RbwVersion & ".crate"
  RbwCrateSha256* =
    "898e7d86dbccf69ff93dead68d3d20aef9a4b2ac8d0ac12ceba5885c9a92e9b9"
  RbwClipboardConfigKey* = "package.rbwSource.clipboard"
    ## The key of the `clipboard` configurable the `config:` block declares.
  RbwLockPatch* = "patches/rbw-1.15.0-cargo-lock-refresh.patch"
    ## The lockfile refresh, relative to this recipe's directory.
  RbwUpstreamLockSha256* =
    "0b78ca6ebdfbd3d5f8b7ca5d8e60edbc1d22fe82fe9d2c2fdc3f386492748509"
    ## `Cargo.lock` as the 1.15.0 crate ships it.
  RbwRefreshedLockSha256* =
    "bd676485c426b8066332d285de056edc59557d1b7e49e31f6ec9a0416e6e8425"
    ## `Cargo.lock` after the patch; `cargo-vendor.manifest` is its closure.
  RbwLockRefreshActionId* = "rbw-cargo-lock-refresh"
  RbwSourceSubdir = "src"
    ## Where `fetch:` extracts the crate (no `extractedRoot` is named).

proc rbwClipboardRequested*(): bool =
  ## Whether this build keeps upstream's default `clipboard` feature: the
  ## `clipboard` configurable, `true` unless overridden. Read through the
  ## key-only reader, so a misspelt key fails instead of answering with a
  ## default.
  readConfigurable[bool](RbwClipboardConfigKey)

proc rbwLockRefreshStamp*(projectRoot: string): string =
  projectRoot / ".repro" / "build" / "rbw-cargo-lock-refresh.stamp"

proc rbwLockRefreshScript*(projectRoot: string): string =
  ## Patch upstream's `Cargo.lock` into the refreshed one, in the extracted
  ## source. It runs after every fetch (which re-extracts the tree), so it
  ## accepts a lockfile that is already refreshed, and refuses one that is
  ## neither upstream's nor the refreshed one.
  proc q(v: string): string = v.replace("\\", "/").replace("\"", "\\\"")
  let src = projectRoot / RbwSourceSubdir
  let patch = projectRoot / RbwLockPatch
  let stamp = rbwLockRefreshStamp(projectRoot)
  result = "set -e; cd \"" & q(src) & "\"; "
  result.add("set -- $(sha256sum Cargo.lock); ")
  result.add("if [ \"$1\" = " & RbwUpstreamLockSha256 & " ]; then " &
    "GIT_CEILING_DIRECTORIES=\"" & q(projectRoot) & "\" " &
    "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null " &
    "git apply -p1 --whitespace=nowarn \"" & q(patch) & "\"; " &
    "set -- $(sha256sum Cargo.lock); fi; ")
  result.add("if [ \"$1\" != " & RbwRefreshedLockSha256 & " ]; then " &
    "echo \"rbw: Cargo.lock is $1, neither upstream's nor the refreshed " &
    "lockfile\" >&2; exit 1; fi; ")
  result.add("mkdir -p \"" & q(parentDir(stamp)) & "\"; ")
  result.add("printf '%s\\n' " & RbwRefreshedLockSha256 & " > \"" &
    q(stamp) & "\"")

proc emitRbwLockRefreshAction*(projectRoot, fetchStamp: string):
    BuildActionDef =
  ## The step between the source fetch and the cargo build that applies the
  ## lockfile refresh. Ordered after the fetch by its stamp; the cargo
  ## build and install order after this step's stamp (see
  ## `emitRbwSourceBuild`). Not cacheable: the fetch re-extracts the
  ## tree on every run, so the patch has to be applied again each time. Its
  ## stamp's content is fixed, so the compile's cache key does not move.
  buildAction(
    id = RbwLockRefreshActionId,
    call = inlineExecCall(@["sh", "-c", rbwLockRefreshScript(projectRoot)],
      projectRoot),
    inputs = @[fetchStamp, projectRoot / RbwLockPatch],
    outputs = @[rbwLockRefreshStamp(projectRoot)],
    cacheable = false,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = "rbw.cargo-lock-refresh",
    toolIdentityRefs = @["sh", "sha256sum", "git", "mkdir"])

proc addActionInput(actionId, input: string) =
  for action in registeredBuildActions():
    if action.id == actionId:
      var inputs = action.inputs
      inputs.add(input)
      setRegisteredActionInputs(actionId, inputs)
      return
  raise newException(ValueError, "rbw: no registered action " & actionId)

proc emitRbwSourceBuild*(projectRoot = activeProviderProjectRoot()):
    CargoPackageResult =
  ## The `build:` block: `cargo_package` for both commands, with the
  ## lockfile refresh ordered between the fetch and the compile.
  result = cargo_package(noDefaultFeatures = not rbwClipboardRequested())
  discard result.executable("rbw")
  discard result.executable("rbw-agent")
  if projectRoot.len > 0:
    # `cargo_package` emitted the fetch as `cargo-fetch-rbwSource`; its one
    # output is the stamp the refresh orders after.
    var fetchStamp = ""
    for action in registeredBuildActions():
      if action.id == "cargo-fetch-rbwSource" and action.outputs.len > 0:
        fetchStamp = action.outputs[0]
    if fetchStamp.len == 0:
      raise newException(ValueError,
        "rbw: the source fetch action was not emitted; the lockfile " &
        "refresh has nothing to order after")
    let refresh = emitRbwLockRefreshAction(projectRoot, fetchStamp)
    addActionInput(result.compileEdge.id, refresh.outputs[0])
    addActionInput(result.installEdge.id, refresh.outputs[0])

package rbwSource:
  versions:
    "1.15.0":
      sourceRevision = RbwVersion
      sourceUrl = RbwCrateUrl
      sourceRepository = "https://github.com/doy/rbw.git"

  fetch:
    url: RbwCrateUrl
    sha256: RbwCrateSha256
    # A `.crate` wraps its tree in one `rbw-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.85"
    "rustc >=1.85"
    # `ring` compiles C through the `cc` crate, and rustc links the
    # executables (and every build script) through `cc`.
    "gcc >=11"
    # The lockfile refresh: `git apply`.
    "git"

  config:
    ## Upstream's default cargo feature: clipboard support through
    ## `arboard` (pure Rust, X11 and Wayland data-control).
    clipboard: bool = true

  executable rbw:
    ## The client.
    discard

  executable `rbw-agent`:
    ## The background agent the client starts and talks to.
    discard

  build:
    setCurrentOwningPackageOverride("rbwSource")
    try:
      discard emitRbwSourceBuild()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pinentry"
    "ca-certificates"
