## The catalog entries of `repro` (`reprobuild`) and `ct` (`codetracer`)
## place their programs' shell-completion files where `repro home apply`
## finds them.
##
## `repro home apply` reads a realized prefix's completion files at two
## conventional layouts: the Nix / XDG one
## (`share/bash-completion/completions/<p>`, `share/zsh/site-functions/_<p>`,
## `share/fish/vendor_completions.d/<p>.fish`) and clispec's archive layout
## (`share/<p>/completions/{<p>.bash,_<p>,<p>.fish,<p>.ps1}`), and links what
## it finds into the profile generation's completion tree. So an entry places
## the files when its realization's prefix holds them at one of those paths:
##
## * `reprobuild`: every slice is one of reprobuild's release archives,
##   unpacked with `stripComponents = 1`, which carry the archive layout
##   under `share/repro/completions/`. This test holds every slice to that
##   shape (the release, the identity fields, the strip depth, the engine as
##   executable). Whether the bytes of each archive really hold the files is
##   a download per platform; set `REPRO_PACKAGES_VERIFY_DOWNLOADS=1` and the
##   last case fetches the host's archive with `curl`, checks its digest
##   against the slice, and lists the completion files with `tar` (each must
##   call `repro __complete`). Without it that case says so loudly and does
##   nothing: CI does not download release archives, as
##   `just verify-macos-apps` does not.
## * `codetracer`: its one realization is the project's flake package, whose
##   install step puts `ct`'s Bash, Zsh and Fish files at the Nix layout with
##   `installShellCompletion`. Realizing it builds CodeTracer from source, so
##   this test checks the selector and the executable only.

import std/[os, osproc, sequtils, sets, strutils, unittest]

import repro_project_dsl

import ../packages/interfaces/reprobuild/repro as reprobuildInterface
import ../packages/interfaces/codetracer/repro as codetracerInterface

const
  ReprobuildVersion = "0.2.36"
  ReleaseBase = "https://github.com/metacraft-labs/reprobuild/releases/download/v" &
    ReprobuildVersion & "/reprobuild-" & ReprobuildVersion & "-"

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc assetPlatform(os, cpu: string): string =
  ## The platform part of a release asset's name.
  (if os == "macos": "darwin" else: os) & "-" & cpu

proc hostSlice(pkg: PackageDef): TarballProvisioningDef =
  let os =
    when defined(windows): "windows"
    elif defined(macosx): "macos"
    else: "linux"
  let cpu = when defined(arm64): "aarch64" else: "x86_64"
  for slice in pkg.tarballProvisioning:
    if slice.os == os and slice.cpu == cpu:
      return slice
  raise newException(KeyError, "no reprobuild slice for " & os & "-" & cpu)

suite "test_catalog_entries_place_completion":
  test "every reprobuild slice is a release archive unpacked to its layout":
    let pkg = interfaceNamed("reprobuild")
    check pkg.tarballProvisioning.len == 4
    var seen = initHashSet[string]()
    for slice in pkg.tarballProvisioning:
      let platform = slice.os & "-" & slice.cpu
      checkpoint(platform & ": " & slice.url)
      check platform notin seen
      seen.incl platform
      let asset = assetPlatform(slice.os, slice.cpu)
      let windows = slice.os == "windows"
      check slice.url == ReleaseBase & asset &
        (if windows: ".zip" else: ".tar.gz")
      check slice.archiveType == (if windows: "zip" else: "tar.gz")
      # Everything sits under reprobuild-<version>-<asset>/, so the archive
      # layout's share/repro/completions/ is at the prefix root only after
      # one component is stripped.
      check slice.stripComponents == 1
      check slice.executablePath ==
        (if windows: "bin/reprobuild.exe" else: "bin/reprobuild")
      check slice.packageId == "reprobuild@" & ReprobuildVersion
      check slice.sha256.len == 64
      check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
      check slice.lockIdentity == "tarball:reprobuild@" & ReprobuildVersion &
        ":" & platform & ":sha256:" & slice.sha256
    check seen == ["linux-x86_64", "linux-aarch64", "macos-aarch64",
      "windows-x86_64"].toHashSet

  test "codetracer is the project's flake package running ct":
    let pkg = interfaceNamed("codetracer")
    check pkg.tarballProvisioning.len == 0
    check pkg.nixProvisioning.len == 1
    let nix = pkg.nixProvisioning[0]
    check nix.selector.startsWith("github:metacraft-labs/codetracer/")
    # A full revision, never a branch: the realization is a pinned build.
    let rev = nix.selector["github:metacraft-labs/codetracer/".len ..
      nix.selector.find('#') - 1]
    check rev.len == 40
    check rev.allIt(it in {'0' .. '9', 'a' .. 'f'})
    check nix.selector.endsWith("#codetracer")
    check nix.executablePath == "bin/ct"

  test "the host's reprobuild archive holds repro's completion files":
    if getEnv("REPRO_PACKAGES_VERIFY_DOWNLOADS") != "1":
      echo "SKIP-LOUD: the archive download leg needs " &
        "REPRO_PACKAGES_VERIFY_DOWNLOADS=1; it did NOT run"
    else:
      let slice = hostSlice(interfaceNamed("reprobuild"))
      let dir = getTempDir() / ("catalog-completion-" & $getCurrentProcessId())
      createDir(dir)
      defer: removeDir(dir)
      let archive = dir / extractFilename(slice.url)
      let fetched = execCmdEx("curl -fsSL -o " & quoteShell(archive) & " " &
        quoteShell(slice.url))
      check fetched.exitCode == 0
      let digest = execCmdEx("sha256sum " & quoteShell(archive))
      check digest.output.splitWhitespace()[0] == slice.sha256
      let top = "reprobuild-" & ReprobuildVersion & "-" &
        assetPlatform(slice.os, slice.cpu)
      let files =
        if slice.os == "windows": @["repro.ps1"]
        else: @["repro.bash", "_repro", "repro.fish", "repro.ps1"]
      for f in files:
        let member = top & "/share/repro/completions/" & f
        checkpoint(member)
        let shown = execCmdEx("tar -xOzf " & quoteShell(archive) & " " &
          quoteShell(member))
        check shown.exitCode == 0
        check "__complete" in shown.output
