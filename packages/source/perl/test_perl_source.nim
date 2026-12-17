import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "perlSource from-source recipe smoke test":
  test "runtime wrapper carries its private library and module roots":
    let actions = registeredShellActions("perlSource")
    check actions.len >= 2
    check actions[^2].command.contains("perl.real")
    check actions[^2].command.contains("LD_LIBRARY_PATH")
    check actions[^2].command.contains("PERL5LIB")

  test "build validates core module loading through the wrapper":
    let actions = registeredShellActions("perlSource")
    check actions.len >= 1
    check actions[^1].command.contains("-Mstrict")
    check actions[^1].command.contains("source-perl-ok")

  test "Configure searches only the build compiler's library directories":
    let actions = registeredShellActions("perlSource")
    check actions.len >= 1
    let configure = actions[0].command
    check configure.contains("./Configure")
    check configure.contains("gcc -print-search-dirs")
    check configure.contains("-Dplibpth=\"$libdirs\"")
    check configure.contains("-Dlibpth=\"$libdirs\"")
    # Configure ignores an empty -D symbol=; only -U symbol= empties it.
    check configure.contains("-Uloclibpth= ")
    check configure.endsWith("-Ulocincpth=")
    check not configure.contains("-Dloclibpth=")
    check not configure.contains("-Dlocincpth=")
