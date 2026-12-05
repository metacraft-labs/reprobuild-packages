## codetracer -- CodeTracer, the time-traveling debugger (`ct`)
## (metacraft-labs/codetracer).
##
## ## Realizations
##
## * Linux and macOS: the project's own flake, `packages.<system>.codetracer`,
##   at a pinned revision of the public repository. It builds CodeTracer from
##   source and installs `bin/ct`. Its inputs are fetched as the flake's own
##   lock pins them.
##
## Release artifacts are not pinned: the published releases (26.10.1 and
## earlier) predate the completion files, the AppImage keeps its files inside
## its image where no extracting realizer reaches them, and the macOS DMG
## carries them inside the application bundle.
##
## ## Shell completion
##
## The flake's package installs `ct completion <shell>`'s Bash, Zsh and Fish
## scripts under `share/` with nixpkgs' `installShellCompletion`
## (`share/bash-completion/completions/ct`, `share/zsh/site-functions/_ct`,
## `share/fish/vendor_completions.d/ct.fish`). `repro home apply` finds them
## there and links them into the profile generation's completion tree, so a
## profile that names this package completes `ct`.
##
## A profile that names this package gets the launcher `codetracer`, which
## runs `bin/ct`; a package exports only its own name.
##
## The revision below is the `agents` tip of 2026-12-04; it carries the
## completion install.

import repro_project_dsl

package codetracer:
  provisioning:
    # The selector must be one string literal (the macro derives the lock
    # identity from it), so the revision is written out here.
    nixPackage "github:metacraft-labs/codetracer/3952f9838ea1248708541dc67d1af44e20b35a42#codetracer",
      executablePath = "bin/ct"
