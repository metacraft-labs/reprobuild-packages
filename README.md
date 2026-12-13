# reprobuild-packages

Reusable package interfaces and build-from-source recipes for reprobuild.

Each package is independently addressable under `packages/source/<selector>`.
For example:

```console
repro build packages/source/bash
repro build packages/source/curl
```

The directory selector is the public package name. Source recipes use a
private `<name>Source` package identity so they can coexist with the module
that owns the public interface. The from-source resolver maps the public
selector to the recipe directory and its exported artifacts.

Public interface modules live under `packages/interfaces`. Alternative
realization catalogs can contribute Nix, Scoop, or tarball provisioning only
when they target the public interface fingerprint; they do not redefine the
package. Interfaces already owned by reprobuild's standard library are
imported from there instead of being duplicated here.

Set `REPROBUILD_SRC` when the sibling `reprobuild` checkout is not available at
`../reprobuild`.

Run `nim c -r tools/package_interface_fingerprints.nim` to print the canonical
interface pins used by external provisioning catalogs.

## Additional provisioning contributions

Import `packages/contributions/tree-sitter/repro` to add the official
Tree-sitter CLI 0.27.0 Windows x86_64 and ARM64 ZIPs. This targets the existing
standard-library interface; it does not replace its Nix realization. The
adjacent generated `provisioning-contributions.json` publishes the same records
for data-only consumers. This legacy contribution remains pinned to interface
`615a1cf7519f1779f345957e62b58621bd89d931f5877010f49293815d977f11`.

For the standard-library interface with the typed `tree_sitter.generate`
operation, import `packages/contributions/tree-sitter-generation/repro` instead.
It targets interface `882b1e92da51ab840f15eb1d9b334b8738094cf4086fd2cebfea4664e065525e`
and offers the same verified official 0.27.0 archives. Import the contribution
that matches the selected standard-library interface; canonical extraction
rejects cross-interface use. Neither contribution redefines the interface.
Parser users must select the ABI their runtime supports.

The separate `tree-sitter-runtime` interface describes the C library, not the
generator. Its source recipe at `packages/source/tree-sitter-runtime` builds
upstream 0.25.10 through the upstream CMake library project. The normal install
mirror exports `lib/libtree-sitter.a` and `include/tree_sitter/api.h` through
the library and header search channels. It does not add a command-line tool.

For a Linux source-build control using Nix-provisioned build tools:

```console
repro build packages/source/tree-sitter-runtime --tool-provisioning=nix --daemon=off
python3 packages/source/tree-sitter-runtime/tests/verify_runtime.py
```

The C control uses the build's recorded compiler and exact produced inputs,
executes parser allocation/deletion, and requires missing-header and
missing-archive refusals. Linux controls do not establish native Windows
execution; platform coverage is not upgraded by the recipe declaration.

Import `packages/contributions/rustup/repro` to select the official Rustup
1.29.1 Windows x86_64 manager. Its pinned raw upstream binary is placed as
`bin/rustup.exe`, selecting the upstream manager CLI rather than installer
mode. Realization does not install a Rust toolchain, select a default, change
global PATH or substitute Cargo for Rustup. The adjacent generated records are the
data-only form of the same contribution. `test-rustup-contribution` checks
registration and range selection everywhere; on Windows x86_64 it also
realizes the genuine binary in a private store and requires manager
`--version` and `--help`. A metadata-only run does not qualify native execution.

## Consumers and how they reach the catalog

A `uses:` name reprobuild's stdlib does not bundle is looked up here, as
`packages/interfaces/<name>/repro.nim`, in `$REPROBUILD_PACKAGES_ROOT`, in a
`reprobuild-packages` checkout beside the consuming project or any directory
above it, or beside the reprobuild checkout. A package that moved here from
the stdlib (today `sqlite3`) is a compile error when none of those defines it,
and the error lists every place it looked.

So a repository that uses one of these packages must say how its CI provides
the catalog: a `reprobuild-packages` entry in its `.github/sibling-repos`
(cloned beside the checkout by `setup-dev-env`), or `REPROBUILD_PACKAGES_ROOT`
exported from the Nix dev shell that compiles the recipe, from a flake input.
`just audit-consumers` (or `repro run audit-consumers`) scans the workspace
beside this checkout, lists every consumer with the lines that use the
catalog, and fails when one declares neither. Run it whenever a package moves
here. The decision is recorded in reprobuild-specs
`Provisioning-Contributions.md`, "Catalog Lookup And Provisioning".

It also fails for a recipe that imports a moved package's stdlib module by
path (`import repro_dsl_stdlib/packages/<name>`) instead of naming it in
`uses:`: such an import stops compiling once the engine drops the module, so
it has to go in the same promotion window as the engine change. A direct
import of a module the stdlib still has but this catalog also defines is
listed as the hazard it becomes on the next move. The moved list is read from
the reprobuild checkout given by `--reprobuild` (default: the workspace's), so
point it at the engine that will compile the recipes. Repositories outside the
workspace are added with `--also <checkout>` (repeatable), for example
`just audit-consumers --also ../../agent-harbor`.

## KDE Frameworks 6 and Qt 6 in nix mode

`extra-cmake-modules`, `qt6-base` and the KDE frameworks that have a recipe
here and are not defined by reprobuild's stdlib (`kauth`, `kcmutils`,
`kconfig`, `kcoreaddons`, `kdeclarative`, `kded`, `kglobalaccel`, `ki18n`,
`kidletime`, `kio`, `kirigami`, `kitemmodels`, `knewstuff`, `knotifications`,
`kpackage`, `kservice`, `ksolid`, `ksvg`, `kwidgetsaddons`, `kxmlgui`,
`syntax-highlighting`) have an interface that realizes them from the pinned
nixpkgs. A recipe that builds against them can then be built with
`--tool-provisioning=nix` without first building Qt 6 and the frameworks from
source. So do `libxkbcommon` and `mesa`, which the engine adds to the
`buildDeps:` of every recipe that declares a `qt6-*` dependency. For example:

```console
repro build packages/source/attica --tool-provisioning=nix
```

- **Outputs and anchors.** nixpkgs' KDE builder moves a framework's CMake
  package and headers to the `dev` output, and keeps the libraries, and the
  tools the CMake targets name, in `out`. A framework's selector takes both
  (`nixpkgs#kdePackages.kconfig^out,dev`) and is anchored on the CMake
  package's config file (`lib/cmake/KF6Config/KF6ConfigConfig.cmake`), so a
  realization that lacks it is refused before CMake runs. `dev` also lists
  the framework's own dependencies in `nix-support/propagated-build-inputs`,
  and the resolver puts those on the consumer's search paths as well. Qt
  keeps its CMake packages in `out`.
- **Each recipe imports its interface.** A recipe here that names `kconfig`
  reaches the sibling recipe directory, `../kconfig`, before it looks in
  `packages/interfaces/`. That directory's module defines the private
  `kconfigSource`, so it imports `packages/interfaces/kconfig`, which makes
  the public package and its Nix realization part of every compile that
  reaches the recipe. `tests/test_kde_nix_realizations.nim` checks this for
  every package listed above.
- **Versions.** A Nix realization is what the pinned nixpkgs builds: KDE
  Frameworks 6.20.0, Qt 6.10.1, libxkbcommon 1.11.0 and Mesa 25.3.1. The
  recipes build Frameworks 6.10.0, Qt 6.8.1, libxkbcommon 1.13.2 and Mesa
  24.0.9. Every range the catalog's recipes declare on these packages is a
  lower bound that both satisfy.
- **Not covered yet.** The frameworks reprobuild's stdlib defines
  (`karchive`, `kcolorscheme`, `kconfigwidgets`, `kguiaddons`,
  `kiconthemes`, `kwindowsystem` and others) keep the stdlib's realization,
  which takes only the `out` output and so carries no CMake package, and
  the stdlib's `qt6-tools` is anchored on `bin/qmake`, which nixpkgs'
  `qttools` does not ship. Every framework recipe here except `attica` and
  `kprison` depends on `qt6-tools`, so until reprobuild fixes it those two
  are the only framework recipes in this catalog whose dependencies all
  resolve in nix mode. `qt6-shadertools`, `qt6-wayland`, `wayland`, `eudev`
  and `plasma-wayland-protocols` have no Nix realization at all yet;
  `kdeclarative`, `kirigami`, `kidletime`, `ksolid` and `kwindowsystem`
  depend on them.

## Platform coverage

`just coverage` prints, for every package a cross-platform dev environment
provisions from this catalog and reprobuild's standard library, what the
catalog can do on each of six platforms. It exists to separate the two very
different reasons a cell can be empty:

- `upstream-none` — upstream publishes no asset for that platform, so there
  is nothing to realize until upstream ships one;
- `not-pinned` — upstream publishes one and nobody has pinned it. Work, and
  the reason says what the asset is.

A cell can also read `source`: no binary exists for that platform, and the
package is built from its recipe under `packages/source/` instead (nixfmt on
Windows). Those cells are listed in `SourceRealized` in
`tools/dev_env_platform_coverage.nim` only once the recipe has been built and
run there, because a recipe does not say which hosts it builds on.

The tool never decides which a gap is. Every gap has to be declared in
`tools/platform-coverage.tsv` with its state and a reason, and an undeclared
gap is `UNCLASSIFIED`. `just coverage-check` fails on exactly that, and on a
declaration for a cell the catalog has since covered. So the gate does not
forbid gaps; it forbids unexamined ones.

## Everyday desktop coverage

`just everyday-coverage` reports how much of an everyday desktop this catalog
can put on Linux x86_64. `tools/everyday-reference.tsv` lists the
applications: the ReproOS installer's twelve curated activities, and the
most-installed user-facing projects of Debian popcon, Flathub, Homebrew (casks
and formulae) and Arch pkgstats, with the date each was read. For each one the
report prints the strongest route the catalog offers: `source` (a recipe under
`packages/source/`), `archive` (a Linux x86_64 `tarball` realization),
`nix-or-macos` (only nixpkgs, a macOS app bundle or another platform's
archive), `name-only` (declared, realized by nothing) or `absent`, then the
counts per category and per source. It reads every interface here and every
package module of reprobuild's standard library. It is a report, not a gate,
and a `source` row says a recipe exists, not that a build of it was run.

## macOS applications

`packages/interfaces/` also defines the macOS GUI applications a workstation
installs (ghostty, iterm2, vscode, utm, slack, signal, cursor, ...). Each pins
the vendor's own artifact -- a disk image, a zip or an installer package --
with `installMethod = "app-bundle"` and the bundle it delivers: `appBundle`,
`bundleId`, `teamId` and `version`, read off the downloaded artifact. Realizing
one copies the bundle out, refuses it unless its identifier, version,
signature, Developer ID team and notarization check out, and places a copy in
`~/Applications`; the shape is specified in reprobuild-specs
`Store-And-Installation-Layout.md`, "macOS Application Bundles".

`tests/test_macos_app_contributions.nim` holds every definition to that shape.
`just verify-macos-apps [names...]` installs them for real into a scratch home
(it downloads every artifact; run it when a definition is added or bumped).
OpenWebStart ships only an installer application: its definition names the
installer (`installerApp`), which realization runs unattended and confined by
`sandbox-exec` into the store, then verifies the `OpenWebStart` folder it
installed, which is placed in `~/Applications` as a whole ("Installer
applications" in the same spec). Karabiner-Elements ships only an installer
package that must run as root, and its definition is refused at resolution
until a system-scope realizer exists for that shape.

Some application identities stay without a realization. `viber` has no
versioned vendor artifact: its only macOS download is an unversioned online
installer disk image, which a sha256 pin cannot hold. `google-antigravity-cli`
ships a bare command-line binary, not an application bundle.

An application puts one command on the home profile's `PATH`, named after the
package, that runs its main executable. A command the bundle carries
(`code`, `cursor`, `utmctl`, `hs`, `antigravity-ide`) is declared on the record
with `extraExecutable`, a path inside the bundle; each becomes a launcher of
its own, and every launcher runs the copy placed in `~/Applications`.

## Pinned dependency closures

A realization that needs more than one archive commits the extra archives as
a generated manifest, each by URL and SHA-256, so nothing resolves a version
range or reaches the network unpinned at build time. The generators:

| Tool | Writes | From |
| --- | --- | --- |
| `tools/cargo_vendor_manifest.nim` | `cargo-vendor.manifest` (from-source Rust) | a `Cargo.lock` |
| `tools/npm_closure_manifest.nim` | an npm tarball realization's `closureManifest` (repomix) | a `package-lock.json`; every archive is checked against the lock's sha512 `integrity` |
| `tools/hackage_closure_manifest.nim` | `hackage-vendor.manifest` (from-source Haskell, nixfmt) | the `plan.json` of a cabal plan solved at a pinned Hackage index state; every tarball and revised `.cabal` is checked against the plan's digests |

Each tool's header has its usage; each consuming recipe's header has the
exact command that refreshes its manifest.

## Contributor Checks

Run `repro lint` to validate the source catalog layout, package identity
policy, and test inventory. Run `repro test` for the recipe regression tests
and the catalog/inventory/graph checks. Each recipe test has its own compiled
binary and execution edge; the root graph does not import the recipe modules.

| Command | Scope |
| --- | --- |
| `repro build test-pcre2-source` | Compile and run the PCRE2 recipe regressions |
| `repro build test-bash-source test-gettext-source` | Run two selected recipe suites |
| `repro build build-test-pcre2-source` | Build the PCRE2 test binary without running it |
| `repro build test-source-recipes` | Run all recipe registry/graph tests |
| `repro build test-catalog test-source-inventory test-source-graph` | Run the lightweight catalog and graph checks |
| `repro build test-source-integration` | Run the real kernel configuration gate on x86-64 Linux |
| `repro run refresh-source-tests` | Update the tracked test inventory after adding or removing tests |
| `repro build test-tier-realizations` | Check that each pinned CLI tool's from-source recipe and its canonical release-archive interface publish the same command at the same version |
| `repro build test-platform-coverage` | Check that every (package, platform) cell is either realized or declared |
| `repro build test-consumer-audit` | Run the consumer audit's regression tests |

Source tests live beside their recipe as `packages/source/<selector>/test_*.nim`;
shared source tests may live directly under `packages/source`. The generated
`source_tests.nim` is a sorted list of paths, not an aggregate import. Lint
rejects an inventory that no longer matches the source tree.

Python checks require Python 3.10 or newer. Recipe tests also declare Nim 2.2
or newer (before 3.0), GCC, and any subprocess tools used by the test. Compiler
actions track imported modules and use separate scratch directories. Test
execution deliberately reruns; an unchanged compiled test binary can be reused.
These tests inspect recipe contracts, not the success of a complete source build.

The separate kernel integration gate executes real Kconfig tools and can download
the kernel archive. It checks the resolved configuration, not just requested
symbols. Checking a built kernel's packaged configuration additionally requires
that artifact to be present; its absence is reported as a skip. This gate does
not replace compiling and booting the kernel.

The pre-commit and pre-push hooks run `repro lint`. In an already provisioned
developer environment, `--tool-provisioning=path` uses its installed tools.
