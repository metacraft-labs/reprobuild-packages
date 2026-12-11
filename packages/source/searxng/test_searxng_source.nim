## The `searxng` recipe: upstream's tree at the commit infra's nixpkgs
## resolves for high-mem-server (measured, see the recipe header), assembled
## with the three requirements no distribution ships.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "searxng source recipe":
  test "pins the commit infra resolves for high-mem-server":
    let spec = registeredFetchSpec("searxngSource")
    check spec.url == "https://github.com/searxng/searxng/archive/dce3bb69bb45519bde01c610e09e45cd42fd896c.tar.gz"
    check spec.hashHex ==
      "bdf08984b48d9e6fd7e3eecf8a272aad7bd4ba911cee34e39b677c0ea1595154"
    check spec.extractStrip == 1

  test "assembles exactly the requirements Debian trixie lacks":
    # Everything else SearXNG imports comes from the consuming host's
    # `package(apt, ...)` closure; a dependency appearing here that Debian
    # ships would be a second copy shadowing the distribution's.
    let deps = registeredNativeBuildDeps("searxngSource")
    check "python-msgspec" in deps
    check "python-httpx-socks" in deps
    check "python-valkey" in deps
    for dep in deps:
      check not dep.startsWith("python-") or dep in
        ["python-msgspec", "python-httpx-socks", "python-valkey"]
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")

  test "publishes the launcher":
    let artifacts = registeredArtifacts("searxngSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "searxng"
    check artifacts[0].kind == dakExecutable

  test "the launcher keeps the working directory off sys.path":
    # -P on the command line: the host's interpreter cannot be held to
    # 3.11, and an older one refuses the flag but ignores PYTHONSAFEPATH.
    var launcher = ""
    for row in registeredShellActions("searxngSource"):
      if row.command.endsWith("> $out/bin/searxng"):
        launcher = row.command
    check "exec /usr/bin/python3 -P -m searx.webapp \"$@\"" in launcher

  test "the launcher drops empty entries from the caller's PYTHONPATH":
    # Each stands for the working directory, ahead of the standard library;
    # the meson recipe's tests run the same line.
    var launcher = ""
    for row in registeredShellActions("searxngSource"):
      if row.command.endsWith("> $out/bin/searxng"):
        launcher = row.command
    check ("CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%%s\" \"$e\"; done)") in launcher
    check ("PYTHONPATH=\"$PREFIX/lib/python3.13/site-packages" &
      "$CALLER_PYTHONPATH\" exec /usr/bin/python3 -P -m searx.webapp") in launcher
    check "${PYTHONPATH:+" notin launcher
