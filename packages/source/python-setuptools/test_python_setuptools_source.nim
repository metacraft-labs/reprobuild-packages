## Build-step tests for the setuptools source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "pythonSetuptoolsSource source recipe":
  test "copies the module trees together with their entry-point metadata":
    resetDslPortShellStateForPackage("pythonSetuptoolsSource")
    buildPythonSetuptoolsSourcePackage()
    let commands = registeredShellActions("pythonSetuptoolsSource").mapIt(it.command)
    let copy = commands.filterIt(it.startsWith("cp -a "))
    check copy.len == 1
    for tree in ["$extracted/setuptools ", "$extracted/_distutils_hack ",
        "$extracted/pkg_resources ", "$extracted/setuptools.egg-info "]:
      check tree in copy[0]
    check copy[0].endsWith(" $out/share/python-modules/")

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonSetuptoolsSource")
    check artifacts.mapIt(it.artifactName) == @["python-setuptools"]
