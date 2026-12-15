## `shellharden` from source.
##
## The corrective bash syntax highlighter: by default it prints a script
## highlighted, with the quoting of its variable expansions and command
## substitutions it suggests. `--transform` writes the quoted script to
## standard output and only `--replace` overwrites the file; upstream warns
## not to apply `--transform` blindly to a script that relies on word
## splitting.
##
## The crate has no dependencies — its `Cargo.lock` lists `shellharden` and
## nothing else, and the crates.io index entry for 4.3.2 has an empty
## `deps` — so the vendor manifest beside this file is the header alone, and
## `cargo build --release --locked --offline` compiles a single crate.
##
## ## What the version pins
##
## 4.3.2, the latest release (tag `v4.3.2`, commit
## 3496db4f59837f24002a364f52325e92954161f9), and the version the
## `shellharden` interface's Linux x86_64 archive slice fetches: an
## alternative realization of one package, not a second package.
##
## ## Where the digest comes from
##
## Upstream's published checksum: the `cksum` of the 4.3.2 line in the
## crates.io index, which the bytes downloaded from static.crates.io match.
## The crate's `.cargo_vcs_info.json` names commit e56fe8d6, not the tag
## commit; its `src/`, `tests/` and `Cargo.lock` are identical to the tag's.
## The crate is edition 2015 with a version 4 `Cargo.lock`, which needs
## cargo 1.78 or newer; the catalog's toolchain floor below is above that.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/sh/shellharden/package.nix`) builds the same
## release from the git tag with `buildRustPackage`, no extra inputs and no
## patches; its one `postPatch` runs `patchShebangs moduletests/run` so that
## `cargo test` (`doCheck`, a test toggle rather than a package option) can
## run the module tests. Spack has no shellharden package. This recipe
## builds the crates.io crate through the catalog's cargo template
## (`taplo`, `cargo-sort`) and runs no tests, so it needs no patch and has
## no configuration options.
##
## Built in the cloud sandbox (V2) with `repro build --tool-provisioning=path`,
## with cargo and rustc 1.97.0, and again on Linux x86_64 on 2026-12-15 with
## `repro build --tool-provisioning=nix` from a recipe directory with no
## `.repro`. Under `env -i` with only `PATH` set, the built `shellharden
## --version` reported 4.3.2; `--check` exited 2 on a script with unquoted
## expansions, `--transform` printed it quoted, and after `--replace`
## rewrote it in place `--check` exited 0.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ShellhardenVersion* = "4.3.2"
  ShellhardenTagCommit* = "3496db4f59837f24002a364f52325e92954161f9"
  ShellhardenCrateUrl* =
    "https://static.crates.io/crates/shellharden/shellharden-4.3.2.crate"
  ShellhardenCrateSha256* =
    "3314a0d9051fe21f4b2c356ff7711eabff56460938d0c1c81f9cad916f74245c"

package shellhardenSource:
  versions:
    "4.3.2":
      sourceRevision = "v" & ShellhardenVersion
      sourceUrl = ShellhardenCrateUrl
      sourceRepository = "https://github.com/anordal/shellharden.git"

  fetch:
    url: ShellhardenCrateUrl
    sha256: ShellhardenCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The crate closure is the crate itself, so no C library is compiled;
    # the executable is still linked by a C compiler driver (below).
    "cargo >=1.92"
    "rustc >=1.92"
    # rustc links a native executable through `cc` from PATH, and an
    # action's PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable shellharden:
    discard

  build:
    setCurrentOwningPackageOverride("shellhardenSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("shellharden")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
