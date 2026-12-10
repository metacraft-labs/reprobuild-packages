## esbuild's own release binaries, contributed to the standard library's
## `esbuild` interface. The interface, its name and its Nix realization stay
## owned by `repro_dsl_stdlib` (`esbuild` is one of the names a plain `uses:`
## reaches there); this module only adds archive realizations of the same
## interface, pinned by its fingerprint.
##
## ## Where upstream publishes binaries
##
## esbuild's binaries are the per-platform npm packages `@esbuild/<platform>`.
## The `esbuild` npm package selects one at install time, and upstream's own
## download script (https://esbuild.github.io/dl/latest) fetches the same
## archives from the registry. Each archive holds one static executable under
## `package/` (`package/bin/esbuild`, or `package/esbuild.exe` on Windows) next
## to a `package.json` and a README, so one component of strip places the
## executable at `bin/esbuild` (`esbuild.exe`). Upstream builds them with
## `CGO_ENABLED=0 go build -trimpath` from the tagged module; the Linux ones are
## static ELF executables with no interpreter.
##
## ## What pins them
##
## 0.28.2, the newest release (2026-08-08). Each SHA-256 below was computed
## over the downloaded archive, whose sha512 and sha1 match the `integrity` and
## `shasum` the npm registry publishes for that package version (checked
## 2026-12-10).
##
## Not built: these are upstream's executables. Each archive's layout was
## checked against the declared executable path; none has been realized or
## run by this catalog's tests.
##
## ## The version is exact for the npm API
##
## The JavaScript API in the `esbuild` npm package refuses to talk to a binary
## of any other version ("Host version ... does not match binary version ...").
## A consumer that points that package at this executable through
## `ESBUILD_BINARY_PATH` must therefore use the 0.28.2 package as well; the
## command-line tool itself has no such coupling.
import repro_project_dsl
import repro_dsl_stdlib/packages/esbuild

const EsbuildVersion* = "0.28.2"
const EsbuildInterfaceFingerprint* =
  "03298d365e0fd4873ee348ed9c8d4ec75b2a4e7d4cf6a881136fce00be1d75b1"
const EsbuildRegistryBase = "https://registry.npmjs.org/@esbuild/"
  ## `@esbuild/<platform>`'s archive is
  ## `<base><platform>/-/<platform>-<version>.tgz`.

provisioningFor "esbuild":
  interfaceFingerprint "03298d365e0fd4873ee348ed9c8d4ec75b2a4e7d4cf6a881136fce00be1d75b1"
  contributor "github:metacraft-labs/reprobuild-packages"

  tarball url = EsbuildRegistryBase & "linux-x64/-/linux-x64-" & EsbuildVersion & ".tgz",
    sha256 = "9573bb2233aab0f9ea7647d5cca9726113cc1768de61d66b17267f4db84488f6",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "bin/esbuild",
    version = EsbuildVersion,
    packageId = "esbuild@" & EsbuildVersion,
    cpu = "x86_64",
    os = "linux",
    lockIdentity = "tarball:esbuild@" & EsbuildVersion &
      ":linux-x86_64:sha256:9573bb2233aab0f9ea7647d5cca9726113cc1768de61d66b17267f4db84488f6"

  tarball url = EsbuildRegistryBase & "linux-arm64/-/linux-arm64-" & EsbuildVersion & ".tgz",
    sha256 = "a96dbfa41d3ef5dbd1ef22b1c10d5187be9267e86093a870f06402a7ec931596",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "bin/esbuild",
    version = EsbuildVersion,
    packageId = "esbuild@" & EsbuildVersion,
    cpu = "aarch64",
    os = "linux",
    lockIdentity = "tarball:esbuild@" & EsbuildVersion &
      ":linux-aarch64:sha256:a96dbfa41d3ef5dbd1ef22b1c10d5187be9267e86093a870f06402a7ec931596"

  tarball url = EsbuildRegistryBase & "darwin-x64/-/darwin-x64-" & EsbuildVersion & ".tgz",
    sha256 = "abb6a7a895aaf2cc0df36fecc3bf0042479ffec51a643a056d54e9109f27db55",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "bin/esbuild",
    version = EsbuildVersion,
    packageId = "esbuild@" & EsbuildVersion,
    cpu = "x86_64",
    os = "macos",
    lockIdentity = "tarball:esbuild@" & EsbuildVersion &
      ":macos-x86_64:sha256:abb6a7a895aaf2cc0df36fecc3bf0042479ffec51a643a056d54e9109f27db55"

  tarball url = EsbuildRegistryBase & "darwin-arm64/-/darwin-arm64-" & EsbuildVersion & ".tgz",
    sha256 = "1980cde09749094452b20d36ff267585ccb3f72749c7bc97291cd9996ccf5a2a",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "bin/esbuild",
    version = EsbuildVersion,
    packageId = "esbuild@" & EsbuildVersion,
    cpu = "aarch64",
    os = "macos",
    lockIdentity = "tarball:esbuild@" & EsbuildVersion &
      ":macos-aarch64:sha256:1980cde09749094452b20d36ff267585ccb3f72749c7bc97291cd9996ccf5a2a"

  tarball url = EsbuildRegistryBase & "win32-x64/-/win32-x64-" & EsbuildVersion & ".tgz",
    sha256 = "7286c3611b6f1f4c4d9ec90adcbc478407ff0d28ead96567f361d53e67613e19",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "esbuild.exe",
    version = EsbuildVersion,
    packageId = "esbuild@" & EsbuildVersion,
    cpu = "x86_64",
    os = "windows",
    lockIdentity = "tarball:esbuild@" & EsbuildVersion &
      ":windows-x86_64:sha256:7286c3611b6f1f4c4d9ec90adcbc478407ff0d28ead96567f361d53e67613e19"

  tarball url = EsbuildRegistryBase & "win32-arm64/-/win32-arm64-" & EsbuildVersion & ".tgz",
    sha256 = "b3cffeaa165134f7da679c8619266953afd5f41641a254615a57e757f67c7336",
    archiveType = "tar.gz",
    stripComponents = 1,
    executablePath = "esbuild.exe",
    version = EsbuildVersion,
    packageId = "esbuild@" & EsbuildVersion,
    cpu = "aarch64",
    os = "windows",
    lockIdentity = "tarball:esbuild@" & EsbuildVersion &
      ":windows-aarch64:sha256:b3cffeaa165134f7da679c8619266953afd5f41641a254615a57e757f67c7336"
