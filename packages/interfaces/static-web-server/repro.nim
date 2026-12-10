## static-web-server -- a static file server written in Rust.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The command
## is `static-web-server`: HTTP/1 and HTTP/2 with TLS, compression,
## directory listings, basic auth and a TOML configuration file.
##
## The archive arm is upstream's own Linux x86_64 release asset for 2.44.3,
## the static `x86_64-unknown-linux-musl` build. The tarball wraps its
## payload in a versioned directory, which the slice strips. Its SHA-256 is
## the one upstream publishes in `static-web-server-v2.44.3-SHA256SUM`
## beside the assets; the bytes downloaded here matched it, and the binary
## ran here and reported `Version: 2.44.3`. Only the Linux x86_64 asset is
## pinned here; upstream also publishes other targets.
##
## `packages/source/static-web-server` builds the same version from the
## crate. nixpkgs packages the same program as the attribute
## `static-web-server`.

import repro_project_dsl

const
  StaticWebServerVersion = "2.44.3"
  StaticWebServerLinuxX64Url =
    "https://github.com/static-web-server/static-web-server/releases/download/v" &
    StaticWebServerVersion & "/static-web-server-v" & StaticWebServerVersion &
    "-x86_64-unknown-linux-musl.tar.gz"
  StaticWebServerLinuxX64Sha256 =
    "d97a9c74be2e547c80669bcf797c1254fb3d4bac92600967081dc60f594ce30a"

package `static-web-server`:
  provisioning:
    tarball url = StaticWebServerLinuxX64Url,
      sha256 = StaticWebServerLinuxX64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "static-web-server",
      packageId = "static-web-server@" & StaticWebServerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:static-web-server@" & StaticWebServerVersion &
        ":linux-x86_64:sha256:" & StaticWebServerLinuxX64Sha256
