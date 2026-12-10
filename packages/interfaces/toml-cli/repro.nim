## toml-cli -- gets and sets keys in TOML files from the command line
## (https://github.com/gnprice/toml-cli; the crate `toml-cli` on crates.io).
##
## The canonical identity of the package; the command it provides is `toml`,
## not the package name. Not to be confused with the unrelated Python
## project published as `toml-cli`. `packages/source/toml-cli` builds the
## same 0.2.3 from the crate.
##
## ## Realizations
##
## Upstream's one release archive for 0.2.3
## (https://github.com/gnprice/toml-cli/releases/tag/v0.2.3),
## `toml-0.2.3-x86_64-linux.tar.gz`: a static-pie `toml` with `README.md`,
## `LICENSE` and `CHANGELOG.md` under `toml-0.2.3-x86_64-linux/`, which
## `stripComponents = 1` removes. Upstream publishes no build for any other
## platform; those are reached through the source recipe.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## Upstream publishes no checksum for the archive. The SHA-256 below was
## computed over the archive downloaded from the GitHub release on
## 2026-12-10.

import repro_project_dsl

const
  TomlCliVersion = "0.2.3"
  TomlCliBase = "https://github.com/gnprice/toml-cli/releases/download/v" &
    TomlCliVersion & "/toml-" & TomlCliVersion & "-"

package `toml-cli`:
  provisioning:
    tarball url = TomlCliBase & "x86_64-linux.tar.gz",
      sha256 = "ba12ae6b53fc593a9dcae3d6ef5d50f0382b3f77708603dc237e9145ba7988fc",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "toml",
      packageId = "toml-cli@" & TomlCliVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:toml-cli@" & TomlCliVersion &
        ":linux-x86_64:sha256:ba12ae6b53fc593a9dcae3d6ef5d50f0382b3f77708603dc237e9145ba7988fc",
      version = TomlCliVersion

  executable toml:
    discard
