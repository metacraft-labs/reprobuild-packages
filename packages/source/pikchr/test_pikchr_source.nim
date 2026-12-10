## The `pikchr` from-source recipe.
##
## Pikchr is one C file. What these cases hold the recipe to: the tarball of
## the one tagged release, pinned by check-in rather than by a tag name that
## could move; the single command; and the build that compiles the shipped
## `pikchr.c` instead of letting upstream's `Makefile` regenerate it.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "pikchr source recipe":
  test "pins the 1.0.0 tarball by its check-in":
    let spec = registeredFetchSpec("pikchrSource")
    check spec.url == "https://pikchr.org/home/tarball/" &
      "1adc7177fb048810e6bb5a5a68127f7b2d889acb0d1fd0b456f5c4f3381941d9" &
      "/pikchr-1.0.0.tar.gz"
    check spec.hashHex ==
      "ec36aa8bb29e699d350f19aa2077014484818d09cce533c2890624a9cf73e60f"
    check spec.hashHex == PikchrTarballSha256
    # The tarball's tree sits under `pikchr-1.0.0/`.
    check spec.extractStrip == 1
    # A full check-in id (SHA3-256), not the `version-1.0.0` tag: a tag can
    # be moved, a check-in id cannot.
    check PikchrCheckin.len == 64
    check PikchrSourceArtifact.len == 64

  test "publishes the pikchr command and nothing else":
    let artifacts = registeredArtifacts("pikchrSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "pikchrSource"
    check artifacts[0].artifactName == "pikchr"
    check artifacts[0].kind == dakExecutable

  test "declares make and a C compiler, and no Tcl":
    let deps = registeredAuthoredNativeBuildDeps("pikchrSource")
    check deps == @["make", "gcc >=11"]
    for absent in ["tcl", "lemon", "clang"]:
      for dep in deps:
        check not dep.startsWith(absent)

  test "the appended targets compile the shipped file, not the grammar":
    let lines = PikchrMakefileTargets.splitLines()
    # The command line is upstream's own `pikchr` rule.
    check "\t$(CC) $(CFLAGS) -DPIKCHR_SHELL pikchr.c -o pikchr $(LIBS)" in
      lines
    # Neither target has `pikchr.c` (whose rule runs `lemon`) as a
    # prerequisite: both rule lines end at the colon.
    check "repro_cli:" in lines
    check "repro_install:" in lines
    check ".PHONY: repro_cli repro_install" in lines
    check "\tcp -f pikchr $(DESTDIR)/usr/bin/pikchr" in lines
    check "lemon" notin PikchrMakefileTargets

  test "the version and the tarball agree":
    check PikchrVersion == "1.0.0"
    check PikchrTarballUrl.endsWith("/pikchr-" & PikchrVersion & ".tar.gz")
    check PikchrCheckin in PikchrTarballUrl
