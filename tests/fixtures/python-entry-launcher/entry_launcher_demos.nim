## Demo packages for packages/source/test_python_entry_launcher.nim, not
## catalog packages: one upstream entry script installed with the standard
## launcher, once for a tool that runs hooks, once with a module directory
## of its own, and once as upstream's `make install` installs it.

import repro_project_dsl

import "../../../packages/source/python_entry_launcher"

package entryLauncherDemoSource:
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable demo:
    build:
      shell installPythonEntry("$extracted/demo", "demo")

  runtimeDeps:
    "python3 >=3.11"

package entryHooksDemoSource:
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable hookedDemo:
    build:
      shell installPythonEntry("$extracted/demo", "demo", hooks = true)

  runtimeDeps:
    "python3 >=3.11"

package entryModulesDemoSource:
  ## A script that imports modules installed in `share/demo`.
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable modulesDemo:
    build:
      shell installPythonEntry("$extracted/demo", "demo",
        modules = ["share/demo"])

  runtimeDeps:
    "python3 >=3.11"

package entryAsUpstreamDemoSource:
  ## The same script installed as upstream's `make install` installs it.
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable upstreamDemo:
    build:
      shell "mkdir -p $out/bin && cp $extracted/demo $out/bin/demo && chmod 755 $out/bin/demo"

  runtimeDeps:
    "python3 >=3.11"
