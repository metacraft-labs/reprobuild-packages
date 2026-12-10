## pnpm's own standalone executables, contributed to the standard library's
## `pnpm` interface. The interface, its name and its Nix realization stay owned
## by `repro_dsl_stdlib`; this module only adds archive realizations of the
## same interface, pinned by its fingerprint.
##
## ## Where upstream publishes binaries
##
## pnpm 12 is a native program. Its executables are the per-platform npm
## packages `@pnpm/exe.<platform>`, which the `pnpm` npm package lists as
## optional dependencies and links over its placeholder commands at install
## time. Each archive holds one executable under `package/` (`package/pnpm`, or
## `package/pnpm.exe` on Windows) next to a `package.json` and the license
## notices, so one component of strip places it at `pnpm` (`pnpm.exe`).
##
## * Linux x86_64 and aarch64: the `-musl` builds rather than the glibc ones.
##   They are statically linked (no program interpreter, no shared-library
##   dependency), so the binary runs whatever the host's libc.
## * macOS x86_64 and aarch64, Windows x86_64 and aarch64: the only builds
##   upstream publishes for those platforms.
##
## Only the `pnpm` command is exposed. `pnpm dlx` does what `pnpx` does.
## The node-gyp copy that the `pnpm` npm package bundles is not in these
## archives, so building a native addon needs node-gyp from elsewhere.
##
## ## What pins them
##
## 12.28.0 (2026-12-07), the release the npm registry tags `latest`. Each
## SHA-256 below was computed over the downloaded archive, whose sha512 and
## sha1 match the `integrity` and `shasum` the npm registry publishes for that
## package version (checked 2026-12-10).
##
## Not built: these are upstream's executables. Each archive's layout was
## checked against the declared executable path; none has been realized or
## run by this catalog's tests.
import repro_project_dsl
import repro_dsl_stdlib/packages/pnpm

const PnpmVersion* = "12.28.0"
const PnpmInterfaceFingerprint* =
  "0ce4a4c89d09532d6f5b478fb3ba9f42ab3e5626452ef1ccbb816347c114477f"
const PnpmRegistryBase = "https://registry.npmjs.org/@pnpm/"
  ## `@pnpm/exe.<platform>`'s archive is
  ## `<base>exe.<platform>/-/exe.<platform>-<version>.tgz`.

provisioningFor "pnpm":
  interfaceFingerprint "0ce4a4c89d09532d6f5b478fb3ba9f42ab3e5626452ef1ccbb816347c114477f"
  contributor "github:metacraft-labs/reprobuild-packages"

  tarball url = PnpmRegistryBase & "exe.linux-x64-musl/-/exe.linux-x64-musl-" &
      PnpmVersion & ".tgz",
    sha256 = "4e2542270946f62e0cdc5208389d61df39e24abf363fdbde7af5d7d1e9678aed",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "pnpm",
    version = PnpmVersion,
    packageId = "pnpm@" & PnpmVersion,
    cpu = "x86_64",
    os = "linux",
    lockIdentity = "tarball:pnpm@" & PnpmVersion &
      ":linux-x86_64:sha256:4e2542270946f62e0cdc5208389d61df39e24abf363fdbde7af5d7d1e9678aed"

  tarball url = PnpmRegistryBase & "exe.linux-arm64-musl/-/exe.linux-arm64-musl-" &
      PnpmVersion & ".tgz",
    sha256 = "bb65b4e4279267772ca9f8db50abdd1d552fa1c47c85ec5b1864538d9f2ab0f7",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "pnpm",
    version = PnpmVersion,
    packageId = "pnpm@" & PnpmVersion,
    cpu = "aarch64",
    os = "linux",
    lockIdentity = "tarball:pnpm@" & PnpmVersion &
      ":linux-aarch64:sha256:bb65b4e4279267772ca9f8db50abdd1d552fa1c47c85ec5b1864538d9f2ab0f7"

  tarball url = PnpmRegistryBase & "exe.darwin-x64/-/exe.darwin-x64-" &
      PnpmVersion & ".tgz",
    sha256 = "f248acff39e2c298d48e961889906ba4b8f082a40b1ce7fdecbf82569c31717d",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "pnpm",
    version = PnpmVersion,
    packageId = "pnpm@" & PnpmVersion,
    cpu = "x86_64",
    os = "macos",
    lockIdentity = "tarball:pnpm@" & PnpmVersion &
      ":macos-x86_64:sha256:f248acff39e2c298d48e961889906ba4b8f082a40b1ce7fdecbf82569c31717d"

  tarball url = PnpmRegistryBase & "exe.darwin-arm64/-/exe.darwin-arm64-" &
      PnpmVersion & ".tgz",
    sha256 = "26ee65dcb2c3ded785716e233f5f4a7b8256b275aef0867c565eb897f7b0dbd3",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "pnpm",
    version = PnpmVersion,
    packageId = "pnpm@" & PnpmVersion,
    cpu = "aarch64",
    os = "macos",
    lockIdentity = "tarball:pnpm@" & PnpmVersion &
      ":macos-aarch64:sha256:26ee65dcb2c3ded785716e233f5f4a7b8256b275aef0867c565eb897f7b0dbd3"

  tarball url = PnpmRegistryBase & "exe.win32-x64/-/exe.win32-x64-" &
      PnpmVersion & ".tgz",
    sha256 = "51b168ab31033a89f65dc5623a754ca96697c3a465ac7b79cc5e69c1599fd428",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "pnpm.exe",
    version = PnpmVersion,
    packageId = "pnpm@" & PnpmVersion,
    cpu = "x86_64",
    os = "windows",
    lockIdentity = "tarball:pnpm@" & PnpmVersion &
      ":windows-x86_64:sha256:51b168ab31033a89f65dc5623a754ca96697c3a465ac7b79cc5e69c1599fd428"

  tarball url = PnpmRegistryBase & "exe.win32-arm64/-/exe.win32-arm64-" &
      PnpmVersion & ".tgz",
    sha256 = "fb74af1bba50b41a454ac728a963d87028f8d8ec8fc3d13ed2240bf43160d056",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "pnpm.exe",
    version = PnpmVersion,
    packageId = "pnpm@" & PnpmVersion,
    cpu = "aarch64",
    os = "windows",
    lockIdentity = "tarball:pnpm@" & PnpmVersion &
      ":windows-aarch64:sha256:fb74af1bba50b41a454ac728a963d87028f8d8ec8fc3d13ed2240bf43160d056"
