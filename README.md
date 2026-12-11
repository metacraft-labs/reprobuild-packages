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

## Python launchers

A recipe that installs a command written in Python usually writes a small
`sh` launcher that puts the package's modules on `PYTHONPATH` and starts
`python3`. When the launcher runs `python3 -c CODE`, `python3 -m MODULE` or
`python3 -` (the program on stdin), Python puts the directory the command
is started from first on `sys.path`, ahead of the standard library and the
package's own modules. A `random.py`, a `tempfile.py` or a directory named
like the package, left in a checkout, a download folder or `/tmp`, is then
imported, and runs as whoever typed the command.

So every launcher keeps the working directory off `sys.path`:

- Pass `-P` right after the interpreter, written out in the recipe:
  `exec python3 -P -m foo.cli "$@"`. The lint cannot see a flag the
  recipe computes.
- Or set `PYTHONSAFEPATH=1` for the interpreter
  (`PYTHONSAFEPATH=1 exec python3 -m ...`, or `export PYTHONSAFEPATH=1`).
  Unlike `-P`, the variable is inherited by every Python process the
  command starts, and each of those then loses its own script's directory
  from `sys.path` too, so prefer `-P`.
- `-I` also keeps the working directory off `sys.path`, from Python 3.4 on,
  but it ignores `PYTHONPATH` as well.
- `-P` and `PYTHONSAFEPATH` arrived in Python 3.11; an older interpreter
  refuses the flag and silently ignores the variable. A recipe whose
  launcher relies on either requires `python3 >=3.11` at run time, and
  wherever else it names python3, since its build may run the launcher. A
  launcher that runs the host's interpreter by absolute path
  (`/usr/bin/python3`) cannot be held to 3.11 by a dependency, so it passes
  `-P`, which an older interpreter refuses, rather than the variable.
- A launcher that runs a script file
  (`exec python3 "$prefix/share/foo/foo.py" "$@"`) is not affected: Python
  puts the script's own directory first, and that is inside the package, so
  it needs neither `-P` nor Python 3.11. `meson`'s launcher is one.
- Neither `-P` nor the variable filters `PYTHONPATH`, where an empty entry
  (a leading, trailing or doubled `:`) stands for the current directory,
  ahead of the standard library. A launcher that passes the caller's
  `PYTHONPATH` on after its own entries drops the empty ones, as `meson`'s
  and `searxng`'s do:
  `CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; do [ -z "$e" ] || printf ":%s" "$e"; done)`,
  then `PYTHONPATH="$prefix/share/foo$CALLER_PYTHONPATH"`. In a recipe's
  `printf` format, the `%` is doubled.

`scripts/check_catalog.py`, part of `repro lint`, rejects a launcher that
breaks these rules; `tests/fixtures/python-launchers` holds the shapes it
reads. The check reads recipes only, not the programs they install. A
program that starts Python again usually repeats the command it was started
with: Meson writes it into `build.ninja`, and some tools re-run themselves
as root through `sudo`, which drops `PYTHONSAFEPATH`. Such a recipe either
runs the program's own script by path, as `meson` runs `meson.py`, so the
re-run starts by path as well, or patches `-P` into the program's command
line; either way its tests run the re-run too. The `meson` and `gyp` tests
run their recipe's launcher from a directory of planted modules, `meson`'s
also with empty entries in the caller's `PYTHONPATH`
(`packages/source/python_launcher_checks.nim`).

### Python entry scripts

Many upstream commands are a Python script that starts with
`#!/usr/bin/env python3` (or `python`), installed into `bin/` as is: `ddgr`
and `tremc`, for example. Started by that line, the script runs without
`-P` and without `PYTHONSAFEPATH`, so Python puts the script's own
directory first on `sys.path`, and it takes the caller's whole
`PYTHONPATH`, where a relative entry (`lib`, `.`) names a directory below
the one the command is started from, ahead of the standard library, just as
an empty entry names that directory itself.

A recipe installs such a script with the catalog's standard launcher,
`installPythonEntry` from `packages/source/python_entry_launcher.nim`:

```nim
import ../python_entry_launcher

  executable ddgr:
    build:
      shell installPythonEntry("$extracted/ddgr", "ddgr")

  runtimeDeps:
    "python3 >=3.11"
```

The script goes to `libexec/<command>`, not executable, one level down as
`bin/` is, so a script that finds its data from its own path still does.
`bin/<command>` becomes an `sh` launcher that keeps only the absolute
entries of the caller's `PYTHONPATH` (after the package's own module
directories, `modules = [...]`), sets `PYTHONSAFEPATH=1` and runs
`python3 -P` on the script. The variable is inherited by every Python
program the command starts. A tool that runs hooks, the user's own Python
programs, which may import modules from their own directory, passes
`hooks = true` and gets `-P` alone. `interpreter = "python3-with-modules"`
runs the catalog's Python with build modules instead, as
`gobject-introspection`'s tools do.

`scripts/check_catalog.py` (`repro lint`) rejects a recipe that writes a
`#!` line that starts Python, that installs a file it ships with such a
line into `bin/`, `sbin/` or `libexec/`, or that, needing Python at run
time, copies, installs, moves or links anything else there without the
standard launcher: only the upstream source shows a file's first line, so
the check takes such a file to be upstream's Python entry script. A recipe
that installs its scripts behind the launcher may keep the line for the
copies its own build runs. `tests/fixtures/python-entry-scripts` holds the
shapes it reads. `python3 scripts/check_catalog.py --installed <prefix>`
reads a built prefix instead and lists every executable in its `bin/`,
`sbin/` or `libexec/` that starts Python by its own `#!` line: a script
the upstream build system installs, which the recipe text does not show.
A script that cannot sit behind the launcher, because something else runs
it as Python source, or that would bring Python into a package that does
not otherwise need it, is left out of the build instead: `systemd`'s
`ukify` (`ukify=disabled`) and `iproute2`'s `routel`.
`packages/source/test_python_entry_launcher.nim` runs the launcher from a
directory of planted modules with relative `PYTHONPATH` entries.

## Contributor Checks

Run `repro lint` to validate the source catalog layout, package identity
policy, Python launchers (see above), and test inventory. Run `repro test`
for the recipe regression tests and the catalog/inventory/graph checks. Each
recipe test has its own compiled binary and execution edge; the root graph
does not import the recipe modules.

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
