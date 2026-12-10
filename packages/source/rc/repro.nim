## rc, Byron Rakitzis' implementation of the Plan 9 shell, from its 1.7.4
## release tarball.
##
## 1.7.4 (2015) is rc's only release; development continues untagged on
## upstream's master branch. The release tarball carries an Autoconf
## `configure` and a generated `parse.c`, so the build needs a C compiler and
## make, no autotools or yacc. Upstream's download host no longer answers,
## and the repository has no release assets, so the fetch takes the original
## tarball from the Debian archive's snapshot service, where it is stored
## unchanged as `rc_1.7.4.orig.tar.gz`. The build runs on a copy of the
## source inside `$out` and installs with the FHS prefix `/usr` through
## `DESTDIR`, exposing the staged tree at the output root as the catalog's
## perl recipe does.
##
## Adjustments to the release, each in the build copy:
##
## - `-std=gnu17`: rc.h defines its own `bool`, which is a keyword in C23,
##   GCC 15's default (upstream fixed this after 1.7.4).
## - `configure` looks for `tgetent` in `-ltinfo`, `-ltermcap` and
##   `-lncurses`; the catalog's ncurses provides it in the wide-character
##   `-ltinfow`, so the probe is pointed there.
## - The `history` install hook writes to `$(bindir)` without `DESTDIR`
##   (the fix MacPorts and pkgsrc carry is applied).
## - `configure` stamps its run date into `$version` and probes which of a
##   list of directories exist on the build host for the default path; the
##   date is pinned to the release date and the path to what that probe
##   finds on a Linux host (`/usr/local/bin /usr/bin /bin .`).
##
## Options, mirroring Nixpkgs' `readlineSupport` and `historySupport` with
## the same defaults: `readline` (on) builds with `--with-edit=readline`, off
## with `--with-edit=null`; `history` (on) builds and installs the `-`,
## `--`, `-p` and `--p` history commands.
##
## Nixpkgs (`pkgs/by-name/rc/rc`) builds a 2025 snapshot of master with its
## hand-written Makefile (`EDIT=readline`, `LDLIBS=-lncurses`,
## `-DSIGCLD=SIGCHLD`); there is no release of that tree to pin. Spack has
## no rc package. The command is installed as `rc`, which collides with
## OpenRC's `rc` on systems that use it.
##
## Digest: upstream publishes no checksum, so this is the SHA-256 of the
## bytes downloaded on 2026-12-10; Debian's signed `rc_1.7.4-1.dsc` records
## the same value, and MacPorts, Gentoo and pkgsrc record the same file.
## Not built.

import repro_project_dsl

const
  RcVersion* = "1.7.4"
  RcReleaseDate* = "2015-05-13"
  RcSourceUrl* =
    "https://snapshot.debian.org/archive/debian/20160927T044906Z/pool/" &
      "main/r/rc/rc_1.7.4.orig.tar.gz"
  RcSourceHash* =
    "5ed26334dd0c1a616248b15ad7c90ca678ae3066fa02c5ddd0e6936f9af9bfd8"
  RcSourceRepository* = "https://github.com/rakitzis/rc"
  RcReadlineConfigKey* = "package.rcSource.readline"
  RcHistoryConfigKey* = "package.rcSource.history"
  RcBuildDir* = "$out/.rc-build"
  RcStageDir* = "$out/.rc-stage"
  RcDefaultPath* = "\"/usr/local/bin\",\"/usr/bin\",\"/bin\",\".\""
  RcHistoryCommands* = ["-", "--", "-p", "--p"]
  RcNativeBuildDeps* = [
    "gcc >=11",
    "make",
    "sh",
    "sed",
    "grep",
    "mkdir",
    "cp",
    "rm",
  ]
  RcBuildDeps* = [
    "readline",
    "ncurses",
  ]
  RcRuntimeDeps* = [
    "readline",
    "ncurses",
  ]
  RcTinfoProbe* =
    "cd " & RcBuildDir & " && sed -i 's/-ltinfo\\b/-ltinfow/g' configure"
  RcHistoryInstallFix* =
    "cd " & RcBuildDir & " && sed -i " &
      "'/^@AMC_HISTORY_TRUE@/s|$(bindir)/|$(DESTDIR)$(bindir)/|g' Makefile.in"
  RcPinReleaseDate* =
    "cd " & RcBuildDir & " && sed -i 's|^#define RELDATE .*|" &
      "#define RELDATE \"" & RcReleaseDate & "\"|' config.h && " &
      "grep -qx '#define RELDATE \"" & RcReleaseDate & "\"' config.h"

proc rcReadlineRequested*(): bool =
  ## Whether this build edits command lines with GNU readline.
  readConfigurable[bool](RcReadlineConfigKey)

proc rcHistoryRequested*(): bool =
  ## Whether this build installs the history commands.
  readConfigurable[bool](RcHistoryConfigKey)

func rcConfigureCommand*(readline, history: bool): string =
  ## Upstream's `configure`, run in the build copy.
  result = "cd " & RcBuildDir & " && sh ./configure --prefix=/usr " &
    (if readline: "--with-edit=readline" else: "--with-edit=null")
  if history:
    result.add " --with-history"
  result.add " '--enable-def-path=" & RcDefaultPath & "'"
  result.add " CFLAGS='-O2 -std=gnu17'"

package rcSource:
  versions:
    "1.7.4":
      sourceRevision = "v" & RcVersion
      sourceUrl = RcSourceUrl
      sourceRepository = RcSourceRepository

  fetch:
    url: RcSourceUrl
    sha256: RcSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make"
    # configure, the Makefile and the adjustments to the build copy.
    "sh"
    "sed"
    "grep"
    "mkdir"
    "cp"
    "rm"

  buildDeps:
    "readline"
    # `tgetent`, from libtinfow.
    "ncurses"

  config:
    ## Edit command lines with GNU readline, like Nixpkgs' `readlineSupport`.
    ## Off builds rc without line editing.
    readline: bool = true
    ## Build and install the `-`, `--`, `-p` and `--p` history commands,
    ## like Nixpkgs' `historySupport`.
    history: bool = true

  executable rc:
    build:
      let history = rcHistoryRequested()
      shell "rm -rf " & RcBuildDir & " " & RcStageDir & " && mkdir -p " &
        RcBuildDir & " && cp -a $extracted/. " & RcBuildDir & "/"
      shell RcTinfoProbe
      shell RcHistoryInstallFix
      shell rcConfigureCommand(rcReadlineRequested(), history)
      shell RcPinReleaseDate
      shell "cd " & RcBuildDir & " && make"
      shell "cd " & RcBuildDir & " && make install DESTDIR=" & RcStageDir
      shell "cp -a " & RcStageDir & "/usr/. $out/ && rm -rf " &
        RcStageDir & " " & RcBuildDir
      shell "test -f $out/share/man/man1/rc.1"
      if history:
        var installed = ""
        for command in RcHistoryCommands:
          if installed.len > 0:
            installed.add " && "
          installed.add "test -x '$out/bin/" & command & "'"
        shell installed
      shell "$out/bin/rc -c 'echo rc-ok'"

  runtimeDeps:
    "readline"
    "ncurses"
