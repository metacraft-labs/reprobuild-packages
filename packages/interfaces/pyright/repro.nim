## pyright -- Microsoft's static type checker for Python, and its language
## server (microsoft/pyright).
##
## Realizations:
##
## * Every platform: upstream's npm package, 1.1.414, run by `node`.
## * Linux and macOS, both architectures: the pinned nixpkgs' `pyright`,
##   which installs both `pyright` and `pyright-langserver`.
##
## ## The npm realization
##
## The published archive is upstream's production rspack build of
## `packages/pyright` (`dist/pyright.js`, `dist/pyright-langserver.js`, the
## shared `vendor.js` and `pyright-internal.js` chunks and
## `dist/typeshed-fallback/`), so it is taken as published: it is prebuilt
## JavaScript, not rebuilt here. It is self-contained -- its only declared
## dependency is the optional, macOS-only `fsevents` -- so it needs no
## closure manifest. `index.js` and `langserver.index.js` are the two npm
## `bin` shims; each points the bundle at `dist/` and loads it.
##
## `launcher = "node"` writes `pyright` and `pyright.cmd` beside `index.js`.
## A tarball record names one executable, so this arm launches the checker;
## an editor that starts `pyright-langserver` runs
## `node <prefix>/langserver.index.js --stdio`, or takes the Nix arm, which
## installs both commands. pyright 1.1.414 needs node >= 14.
##
## The archive's SHA-256 was computed over the downloaded file, whose sha512
## matches the `integrity` the npm registry publishes for 1.1.414
## (published 2026-09-09; checked 2026-12-10). An LSP `initialize` sent to
## `node langserver.index.js --stdio` from the realized archive answered
## with its capabilities.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  PyrightVersion = "1.1.414"
  PyrightSha256 =
    "bf5f473f6167c0d14175492c3263d783b4489a6956e1c06c18e15228e3a3fa42"

package pyright:
  provisioning:
    nixPackage "nixpkgs#pyright", executablePath = "bin/pyright",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://registry.npmjs.org/pyright/-/pyright-" &
        PyrightVersion & ".tgz",
      sha256 = PyrightSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "index.js",
      executableAlias = "pyright",
      launcher = "node",
      packageId = "pyright@" & PyrightVersion,
      lockIdentity = "tarball:pyright@" & PyrightVersion & ":sha256:" &
        PyrightSha256
