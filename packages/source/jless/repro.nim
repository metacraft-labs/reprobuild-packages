## `jless` from source.
##
## jless, the terminal JSON viewer and pager (PaulJuliusMartinez/jless).
## The crate, the command and the package are all `jless`.
##
## ## What the version pins
##
## 0.9.0, upstream's newest tag and its newest crates.io release. The
## digest below is the checksum crates.io publishes for
## `jless-0.9.0.crate`, and the downloaded bytes matched it.
##
## ## What the closure needs
##
## 81 crates.io crates. jless copies to the clipboard through `clipboard`
## -> `x11-clipboard` -> `xcb` 0.8, a dependency upstream does not make
## optional, so on Linux the executable links `libxcb`:
##
## * `xcb`'s build script generates its Rust bindings from the protocol
##   XML it bundles, by running its bundled generator with `python3`.
## * `xcb` links `-lxcb`, which comes from the catalog's `libxcb` recipe;
##   `libxcb.so` in turn needs `libXau` and `libXdmcp`, which the linker
##   resolves through `-rpath-link`. At run time they are found under
##   `/usr/lib`, as the catalog's other executables that link catalog
##   libraries find theirs.
## * `libc-stdhandle` compiles a small C file through the `cc` crate.
##
## Prior art: Nixpkgs `pkgs/by-name/jl/jless/package.nix` (0.9.0;
## `python3` as a native build input and `libxcb` as a build input on
## Linux, no feature flags). Spack has no `jless` package. The crate
## declares no Cargo features, so there is no option to mirror.
##
## Not built: a `repro build` needs libxcb realized as a library, and the
## catalog's libxcb recipe in turn needs `libxslt` and `libpthread-stubs`,
## for which there is no source recipe yet. The per-package contract test
## checks the recipe's declarations and closure.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  JlessVersion* = "0.9.0"
  JlessCrateUrl* =
    "https://static.crates.io/crates/jless/jless-" & JlessVersion & ".crate"
  JlessCrateSha256* =
    "6ee24e8cc65adad371013469216912d881f382ab30ffc5b6b355984b014332d6"

proc jlessRustflags*(libxcb, libxau, libxdmcp: string): string =
  ## The linker flags that point `xcb`'s `-lxcb` at the catalog's libxcb
  ## (`libxcb`, `libxau` and `libxdmcp` are install prefixes). Pure, so the
  ## recipe test checks the exact flags without a build.
  "-L native=" & libxcb & "/lib" &
    " -C link-arg=-Wl,-rpath-link," & libxcb & "/lib" &
    " -C link-arg=-Wl,-rpath-link," & libxau & "/lib" &
    " -C link-arg=-Wl,-rpath-link," & libxdmcp & "/lib" &
    " -C link-arg=-Wl,-rpath,/usr/lib"

package jlessSource:
  versions:
    "0.9.0":
      sourceRevision = "v" & JlessVersion
      sourceUrl = JlessCrateUrl
      sourceRepository = "https://github.com/PaulJuliusMartinez/jless.git"

  fetch:
    url: JlessCrateUrl
    sha256: JlessCrateSha256
    # A `.crate` is a gzipped tar whose single top-level directory is
    # `<name>-<version>`.
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.92"
    "rustc >=1.92"
    # `libc-stdhandle` compiles C through the `cc` crate, and rustc links
    # the executable through `cc` from PATH.
    "gcc >=11"
    # `xcb`'s build script generates its bindings with its bundled
    # generator.
    "python3"

  buildDeps:
    # What the executable LINKS, built by the sibling recipe.
    "libxcb"
    # What libxcb.so links, named for the link's `-rpath-link`.
    "libxau"
    "libxdmcp"

  config:
    discard

  executable jless:
    discard

  build:
    setCurrentOwningPackageOverride("jlessSource")
    try:
      let rustflags = jlessRustflags(
        sourcePackageInstallPath("libxcb", "usr"),
        sourcePackageInstallPath("libxau", "usr"),
        sourcePackageInstallPath("libxdmcp", "usr"))
      let pkg = cargo_package(extraEnv = @[("RUSTFLAGS", rustflags)])
      discard pkg.executable("jless")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libxcb"
