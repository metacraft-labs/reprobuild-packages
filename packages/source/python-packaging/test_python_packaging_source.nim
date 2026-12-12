## The `python-packaging` recipe's module-root command, run from the recipe's own
## steps.

import std/[os, strutils, unittest]

import repro_project_dsl

import ../python_module_fixture
import ../python_module_root_test_fixture
import ./repro

when defined(linux):
  suite "python-packaging module-root command":
    test "prints its own tree through symbolic links, and nothing without one":
      let fixture = newFixtureDir("python-packaging")
      defer: removeFixtureDir(fixture)
      let faults = rootCommandFaults(probePublishedRootCommand(fixture,
        "pythonPackagingSource", "python-packaging", buildPythonPackagingSourcePackage))
      check faults.len == 0
      if faults.len > 0:
        echo faults.join("\n")
