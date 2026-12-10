## atop built from its upstream release tarball.
##
## atop is the Linux system and process monitor that, besides its
## interactive view, writes its samples to a raw log (`atop -w`) and replays
## that log later (`atop -r`), which is what makes it useful for
## post-mortems. `atopsar` reports the same data sar-style.
##
## ## Source and digest
##
## 2.13.0 (2026-07-18) is the latest release on atoptool.nl. Upstream
## publishes no checksum or signature for it, so the SHA-256 below was
## computed over the tarball downloaded from `AtopSourceUrl` on 2026-12-10
## (354,561 bytes). Nixpkgs pins the same digest, and Gentoo's Manifest the
## same bytes by SHA-512. Not built: no repro build of this recipe has run
## yet.
##
## ## Build
##
## A plain Makefile with no configure step, driven with `skipConfigure`.
## Upstream's default target builds `atop`, the `atopsar` link, `atopacctd`,
## `atopconvert`, `atopcat` and `atophide`. GLib comes from pkg-config;
## zlib, libm and librt are linked by name. ncurses is hard-coded as
## `-lncursesw`, which does not link against an ncurses whose terminfo
## routines live in a separate `libtinfow`, as the catalog's ncurses build
## does (`--with-termlib`). The link names `$(NCURSESW_LIBS)` instead,
## set to `-lncursesw -ltinfow` as in the catalog's gdisk recipe. Gentoo's
## patch asks pkg-config for that value, and Spack appends `-ltinfo`. This
## recipe does not ask pkg-config: the catalog's ncurses installs no `.pc`
## files, so an answer would describe some other ncurses, such as the
## host's. A program linked against parts of two ncurses builds crashes when
## it starts. The tarball ships `versdate.h`, so the build embeds the
## release date, not the time it ran.
##
## Upstream's install targets also write systemd units, `/etc/default/atop`
## and `/var/log/atop`, and run the freshly built `atop` to name versioned
## copies. The `repro_install` target this recipe appends installs only the
## programs and their manual pages under `usr/`, what Gentoo's
## `genericinstall` and Nixpkgs' post-install clean-up leave. `atopgpud`, a
## Python daemon that needs the NVIDIA `pynvml` binding, is not installed:
## Nixpkgs ships it only behind `withAtopgpu` (off by default), and this
## catalog carries no `pynvml` to offer that option with.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/at/atop/package.nix` (nixos-unstable `f13cc226`):
## 2.13.0 from the same URL, `pkg-config`, `glib zlib ncurses`, the default
## `install` target with the paths moved under `$out`, then `/var`, `/etc`
## and the versioned copies removed. Spack `builtin/packages/atop`
## (spack-packages `6421b5b7`): 2.5.0 at newest, `ncurses` and `zlib-api`,
## `-ltinfo` appended, no variants.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AtopVersion* = "2.13.0"
  AtopSourceUrl* =
    "https://www.atoptool.nl/download/atop-" & AtopVersion & ".tar.gz"
  AtopSourceHash* =
    "ea182f84c9f52ca922e5af4f17dff97ff424400a4f2f92393317a6af66e6a874"
  AtopSourceRepository* = "https://github.com/Atoptool/atop"
  AtopNcurseswLibs* = "-lncursesw -ltinfow"
    ## What `$(NCURSESW_LIBS)` expands to inside upstream's Makefile: the
    ## catalog ncurses' wide-character and terminfo libraries.
  AtopMakeVars* = [
    "NCURSESW_LIBS=" & AtopNcurseswLibs,
  ]
  AtopPrograms* = [
    "atop",
    "atopsar",
    "atopacctd",
    "atopconvert",
    "atopcat",
    "atophide",
  ]
  AtopManPages* = [
    "man/atop.1",
    "man/atopsar.1",
    "man/atopconvert.1",
    "man/atopcat.1",
    "man/atophide.1",
    "man/atoprc.5",
    "man/atopacctd.8",
  ]
  AtopNcursesPatch* =
    "sed -i 's/-lncursesw -lz/$(NCURSESW_LIBS) -lz/' ./src/Makefile"
  AtopInstallPatch* =
    "grep -q '^repro_install:' ./src/Makefile || printf '\\n" &
    ".PHONY: repro_install\\n" &
    "repro_install: all\\n" &
    "\\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man1 " &
      "$(DESTDIR)/usr/share/man/man5 $(DESTDIR)/usr/share/man/man8\\n" &
    "\\tcp atop atopacctd atopconvert atopcat atophide $(DESTDIR)/usr/bin/\\n" &
    "\\tln -sf atop $(DESTDIR)/usr/bin/atopsar\\n" &
    "\\tcp man/atop.1 man/atopsar.1 man/atopconvert.1 man/atopcat.1 " &
      "man/atophide.1 $(DESTDIR)/usr/share/man/man1/\\n" &
    "\\tcp man/atoprc.5 $(DESTDIR)/usr/share/man/man5/\\n" &
    "\\tcp man/atopacctd.8 $(DESTDIR)/usr/share/man/man8/\\n' >> ./src/Makefile"
  AtopNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "grep",
    "mkdir",
    "cp",
    "ln",
  ]
  AtopBuildDeps* = [
    "ncurses >=6.0",
    "zlib >=1.2.11",
    "glib2 >=2.32",
    "linux-headers >=4.19",
  ]
  AtopRuntimeDeps* = [
    "ncurses >=6.0",
    "zlib >=1.2.11",
    "glib2 >=2.32",
  ]

package atopSource:
  versions:
    "2.13.0":
      sourceRevision = "v" & AtopVersion
      sourceUrl = AtopSourceUrl
      sourceRepository = AtopSourceRepository

  fetch:
    url: AtopSourceUrl
    sha256: AtopSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile reads GLib's compile and link flags through pkg-config.
    "pkg-config"
    ## The source patches edit and extend the Makefile; the Makefile's
    ## compiler probe greps the preprocessor's macros.
    "sed"
    "grep"
    ## The appended `repro_install` target.
    "mkdir"
    "cp"
    "ln"

  buildDeps:
    "ncurses >=6.0"
    "zlib >=1.2.11"
    "glib2 >=2.32"
    ## `<linux/perf_event.h>`, `<linux/taskstats.h>`, `<linux/ethtool.h>`
    ## and `<linux/wireless.h>`.
    "linux-headers >=4.19"

  config:
    discard

  executable atop:
    ## The monitor: interactive, `-w` to record a raw log, `-r` to replay.
    discard

  executable atopsar:
    ## A link to `atop`, which reports sar-style under this name.
    discard

  executable atopacctd:
    ## The process-accounting daemon; it refuses to run without root.
    discard

  executable atopconvert:
    ## Converts raw logs written by older atop versions.
    discard

  executable atopcat:
    ## Concatenates raw logs.
    discard

  executable atophide:
    ## Writes a raw log with selected samples or processes left out.
    discard

  build:
    setCurrentOwningPackageOverride("atopSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @AtopMakeVars,
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[AtopNcursesPatch, AtopInstallPatch])
      for program in AtopPrograms:
        discard pkg.executable(program)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "zlib >=1.2.11"
    "glib2 >=2.32"
