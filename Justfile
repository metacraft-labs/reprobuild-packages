check:
  pwsh -NoProfile -File scripts/check-catalog.ps1

# Which workspace repositories use this catalog, whether each declares how its
# CI reaches it, and which import a moved package's stdlib module directly.
# Run after moving a package here from reprobuild's stdlib; `--also <checkout>`
# adds a repository outside the workspace.
audit-consumers *args:
  python3 scripts/audit_catalog_consumers.py {{args}}

fingerprints:
  nim c -r --nimcache:build/nimcache-interface-fingerprints tools/package_interface_fingerprints.nim

# Check built package outputs for files outside their tree
# (default: this checkout's .repro/build/from-source-custom/* and
# .repro/output).
check-package-output *outputs:
  python3 scripts/check_package_output.py {{outputs}}

check-package selector:
  nim check "packages/source/{{selector}}/repro.nim"

# Run every `test_*.nim` beside a source recipe
test-package selector:
  #!/usr/bin/env bash
  # Each test is a standalone `std/unittest` binary. They are built into
  # `build/` (gitignored) so the recipe directory stays clean, with the
  # defines repro.nim's source-test collection passes.
  set -euo pipefail
  shopt -s nullglob
  found=0
  for t in "packages/source/{{selector}}"/test_*.nim; do
    found=1
    name="$(basename "${t%.nim}")"
    echo "== $t"
    nim c -r --hints:off --warnings:off -d:reproProviderMode \
      --out:"$PWD/build/test-bin/$name" \
      --nimcache:"$PWD/build/nimcache-$name" \
      "$t"
  done
  if [ "$found" -eq 0 ]; then
    echo "no tests beside packages/source/{{selector}}" >&2
    exit 1
  fi

# The platform coverage report for the dev-environment tool tier: for each
# package and each platform, what this catalog can do -- and for each gap,
# whether upstream ships nothing there or nobody has pinned what it does.
#
# `just coverage` prints the org-mode table; `just coverage-check` is the
# gate, and fails when a cell is realized by nothing and explained by
# nothing in tools/platform-coverage.tsv.
coverage *args:
  nim c -r --hints:off --warnings:off \
    --out:"$PWD/build/dev-env-platform-coverage" \
    --nimcache:"$PWD/build/nimcache-platform-coverage" \
    tools/dev_env_platform_coverage.nim {{args}}

coverage-check:
  just coverage --check

# Which everyday desktop applications (tools/everyday-reference.tsv: the
# installer's activities and the most-installed user-facing projects of
# Debian, Flathub, Homebrew and Arch) this catalog realizes on Linux x86_64,
# and how: from source, by archive, only via Nix or a macOS bundle, by name
# only, or not at all. A report, not a gate.
everyday-coverage *args:
  nim c -r --hints:off --warnings:off \
    --out:"$PWD/build/everyday-coverage" \
    --nimcache:"$PWD/build/nimcache-everyday-coverage" \
    tools/everyday_coverage.nim {{args}}

# Install the macOS application definitions for real -- download, verify
# (bundle id, version, signature, Developer ID team, notarization), place in a
# SCRATCH ~/Applications, roll back -- with the engine's apply pipeline linked
# in. Downloads every artifact named (all twenty-four realizable applications
# by default, about 4 GB; OpenWebStart's installer is RUN, confined by
# sandbox-exec). macOS only; run it when a definition is added or bumped.
verify-macos-apps *names:
  nim c -r --hints:off --warnings:off \
    --out:"$PWD/build/verify-macos-apps" \
    --nimcache:"$PWD/build/nimcache-verify-macos-apps" \
    tools/verify_macos_apps.nim {{names}}
