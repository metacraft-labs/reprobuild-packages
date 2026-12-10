## `vifm` from source: a curses file manager with Vim-like modes and key
## bindings (https://vifm.info).
##
## ## What the version pins
##
## 0.14.5, the latest stable release (tag `v0.14.5`). The tarball is the
## release asset upstream attaches to the GitHub release; vifm.info's
## download page and SourceForge serve the same bytes.
##
## Digest source: upstream's published checksum. The SHA-256 below is the
## one vifm.info lists for `vifm-0.14.5.tar.bz2`, and it matches the bytes
## downloaded from the GitHub release asset (1 782 797 bytes, 2026-12-10).
##
## Not built: the contract test beside this file checks the declaration;
## no build of this recipe has run.
##
## ## How it builds
##
## Autotools, the shape `packages/source/nano` uses, against the catalog's
## wide-character ncurses. That ncurses splits the terminal layer into
## `libtinfow` (`--with-termlib`), and vifm's configure finds it on its own
## (`AC_SEARCH_LIBS(curs_set, tinfow)`), so unlike nano no `LIBS=` override
## is needed.
##
## * `--without-libmagic`: file types are not detected through libmagic.
##   Configure still probes for the `file` program, and when it is present
##   vifm runs `file --mime-type` for MIME-based file associations; `file`
##   is declared so that probe gives the same answer in every build.
## * `--without-glib`, `--without-X11`: no GLib MIME detection and no
##   X11 terminal-title lookup. Both are on by default upstream when the
##   libraries are found; declaring them off keeps the build from depending
##   on what the build host happens to have.
## * `--disable-build-timestamp`: no build date in `vifm --version`.
##
## `perl` generates the tags for the Vim-format documentation
## (`src/helpztags`; configure refuses to run without perl or Vim). The
## script's shebang is `#!/usr/bin/env perl`; like Nixpkgs (which runs
## `patchShebangs` on it), the build does not rely on that path: the one
## source patch makes the two make rules run it as `$(PERL) helpztags`,
## the perl configure found. make writes those tags next to the
## documentation in the source tree (`data/vim/doc/{app,plugin}/tags`),
## which is why the source tree is writable for this build.
##
## The plain-text `:help` page (`vifm-help.txt`) is rendered from
## `vifm.1` with groff or mandoc, neither of which this catalog packages.
## Without one make skips the page, and its install rule would then fail
## on the missing file, so the install runs with `nodist_pkgdata_DATA`
## empty. With the default `'novimhelp'`, `:help` then opens an empty
## buffer; `man vifm` and the Vim-format help (`:set vimhelp`) are
## installed as usual.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/vi/vifm/package.nix`) builds the same release
## with perl, pkg-config, ncurses, libX11, file, which and groff, and
## wraps the binary; its one override argument, `mediaSupport` (default
## off), adds the `vifm-media` helper's udisks and python-dbus runtime and
## is not mirrored: the catalog packages neither. The deviations from it
## are the configure options above (with `file` and libX11 among its
## inputs, Nixpkgs builds with libmagic and X11; GLib is not among them)
## and the missing groff; `which` and the wrapper serve only that
## `mediaSupport` wrapping. Spack has no vifm package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  VifmVersion* = "0.14.5"
  VifmTarballUrl* =
    "https://github.com/vifm/vifm/releases/download/v" & VifmVersion &
    "/vifm-" & VifmVersion & ".tar.bz2"
  VifmTarballSha256* =
    "5de33fd6637ce91cdce162358ec393f6fe5e9734deb1833ea16776d619960422"
  VifmConfigureOptions* = @[
    "--without-libmagic",
    "--without-glib",
    "--without-X11",
    "--disable-build-timestamp",
  ]
  VifmInstallMakeVars* = @[
    # `vifm-help.txt` needs groff or mandoc; see the header.
    "nodist_pkgdata_DATA=",
  ]
  VifmSourcePatches* = @[
    # Run `src/helpztags` through the configured perl rather than its
    # `#!/usr/bin/env perl` shebang. Anchored on the rule's leading tabs,
    # so a second run leaves the patched lines alone.
    r"sed -i 's|^\(\t*\)$(srcdir)/helpztags |\1$(PERL) $(srcdir)/helpztags |' ./src/src/Makefile.in",
  ]

package vifmSource:
  versions:
    "0.14.5":
      sourceRevision = "v" & VifmVersion
      sourceUrl = VifmTarballUrl
      sourceRepository = "https://github.com/vifm/vifm.git"

  fetch:
    url: VifmTarballUrl
    sha256: VifmTarballSha256
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "cmp"
    "diff"
    "sed"
    # Generates the Vim-format documentation tags; configure stops
    # without it (or Vim).
    "perl"
    # Probed by configure; decides whether vifm runs `file --mime-type`.
    "file"
    "make"
    "gcc >=11"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable vifm:
    discard

  # vifm runs `vifm-pause` from PATH after a `:!!` command.
  executable `vifm-pause`:
    discard

  build:
    setCurrentOwningPackageOverride("vifmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = VifmConfigureOptions,
        installMakeVars = VifmInstallMakeVars,
        srcPatches = VifmSourcePatches,
        allowSourceWrites = true)
      discard pkg.executable("vifm")
      discard pkg.executable("vifm-pause")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
