## hashdeep from its upstream release tag.
##
## hashdeep and the md5deep family (`md5deep`, `sha1deep`, `sha256deep`,
## `tigerdeep`, `whirlpooldeep`): six programs built from the same C++
## sources, each picking its mode from the name it runs under. Built in
## the cloud sandbox (V2).
##
## ## What the pin is
##
## 4.4, the last release; nothing newer is tagged. The pin is the
## `release-4.4` tag (2014-01-29), the tree nixpkgs and Debian build.
## Upstream published no source tarball of its own, so the fetch pins
## Debian's `hashdeep_4.4.orig.tar.gz`, which is byte for byte
## `git archive --prefix=hashdeep-release-4.4/ release-4.4 | gzip -n` of the
## tag, i.e. GitHub's archive of it. Its SHA-256 is the one Debian records
## in `hashdeep_4.4-7.1.dsc`, and the downloaded tarball matches it. If the
## pool drops the file, snapshot.debian.org keeps the same bytes at
## https://snapshot.debian.org/file/cb4e313352974299c32bc55fe56396adb74517ef.
## The `v4.4` tag (2015-03-31), which GitHub's release page points at, adds
## 15 commits of documentation, a `configure.ac` fix and a raw-device size
## fix, and has no tarball this recipe could pin.
##
## ## What the build does
##
## The tag carries no generated `configure`, so `autoreconf -fi`
## (`patchHardcodedFile`) generates it, replacing the 2003 `config.guess`
## and `config.sub` the tree vendors. Before that the recipe applies the
## two upstream commits nixpkgs applies, kept under `patches/` (applied
## once: a second configure of the same tree finds the stamp and skips
## them):
##
## * `fix-cpp-defect-report-1512.patch`, commit 6ef69a2: an ordered
##   comparison between a pointer and zero, which GCC rejects since GCC 11
##   (C++ defect report 1512).
## * `string-literal-spacing.patch`, commit 18a6b5d (pull request 385): a
##   space between string literals and the macros after them, which C++11
##   reads as user-defined literal suffixes. GCC only warns; nixpkgs
##   applies it, and so does this recipe.
##
## `configure` takes no options beyond the standard ones (its only own
## switch, `--with-noopt`, turns optimization off), so the recipe passes
## only the constructor's `--prefix=/usr`, as nixpkgs passes only its
## prefix. Upstream's `make check` compares against a separately
## installed md5deep and waits on the terminal, so, as in nixpkgs and
## Debian, no test target runs. Spack has no package for hashdeep.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HashdeepVersion* = "4.4"
  HashdeepSourceTag* = "release-" & HashdeepVersion
  HashdeepSourceUrl* =
    "https://deb.debian.org/debian/pool/main/h/hashdeep/hashdeep_" &
      HashdeepVersion & ".orig.tar.gz"
  HashdeepSourceHash* =
    "dbda8ab42a9c788d4566adcae980d022d8c3d52ee732f1cbfa126c551c8fcc46"
  HashdeepSourceRepository* = "https://github.com/jessek/hashdeep"
  HashdeepPatches* = [
    "patches/fix-cpp-defect-report-1512.patch",
    "patches/string-literal-spacing.patch",
  ]
  HashdeepPatchStamp* = "src/.repro-patches-applied"
  HashdeepCommands* = [
    "hashdeep",
    "md5deep",
    "sha1deep",
    "sha256deep",
    "tigerdeep",
    "whirlpooldeep",
  ]
  HashdeepNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "autoconf",
    "automake",
    "m4",
    "git",
  ]

func hashdeepSourcePatches*(): seq[string] =
  ## Apply the patches in order to the fetched tree, once. `git apply` runs
  ## from the tree with repository discovery stopped there, so the checkout
  ## that holds this recipe never decides how the patch paths resolve.
  var apply = ""
  for patch in HashdeepPatches:
    if apply.len > 0:
      apply.add(" && ")
    apply.add("git apply -p1 --whitespace=nowarn ../" & patch)
  @[
    "[ -e " & HashdeepPatchStamp & " ] || (cd src && " &
      "export GIT_CEILING_DIRECTORIES=\"$(dirname \"$PWD\")\" " &
      "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null && " & apply &
      " && : > ../" & HashdeepPatchStamp & ")",
  ]

package hashdeepSource:
  versions:
    "4.4":
      sourceRevision = HashdeepSourceTag
      sourceUrl = HashdeepSourceUrl
      sourceRepository = HashdeepSourceRepository

  fetch:
    url: HashdeepSourceUrl
    sha256: HashdeepSourceHash
    # The tarball wraps its tree in one `hashdeep-release-4.4/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The C and C++ compilers.
    "gcc >=11"
    ## `autoreconf -fi` generates `configure` and the Makefiles.
    "autoconf"
    "automake"
    "m4"
    ## `git apply` applies the two patches.
    "git"

  config:
    discard

  executable hashdeep:
    discard

  executable md5deep:
    discard

  executable sha1deep:
    discard

  executable sha256deep:
    discard

  executable tigerdeep:
    discard

  executable whirlpooldeep:
    discard

  build:
    setCurrentOwningPackageOverride("hashdeepSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        patchHardcodedFile = true,
        srcPatches = hashdeepSourcePatches())
      for command in HashdeepCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
