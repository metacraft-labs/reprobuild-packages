## `rbw` from source: the unofficial Bitwarden command-line client and its
## agent.
##
## One crate, two commands. `rbw` is the client; `rbw-agent` is the
## background process `rbw` starts on first use and talks to over a socket.
## The agent holds the unlocked keys in memory and locks again after a
## timeout, the way `ssh-agent` and `gpg-agent` do, so `rbw get <name>`
## works without a session key in the environment. It speaks to Bitwarden
## and to Vaultwarden servers (`packages/source/vaultwarden`).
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
## ## The dependency closure
##
## `cargo-vendor.manifest` beside this file pins every crate of that
## `Cargo.lock` (all from crates.io, none from git), written by
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/rbw/cargo-vendor.manifest
##
## The build is `cargo build --locked --offline` against it.
##
## ## Toolchain
##
## `rust-version` 1.82. TLS is rustls with the platform's root
## certificates (`reqwest` and `tokio-tungstenite` with
## `rustls-tls-native-roots`), so no OpenSSL is linked; Nixpkgs points
## `openssl-sys` at OpenSSL because the fork it builds needs it, 1.15.0
## does not. The one crate that compiles C is `ring`, through the `cc`
## crate, and rustc links through `cc` as well, hence `gcc`.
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
## certificates, so both are `runtimeDeps:`. `rbw --version` needs neither
## the agent nor pinentry. `rbw add` and `rbw edit` open `$VISUAL` or
## `$EDITOR`; SSO login opens a browser through `xdg-open`.
##
## Spack has no rbw package. Upstream's own static Linux x86_64 build of the
## same release is the archive realization of `packages/interfaces/rbw`.
##
## Built in the cloud sandbox (V2).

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

proc rbwClipboardRequested*(): bool =
  ## Whether this build keeps upstream's default `clipboard` feature: the
  ## `clipboard` configurable, `true` unless overridden. Read through the
  ## key-only reader, so a misspelt key fails instead of answering with a
  ## default.
  readConfigurable[bool](RbwClipboardConfigKey)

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
    "cargo >=1.82"
    "rustc >=1.82"
    # `ring` compiles C through the `cc` crate, and rustc links the
    # executables (and every build script) through `cc`.
    "gcc >=11"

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
      let pkg = cargo_package(noDefaultFeatures = not rbwClipboardRequested())
      discard pkg.executable("rbw")
      discard pkg.executable("rbw-agent")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pinentry"
    "ca-certificates"
