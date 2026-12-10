## passage 1.7.4a2 from source -- passage, the password store that keeps
## each secret in an age-encrypted file (a fork of password-store, `pass`,
## with age in place of GnuPG; public identity `passage`,
## `packages/interfaces/passage`).
##
## Source: the `1.7.4a2` tag of https://github.com/FiloSottile/passage, the
## newest of its three tags (1.7.4a0, 1.7.4a1, 1.7.4a2; upstream has never
## tagged a release without the `aN` suffix) and also the head of `main`, a
## lightweight tag on commit `4e4c5ae14be91833791d45608f50868175c1490f`.
## passage is one bash script, `src/password-store.sh`, and that one file is
## what is fetched, at the tag's commit. Upstream publishes no release
## archive or checksum, and GitHub's generated tag archives do not answer
## from the sandbox this recipe was written in, so the SHA-256 is of the
## file downloaded on 2026-12-10 (22 581 bytes), whose git blob id,
## `02d3fb0235b6d626034d666781e43bcef428797f`, is the one the tag's tree
## holds.
##
## Build: the one edit upstream's `make install` makes on Linux (there is no
## `src/platform/linux.sh`): drop the platform-file line and point
## `SYSTEM_EXTENSION_DIR` at `$(LIBDIR)/passage/extensions`, with
## `PREFIX=/usr`. The result is byte-for-byte the `bin/passage` that
## `make install PREFIX=/usr` writes from the tag's tree. The bash, zsh and
## fish completions, three more files of that tree, are not installed. The
## script prints `v1.7.4` for `--version`, as every 1.7.4aN tag does.
##
## Prior art: Nixpkgs (`pkgs/by-name/pa/passage`, 1.7.4a2) runs the
## Makefile's install with `WITH_ALLCOMP=yes`, then wraps the script with a
## `PATH` of its runtime tools and the absolute path of `age`, moves the
## extension directory to password-store's so `pass` extensions can be
## shared, and patches the clipboard helper for its single-binary coreutils,
## whose `sleep` does not run under another `argv[0]`. None of that is done
## here: the runtime tools are `runtimeDeps:` and found on `PATH`,
## extensions stay in passage's own directory, and `passage -c` needs a
## `sleep` that runs under the name `clip()` gives it. Nixpkgs has no build
## options for it; Spack has no passage package.
##
## Runtime: bash, age (or `PASSAGE_AGE`), GNU getopt (util-linux; without it
## the option parser loops), coreutils, find, grep and sed. All but getopt
## are `runtimeDeps:`. The catalog's `util-linux` realizes its libraries and
## its mount and disk tools, not `getopt`, so getopt comes from the host.
## Optional: tree
## (`passage ls` and a bare `passage`), git for a store that is a git
## repository, qrencode for `-q`, and wl-clipboard or xclip with pkill for
## `-c`. `--version` reads the identities file first, so it needs
## `PASSAGE_IDENTITIES_FILE` (or `~/.passage/identities`) to exist.
##
## Licence: GPL-2.0-or-later. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  PassageVersion* = "1.7.4a2"
  PassageCommit* = "4e4c5ae14be91833791d45608f50868175c1490f"
  PassageRepository* = "https://github.com/FiloSottile/passage.git"
  PassageScriptUrl* = "https://raw.githubusercontent.com/FiloSottile/passage/" &
    PassageCommit & "/src/password-store.sh"
  PassageScriptSha256* =
    "1a6394cb946fe469c2a6c4442cbaa2d0d144e09a43ea3d98ad92d482685cbb29"

const PassageInstallCommand* =
  "mkdir -p $out/usr/bin $out/usr/lib/passage/extensions $out/bin" &
  " && sed '/PLATFORM_FUNCTION_FILE/d;" &
  "s:^SYSTEM_EXTENSION_DIR=.*:SYSTEM_EXTENSION_DIR=\"/usr/lib/passage/extensions\":'" &
  " $extracted/source > $out/usr/bin/passage" &
  " && chmod 0755 $out/usr/bin/passage" &
  " && cp $out/usr/bin/passage $out/bin/passage"
  ## The Makefile's Linux install of the script, with `PREFIX=/usr` (so
  ## `LIBDIR=/usr/lib`), into `$out/usr`; plus the executable at
  ## `$out/bin/passage`, where the artifact is looked up.

package passageSource:
  versions:
    "1.7.4a2":
      sourceRevision = PassageCommit
      sourceUrl = PassageScriptUrl
      sourceRepository = PassageRepository

  fetch:
    url: PassageScriptUrl
    sha256: PassageScriptSha256
    # One file, copied to `$extracted/source`.
    dataFile: true

  nativeBuildDeps:
    ## `sh` selects the from-source-custom convention; the install runs
    ## sed, mkdir, chmod and cp.
    "sh"
    "sed"
    "coreutils"

  executable passage:
    build:
      shell PassageInstallCommand

  runtimeDeps:
    "bash"
    "age"
    "coreutils"
    "find"
    "grep"
    "sed"
