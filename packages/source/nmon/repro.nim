## nmon built from its upstream release.
##
## nmon (Nigel's performance Monitor) is one C file linked against ncurses
## and libm. On a terminal it shows CPU, memory, disk, network and process
## panels. `nmon -f` records samples in the background to a comma-separated
## file that spreadsheets and charting tools read.
##
## ## Source and digest
##
## 16t (2026-09-30) is the latest release and SourceForge's default Linux
## download. Upstream ships it only inside `nmon16t_code_binaries.tar.gz`.
## That archive has no top-level directory and holds `nmon16t.c` and a
## Makefile next to upstream's per-distribution binaries and documents. The
## SHA-256 below is the one SourceForge publishes for the file; the tarball
## downloaded on 2026-12-10 matched it (3,327,498 bytes). Only `nmon16t.c`
## is compiled. The prebuilt binaries in the archive are never used.
##
## 16t stops writing the per-snapshot `ZZZZ,Tnnnn,<time>,<date>` lines to
## `-f` recordings. Upstream removed the rrdtool output in this release, and
## the timestamp line was removed with it (see the bundled
## `nmon_linux_16s_16t.diff`). A 16t recording numbers its snapshots but
## does not record when each was taken. 16s, the previous release and the
## one Nixpkgs and Fedora package, still writes the lines.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` on x86_64
## Linux, against the catalog's ncurses and linux-headers built from source.
## Run by its full path under `env -i`, `nmon -V` printed `nmon version
## 16t`, and `nmon -F <file> -s 1 -c 1` recorded one snapshot whose
## `AAA,progname` line reads `nmon`.
##
## ## Build
##
## Upstream's Makefile names its output after the build host's
## `/etc/os-release`, so the recipe calls the compiler directly. nmon needs
## exactly one platform define. The recipe picks it from the build machine's
## `uname -m`, as upstream's Makefile does: `X86`, `ARM`, `POWER` or
## `MAINFRAME`. The flags follow Nixpkgs (`-O2 -Wall`). Nixpkgs also passes
## `-D JFS -D GETUSER -D LARGEMEM`, but no 16-series source reads those
## defines, so they are left out. The link names the catalog ncurses'
## libraries, `-lncursesw -ltinfow`, as the catalog's gdisk recipe does. The
## catalog's ncurses is the wide-character build, with the terminfo
## routines in a separate library and no `.pc` files. The recipe does not
## ask pkg-config, because the answer would describe another ncurses: in a
## build that used the host's pkg-config, nmon linked the catalog's
## `libncursesw` together with the host's `libtinfo` and crashed when it
## started. nmon includes `<ncurses.h>` and calls only the narrow-character
## API, which `libncursesw` also provides.
##
## The compile reads a patched copy of `nmon16t.c`. nmon takes its program
## name from `argv[0]` by scanning back from the end for a `/`. When it finds
## one it moves the start of the name past it but keeps scanning with the
## same index, so it reads beyond the end of `argv[0]` into the strings that
## follow it on the stack. With a long absolute path and a small environment
## the scan runs off the top of the stack and nmon crashes before it starts:
## a 16t or 16s build run as `/a/long/path/usr/bin/nmon -V` under `env -i`
## did so in the sandbox, while `./nmon -V` did not. Otherwise the name it
## records in the `AAA,progname` line of a recording can be the tail of an
## unrelated string. The recipe adds a `break;` after that assignment, so the
## scan stops at the last `/` and the name is the program's basename, and it
## checks that the change applied. Nixpkgs does not patch this.
##
## No manual page is installed. Upstream ships none (its help text is
## `nmon -h`), and Nixpkgs installs only the program.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/nm/nmon/package.nix` (nixos-unstable `f13cc226`):
## 16s, with `lmon16s.c` fetched on its own from SourceForge. Nixpkgs runs
## `cc -g -O2 -D JFS -D GETUSER -Wall -D LARGEMEM -lncurses -lm` plus the
## platform define, installs only the program and has no options. Spack has
## no nmon package.

import repro_project_dsl

const
  NmonVersion* = "16t"
  NmonSourceUrl* =
    "https://downloads.sourceforge.net/project/nmon/nmon" & NmonVersion &
      "_code_binaries.tar.gz"
  NmonSourceHash* =
    "3670961c78adf3be0f40cbffbd551c8ea7e982a56e1ffa2aa12ef66cdadc2f51"
  NmonSourceRepository* = "https://sourceforge.net/projects/nmon/"
  NmonSourceFile* = "nmon" & NmonVersion & ".c"
  NmonCflags* = "-O2 -Wall"
  NmonNcurseswLibs* = "-lncursesw -ltinfow"
  NmonPlatformDefine* =
    "case \"$(uname -m)\" in " &
      "x86_64) platform=X86 ;; " &
      "aarch64) platform=ARM ;; " &
      "ppc64le) platform=POWER ;; " &
      "s390x) platform=MAINFRAME ;; " &
      "*) echo \"nmon: no platform define for $(uname -m)\" >&2; exit 1 ;; " &
    "esac"
  NmonScratch* = "$out/.nmon-build"
  NmonPatchedSource* = NmonScratch & "/" & NmonSourceFile
  NmonProgramNameFix* =
    "sed 's/progname = &progname\\[i + 1\\];/& break;/' $extracted/" &
      NmonSourceFile & " > " & NmonPatchedSource & " && " &
      "grep -q 'progname = &progname\\[i + 1\\]; break;' " & NmonPatchedSource &
      " || { echo 'nmon: the program name fix did not apply' >&2; exit 1; }"
  NmonCompile* =
    NmonPlatformDefine & "; gcc " & NmonCflags & " -D \"$platform\" " &
      "-o $out/bin/nmon " & NmonPatchedSource & " " &
      NmonNcurseswLibs & " -lm"
  NmonNativeBuildDeps* = [
    "gcc >=11",
    "sh",
    "mkdir",
    "uname",
    "sed",
    "grep",
    "rm",
  ]
  NmonBuildDeps* = [
    "ncurses >=6.0",
    "linux-headers >=4.19",
  ]
  NmonRuntimeDeps* = [
    "ncurses >=6.0",
  ]

package nmonSource:
  versions:
    "16t":
      sourceRevision = NmonVersion
      sourceUrl = NmonSourceUrl
      sourceRepository = NmonSourceRepository

  fetch:
    url: NmonSourceUrl
    sha256: NmonSourceHash
    # The archive holds its files at the root, with no directory around them.
    extractStrip: 0

  nativeBuildDeps:
    ## Compiles and links the single source file.
    "gcc >=11"
    "sh"
    "mkdir"
    ## Picks the platform define, as upstream's Makefile does.
    "uname"
    ## Patch the program name scan and check that the patch applied.
    "sed"
    "grep"
    ## Removes the scratch copy of the patched source.
    "rm"

  buildDeps:
    ## `<ncurses.h>`, `libncursesw` and `libtinfow`.
    "ncurses >=6.0"
    ## glibc's `<sys/ioctl.h>` includes the kernel's `<asm/ioctls.h>`.
    "linux-headers >=4.19"

  config:
    discard

  executable nmon:
    ## The monitor: interactive on a terminal, a background recorder with
    ## `-f`.
    build:
      shell "mkdir -p $out/bin " & NmonScratch
      shell NmonProgramNameFix
      shell NmonCompile
      shell "rm -rf " & NmonScratch

  runtimeDeps:
    "ncurses >=6.0"
