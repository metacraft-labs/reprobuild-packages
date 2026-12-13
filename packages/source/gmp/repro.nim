## Source build for GNU MP, the arbitrary-precision arithmetic library
## used by Nettle's public-key implementation and compiler toolchains.
## Version and source hash match the workspace's pinned nixpkgs GMP.
##
## ## GCC 15 and C23
##
## GCC 15 compiles C as C23 by default, where `void g()` declares a function
## taking no arguments. The `configure` script that GMP 6.3.0 ships tests
## each candidate compiler with "long long reliability test 1", which
## declares `void g(){}` and then calls `g` with six arguments. Under GCC 15
## that test fails for every candidate and configure stops with "could not
## find a working compiler". `GmpC23ConfigurePatch` gives the test program's
## three functions full prototypes with named parameters, the form upstream
## GMP adopted after 6.3.0 (changesets 8e7bb4ae7a18 and d66d66d82dbb), which
## every C standard accepts. It edits `configure` rather than forcing an
## older language
## standard, because a user `CFLAGS` would replace the optimisation flags
## GMP chooses for itself.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

# Rewrites the reliability-test declarations in `./src/configure` and fails
# when the expected text is absent, so a version bump cannot drop the fix
# silently. GMP 6.3.0's configure contains the test twice.
const GmpC23ConfigurePatch* =
  "sed -i" &
  " -e 's/^void g(){}$/void g(int a,t1 const*b,t1 c,t2 d,t1 const*e,int f){}/'" &
  " -e 's/^void h(){}$/void h(void){}/'" &
  " -e 's/^void f(){static const struct/void f(void){static const struct/'" &
  " ./src/configure" &
  " && test \"$(grep -c '^void g(int a,t1 const\\*b,t1 c,t2 d,t1 const\\*e,int f){}$'" &
  " ./src/configure)\" = 2" &
  " && ! grep -q '^void [ghf](){' ./src/configure" &
  " || { echo 'gmp: the C23 configure fix no longer applies' >&2; exit 1; }"

package gmpSource:
  versions:
    "6.3.0":
      sourceRevision = "6.3.0"
      sourceUrl = "https://ftp.gnu.org/gnu/gmp/gmp-6.3.0.tar.bz2"
      sourceRepository = "https://gmplib.org/repo/gmp"

  fetch:
    url: "https://ftp.gnu.org/gnu/gmp/gmp-6.3.0.tar.bz2"
    sha256: "ac28211a7cfb609bae2e2c8d6058d66c8fe96434f740cf6fe2e47b000d1c20cb"
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "cmp"
    "diff"
    "autoconf"
    "automake"
    "libtool"
    "make"
    "gcc >=11"
    ## GMP preprocesses architecture-specific assembly with GNU m4.
    "m4"
    ## `GmpC23ConfigurePatch` edits and checks the shipped configure script.
    "sed"
    "grep"

  config:
    discard

  library libGmp:
    ## libgmp.so provides the integer primitives consumed by Nettle.
    discard

  build:
    setCurrentOwningPackageOverride("gmpSource")
    try:
      let opts = @[
        "--disable-static",
        "--enable-shared",
        "--with-pic",
        "--enable-fat",
        "--build=x86_64-unknown-linux-gnu",
      ]
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts,
        srcPatches = @[GmpC23ConfigurePatch])
      discard pkg.library("libGmp")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## libgmp has no external runtime library beyond libc.
    discard
