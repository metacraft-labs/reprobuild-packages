## btrbk installed from upstream's release tarball.
##
## btrbk is a single Perl script that snapshots btrfs subvolumes on a
## schedule and transfers them with `btrfs send` / `btrfs receive`, locally
## or over ssh. Nothing is compiled: the recipe runs upstream's Makefile
## install targets.
##
## ## What the version pins
##
## 0.32.7 (2026-07-19), upstream's latest stable release. It also fixes
## CVE-2026-62943 in `ssh_filter_btrbk.sh`, so no older release should be
## pinned. Upstream publishes no checksums and no signatures for its
## tarballs; the SHA-256 below was computed over the tarball downloaded from
## digint.ch, and it is the hash nixpkgs pins for the same file. Not built
## (no `repro` build of this recipe has completed yet).
##
## ## What is installed, and what is not
##
## Upstream's `install` target also builds the man pages, which needs
## asciidoctor (the tarball ships only their AsciiDoc sources), and the
## catalog has no asciidoctor. So the recipe appends a `repro_install`
## target that runs every other upstream install target -- the script and
## its `lsbtr` link, the example configuration under `/etc/btrbk`, bash
## completion, the systemd service and timer, `ssh_filter_btrbk.sh` and the
## contrib scripts under `share/btrbk/scripts`, and the documentation -- and
## makes the default goal a no-op instead of `all: man`. That is the one
## deviation from nixpkgs (pkgs/by-name/bt/btrbk), which builds the man
## pages with asciidoctor; Spack has no btrbk package.
##
## ## Runtime
##
## The script needs `perl` (core modules only) and `btrfs` from btrfs-progs
## 4.12 or newer (`$BTRFS_PROGS_MIN`). Everything else it can call is
## optional and only used when the configuration asks for it: `ssh` for
## remote sources and targets, `mbuffer` for rate limits, the compressors,
## `gpg` or `openssl` for raw targets, `sudo` or `doas`. nixpkgs puts
## btrfs-progs, bash, mbuffer and openssh on a PATH wrapper; this recipe
## declares only what every run needs and leaves the optional tools to the
## profile. The script's `#!/usr/bin/perl` shebang is kept, which is where
## the catalog's perl lives under the `/usr` prefix.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BtrbkVersion* = "0.32.7"
  BtrbkSourceUrl* =
    "https://digint.ch/download/btrbk/releases/btrbk-" & BtrbkVersion &
      ".tar.xz"
  BtrbkSourceHash* =
    "7f53cf55a007570c9de5a1c4f946ca7372fad5e057c8b1c9d7afc2176cc32cd3"
  BtrbkSourceRepository* = "https://github.com/digint/btrbk"
  BtrbkInstallTargets* = [
    "install-bin",
    "install-bin-links",
    "install-etc",
    "install-completion",
    "install-systemd",
    "install-share",
    "install-doc",
  ]
    ## Every upstream install target except `install-man`, in the order
    ## upstream's own `install` runs them.
  BtrbkMakeVars* = [
    "PREFIX=/usr",
  ]
  BtrbkNativeBuildDeps* = [
    "make",
    "coreutils",
    "sed",
    "grep",
  ]
  BtrbkRuntimeDeps* = [
    "perl",
    "btrfs-progs >=4.12",
  ]

func btrbkMakefilePatch*(): string =
  ## The shell command that appends the recipe's two targets to upstream's
  ## Makefile: a no-op default goal in place of `all: man`, and
  ## `repro_install`. Guarded, so a configure that runs again over the same
  ## extracted tree does not append them twice.
  var install = "repro_install:"
  for target in BtrbkInstallTargets:
    install.add(" " & target)
  "grep -q '^repro_install:' ./src/Makefile || printf '" &
    "\\n.PHONY: repro_build repro_install\\n" &
    ".DEFAULT_GOAL := repro_build\\n" &
    "repro_build:\\n\\t@:\\n" &
    install & "\\n' >> ./src/Makefile"

package btrbkSource:
  versions:
    "0.32.7":
      sourceRevision = "v" & BtrbkVersion
      sourceUrl = BtrbkSourceUrl
      sourceRepository = BtrbkSourceRepository

  fetch:
    url: BtrbkSourceUrl
    sha256: BtrbkSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## `install` and `ln` for every install target, `rm` for the systemd
    ## units' temporary files.
    "coreutils"
    ## `install-systemd` fills `@BINDIR@` into the unit templates with sed.
    "sed"
    ## The Makefile patch checks with grep whether it was already applied.
    "grep"

  config:
    discard

  executable btrbk:
    ## `usr/bin/btrbk`; `usr/bin/lsbtr` is a symlink to it that lists
    ## subvolumes when invoked by that name.
    discard

  build:
    setCurrentOwningPackageOverride("btrbkSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @BtrbkMakeVars,
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[btrbkMakefilePatch()])
      discard pkg.executable("btrbk")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "perl"
    "btrfs-progs >=4.12"
