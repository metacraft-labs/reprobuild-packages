## shellharden -- the corrective Bash syntax highlighter (anordal/shellharden).
## By default it prints the script highlighted, with the quoting it suggests
## (`--syntax-suggest`); `--check` only reports whether a script would
## change. `--transform` writes the rewritten script to standard output, and
## `--replace` alone overwrites the file in place. Upstream warns not to
## apply `--transform` blindly: a script that relies on word splitting or
## glob expansion of unquoted variables changes behaviour once they are
## quoted.
##
## The canonical identity of the package. The from-source recipe
## `packages/source/shellharden` builds the same version from its crates.io
## crate.
##
## ## Realizations
##
## Upstream's release workflow (`create-gh-release.yml`) uploads one archive
## per target, `shellharden-<target>.tar.gz`, each holding the `shellharden`
## executable at its root, so nothing is stripped. The one pinned here is
## Linux x86_64, the static `x86_64-unknown-linux-musl` build. Upstream also
## publishes `x86_64-unknown-linux-gnu`, aarch64 Linux, macOS and Windows
## x86_64 builds; they are not pinned yet.
##
## Version 4.3.2. The SHA-256 below was computed over the archive downloaded
## from the GitHub release (2026-12-10); its SHA-512 matches the
## `shellharden-x86_64-unknown-linux-musl.sha512` file upstream publishes
## beside it. Downloaded again on 2026-12-15, the archive had the same
## SHA-256, and its binary, run under `env -i` on Linux x86_64, reported
## 4.3.2 and checked, transformed and replaced a script as the source build
## does.

import repro_project_dsl

const
  ShellhardenVersion = "4.3.2"
  ShellhardenBase = "https://github.com/anordal/shellharden/releases/download/v" &
    ShellhardenVersion & "/shellharden-"

package shellharden:
  provisioning:
    tarball url = ShellhardenBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "270527e7cb76f39d980914d93b235ff056bfda22bb85de53469c7f2d42bf3751",
      archiveType = "tar.gz",
      executablePath = "shellharden",
      packageId = "shellharden@" & ShellhardenVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:shellharden@" & ShellhardenVersion &
        ":linux-x86_64:sha256:270527e7cb76f39d980914d93b235ff056bfda22bb85de53469c7f2d42bf3751",
      version = ShellhardenVersion

  executable shellharden:
    discard
