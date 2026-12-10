## A tiny catalog for `tests/test_everyday_coverage.nim`: one package per way
## the everyday coverage report can classify a name. Nothing here is
## downloaded or built; the URLs are on the reserved `.invalid` domain and
## the digests are placeholders, because the report reads only which
## realizations a package declares.

{.used.}

import repro_project_dsl

const Placeholder = "0000000000000000000000000000000000000000000000000000000000000000"

# Realized from source: the test gives it a recipe directory. It also has a
# Linux archive, to check that the source recipe is the answer reported.
package `fixture-built`:
  provisioning:
    tarball url = "https://example.invalid/fixture-built-1.0-linux-x86_64.tar.gz",
      sha256 = Placeholder,
      archiveType = "tar.gz",
      executablePath = "bin/fixture-built",
      version = "1.0",
      packageId = "fixture-built@1.0",
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fixture-built@1.0:linux-x86_64:sha256:" & Placeholder

# Realized by archive on Linux x86_64.
package `fixture-archive`:
  provisioning:
    tarball url = "https://example.invalid/fixture-archive-1.0-linux-x86_64.tar.gz",
      sha256 = Placeholder,
      archiveType = "tar.gz",
      executablePath = "bin/fixture-archive",
      version = "1.0",
      packageId = "fixture-archive@1.0",
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fixture-archive@1.0:linux-x86_64:sha256:" & Placeholder

# Realized only through nixpkgs.
package `fixture-nix`:
  provisioning:
    nixPackage "nixpkgs#fixture-nix", executablePath = "bin/fixture-nix"

# Realized only as a macOS app bundle.
package `fixture-macos`:
  provisioning:
    tarball url = "https://example.invalid/FixtureMac-1.0.zip",
      sha256 = Placeholder,
      archiveType = "zip",
      installMethod = "app-bundle",
      appBundle = "FixtureMac.app",
      bundleId = "invalid.example.FixtureMac",
      teamId = "FIXTURE000",
      version = "1.0",
      executablePath = "FixtureMac.app/Contents/MacOS/FixtureMac",
      packageId = "fixture-macos@1.0",
      cpu = "any",
      os = "macos",
      lockIdentity = "tarball:fixture-macos@1.0:macos-any:sha256:" & Placeholder

# Realized only by an archive for another platform.
package `fixture-windows`:
  provisioning:
    tarball url = "https://example.invalid/fixture-windows-1.0-windows-x86_64.zip",
      sha256 = Placeholder,
      archiveType = "zip",
      executablePath = "fixture-windows.exe",
      version = "1.0",
      packageId = "fixture-windows@1.0",
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:fixture-windows@1.0:windows-x86_64:sha256:" & Placeholder

# Declared by name, realized by nothing.
package `fixture-named`:
  discard
