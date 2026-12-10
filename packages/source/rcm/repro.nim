## rcm from source: thoughtbot's dotfile management suite. `rcup` links the
## files of one or more dotfiles directories into `$HOME`, `rcdn` removes
## those links, `lsrc` lists what `rcup` would link, and `mkrc` moves a file
## into a dotfiles directory and links it back. Host- and tag-specific
## variants are directories named `host-<name>` and `tag-<name>`.
##
## * Source: https://thoughtbot.github.io/rcm/dist/rcm-1.3.6.tar.gz (1.3.6,
##   the latest release; tag v1.3.6, commit
##   ef34b0b0a664557ed0d276acffda3434acd49066). The GitHub release asset of
##   the same name is byte-identical.
## * sha256: computed over the bytes downloaded from the dist URL above.
##   Upstream publishes no checksum for this release; the Nixpkgs and
##   Homebrew pins of the same file carry the same digest.
## * Build: the release's generated `configure` (Autoconf 2.69) and
##   Makefile; nothing is compiled. The scripts and `share/rcm/rcm.sh` are
##   generated from their `.in` files, and the man pages are prebuilt.
##   `CONFIG_SHELL=/bin/sh` pins the shebang configure writes into the four
##   commands (`#!@SHELL@`): left to itself, configure picks the first shell
##   on the build host that passes its feature probe, which is how the
##   prebuilt scripts in the tarball came to say `#!/bin/bash`.
## * Relocation: each command finds `rcm.sh` through
##   `: ${RCM_LIB:=$(dirname "$0")/../share/rcm}`, which breaks when the
##   command is run through a symlink in another directory, as a profile
##   links it. After `make install` that line resolves `$0` with
##   `readlink -f` first (and falls back to `$0` where that fails), so the
##   install tree works wherever it is placed, and `RCM_LIB` still overrides
##   it. Nixpkgs instead writes the absolute output path into the scripts
##   (`fix-rcmlib-path.patch`), which a relocatable install tree cannot do.
## * Runtime: POSIX `sh` and the coreutils commands, `sed`, `grep`, `find`
##   and `diff`. `rcup` and friends also run `hostname` unless `-B` names the
##   host; the catalog has no identity that provides it yet, so it is taken
##   from the host. `rcup`, `rcdn` and `mkrc` run `lsrc` from PATH, as
##   upstream and Nixpkgs leave them, so the four commands work when their
##   directory is on PATH together, as a profile puts them; without `lsrc`
##   there, `rcup` links nothing.
## * Tests: upstream's `make check` runs cram, which the catalog does not
##   provide; it is not run (Nixpkgs does not run it either).
## * Prior art: Nixpkgs `pkgs/by-name/rc/rcm/package.nix` at
##   f13cc2263db2091fb4650f8029eb334455cbde33 (1.3.6 from the same URL, no
##   inputs, no configure flags, the RCM_LIB patch above). Spack has no rcm
##   package. Neither exposes a build option, so this recipe has none.
## * Verification: built in the cloud sandbox (V2), with `repro build` and
##   the host's GNU make 4.4.1 on PATH; the build-output test then ran
##   `lsrc`, `rcup` and `rcdn` through symlinks in a directory on PATH,
##   against a fixture dotfiles directory in a temporary home.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RcmVersion* = "1.3.6"
  RcmSourceUrl* = "https://thoughtbot.github.io/rcm/dist/rcm-1.3.6.tar.gz"
  RcmSourceSha256* =
    "f4fdfbc451d1fb5764531290a202a0a871f6b81ba3c01a6b76c49435c85080a5"
  RcmSourceRepository* = "https://github.com/thoughtbot/rcm.git"
  RcmCommands* = ["lsrc", "mkrc", "rcdn", "rcup"]
  RcmConfigShell* = "/bin/sh"
  RcmLibLine* = ": ${RCM_LIB:=$(dirname \"$0\")/../share/rcm}"
    ## How each installed command finds `rcm.sh`, as upstream writes it.
  RcmRelocatedLibLine* =
    ": ${RCM_LIB:=$(dirname \"$(readlink -f \"$0\" 2>/dev/null || " &
    "printf '%s' \"$0\")\")/../share/rcm}"
    ## The same lookup through the command's resolved location.

proc shellSingleQuoted(value: string): string =
  "'" & value.replace("'", "'\"'\"'") & "'"

proc sedLiteralPattern(value: string): string =
  ## `value` as a basic regular expression that matches only itself.
  for ch in value:
    if ch in {'\\', '.', '*', '[', ']', '^', '$', '#'}:
      result.add('\\')
    result.add(ch)

proc sedLiteralReplacement(value: string): string =
  for ch in value:
    if ch in {'\\', '&', '#'}:
      result.add('\\')
    result.add(ch)

proc rcmRelocationCommand*(): string =
  ## Rewrites the `RCM_LIB` line of every installed command, and fails when
  ## a command does not carry it, so an upstream change cannot go unnoticed.
  let script = "s#^" & sedLiteralPattern(RcmLibLine) & "$#" &
    sedLiteralReplacement(RcmRelocatedLibLine) & "#"
  result = "cd \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin\" && for command in " &
    RcmCommands.join(" ") & "; do " &
    "grep -qxF " & shellSingleQuoted(RcmLibLine) & " \"$command\" && " &
    "sed -i " & shellSingleQuoted(script) & " \"$command\" && " &
    "grep -qxF " & shellSingleQuoted(RcmRelocatedLibLine) & " \"$command\"" &
    " || { echo \"rcm: no RCM_LIB line to relocate in $command\" >&2; " &
    "exit 1; }; done"

package rcmSource:
  versions:
    "1.3.6":
      sourceRevision = "v" & RcmVersion
      sourceUrl = RcmSourceUrl
      sourceRepository = RcmSourceRepository

  fetch:
    url: "https://thoughtbot.github.io/rcm/dist/rcm-1.3.6.tar.gz"
    sha256: "f4fdfbc451d1fb5764531290a202a0a871f6b81ba3c01a6b76c49435c85080a5"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "sed"
    "grep"
    "awk"

  config:
    discard

  executable lsrc:
    discard
  executable mkrc:
    discard
  executable rcdn:
    discard
  executable rcup:
    discard

  build:
    setCurrentOwningPackageOverride("rcmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        postInstallCommands = @[rcmRelocationCommand()],
        extraEnv = @[("CONFIG_SHELL", RcmConfigShell)])
      for command in RcmCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sh"
    "coreutils"
    "sed"
    "grep"
    "find"
    "diff"
