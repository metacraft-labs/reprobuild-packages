## Fixture for `scripts/test_check_catalog.py`, not a catalog package.
##
## Every launcher here keeps the working directory off `sys.path`: `-P`
## (alone or among other flags), `-I`, or `PYTHONSAFEPATH` set for the
## interpreter. The build step's own `python3 -c` and `python3 -m` are not
## launchers: they run once, from the build's own directories. The catalog
## lint must accept the recipe.

import std/os

import repro_project_dsl

func demoLauncher(module: string): string =
  "#!/bin/sh\n" &
    "DEMO_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/demo\" && pwd)\n" &
    "PYTHONPATH=\"$DEMO_ROOT${PYTHONPATH:+:$PYTHONPATH}\"\n" &
    "export PYTHONPATH\n" &
    "exec python3 -sP -m " & module & " \"$@\"\n"

package safeLaunchersSource:
  versions:
    "1.0.0":
      sourceRevision = "1.0.0"

  nativeBuildDeps:
    "python3 >=3.11"
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable demo:
    build:
      shell "mkdir -p $out/bin $out/share/demo && cp -a $extracted/demo $out/share/demo/"
      # Build steps, not launchers.
      shell "cd $extracted && python3 -c 'import demo'"
      shell "python3 -m zipfile -l $extracted/demo.zip"
      shell "printf '#!/bin/sh\\nprefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\\n" &
        "PYTHONPATH=\"$prefix/share/demo${PYTHONPATH:+:$PYTHONPATH}\" " &
        "exec python3 -P -s -c \"import sys, demo.cli; sys.exit(demo.cli.main())\" \"$@\"\\n' > $out/bin/demo"
      shell "printf '%s' " & quoteShell(demoLauncher("demo")) & " > $out/bin/demo-module"
      shell "printf '#!/bin/sh\\nexec python3 -I -m demo \"$@\"\\n' > $out/bin/demo-isolated"
      shell "printf '#!/bin/sh\\nPYTHONSAFEPATH=1 exec python3 -m demo \"$@\"\\n' > $out/bin/demo-env"
      shell "printf '#!/bin/sh\\nexport PYTHONSAFEPATH=1\\nexec python3 -c \"import demo\" \"$@\"\\n' > $out/bin/demo-exported"
      # A script path puts the script's own directory first, not the
      # working directory.
      shell "printf '#!/bin/sh\\nexec python3 \"$(dirname -- \"$0\")/../share/demo/main.py\" \"$@\"\\n' > $out/bin/demo-script"
      shell "chmod +x $out/bin/demo $out/bin/demo-module $out/bin/demo-isolated " &
        "$out/bin/demo-env $out/bin/demo-exported $out/bin/demo-script"

  runtimeDeps:
    "python3 >=3.11"
