## `sysz` from source: the fzf front end for systemctl (joehillen/sysz).
##
## sysz is a single bash script with no build step, so this recipe fetches
## that one file and installs it as `bin/sysz`. It realizes the `sysz`
## interface in `packages/interfaces/sysz`.
##
## ## What the version pins
##
## 1.4.3, upstream's latest release (a lightweight tag on commit 74a477b6,
## 2021-10-12). Later commits on master are untagged fixes and still report
## 1.4.3. The script is fetched from raw.githubusercontent.com at the tag's
## commit, so the URL itself names an immutable revision. Upstream publishes
## no checksum for the script. The SHA-256 below was computed over the bytes
## downloaded from that URL; the same bytes are the `sysz` blob of tag 1.4.3
## and upstream's `sysz` release asset for 1.4.3.
##
## ## What it needs at run time
##
## bash 4.2 or later (`shopt -s lastpipe`), and fzf 0.27.1 or later: the
## script checks fzf's version before it parses any option, so even
## `--version` exits with an error without fzf on PATH. It also uses
## coreutils (including GNU `sort -V`), grep and sed. `systemctl`,
## `journalctl` and, for system units when not root, `sudo` come from the
## system being managed, as in nixpkgs.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/sy/sysz/package.nix` installs the script as
## `libexec/sysz` and wraps it with fzf and gawk on PATH. This recipe
## declares fzf and bash as runtime dependencies instead of wrapping, and
## installs the script as `bin/sysz` directly: the script prints its own
## file name in `--version` and `--help`, so it must keep the name `sysz`.
## gawk is not declared because the 1.4.3 script never runs awk. Neither
## nixpkgs nor upstream exposes a configuration option, and Spack has no
## sysz package, so this recipe has none.
##
## Built in the cloud sandbox (V2): a path-mode build installed the script
## byte for byte, and with fzf on PATH `sysz --version` printed
## `sysz 1.4.3`.

import repro_project_dsl

const
  SyszVersion* = "1.4.3"
  SyszCommit* = "74a477b630b916c400f5318f02235b7d0342fb50"
  SyszRepository* = "https://github.com/joehillen/sysz"
  SyszScriptUrl* =
    "https://raw.githubusercontent.com/joehillen/sysz/" & SyszCommit & "/sysz"
  SyszScriptSha256* =
    "875f8ddfb7d339979ca9b36907f2640cbbd4e9ac861d40188455926dfdcdd576"
  SyszMinimumFzf* = "0.27.1"
    ## The `MIN_FZF` the 1.4.3 script enforces at start-up.
  SyszInstallCommand* =
    "mkdir -p $out/bin && cp source $out/bin/sysz && chmod 0755 $out/bin/sysz"
    ## `source` is the fetched script: a `dataFile` fetch places the
    ## downloaded file at `<extracted>/source`, and shell actions run there.

package syszSource:
  versions:
    "1.4.3":
      sourceRevision = SyszVersion
      sourceUrl = SyszScriptUrl
      sourceRepository = SyszRepository

  fetch:
    url: SyszScriptUrl
    sha256: SyszScriptSha256
    # The script is the whole source: keep the file as it is, no archive.
    dataFile: true

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable sysz:
    build:
      shell SyszInstallCommand

  runtimeDeps:
    "bash"
    "fzf"
