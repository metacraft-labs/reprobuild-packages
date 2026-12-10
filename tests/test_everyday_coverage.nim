## The everyday coverage report's classification, against a tiny catalog.
##
## `fixtures/everyday-coverage/catalog.nim` declares one package per route
## the report distinguishes; this test gives one of them a source recipe
## directory and checks that each name lands in its own class, that an
## `a|b` row takes its better-realized alternative, and that the reference
## file's shape is enforced. The real catalog is not imported: the tool
## imports it only when it is the main module.

import std/[os, strutils, tables, unittest]

import ../tools/everyday_coverage as coverage
import "fixtures/everyday-coverage/catalog" as fixtureCatalog
import repro_project_dsl

const Header = "# package\tcategory\tsources"

proc fixtureFacts(): coverage.CatalogFacts =
  let sourceRoot = getTempDir() / ("everyday-coverage-fixture-" &
    $getCurrentProcessId())
  createDir(sourceRoot / "fixture-built")
  writeFile(sourceRoot / "fixture-built" / "repro.nim", "")
  # A directory without a recipe is not a source realization.
  createDir(sourceRoot / "fixture-named")
  try:
    result = coverage.collectFacts(registeredPackages(), sourceRoot)
  finally:
    removeDir(sourceRoot)

proc classOf(facts: coverage.CatalogFacts; package: string): coverage.Realization =
  let rows = coverage.parseReference(Header & "\n" & package &
    "\tfixture\tinstaller\n")
  coverage.classify(facts, rows[0]).realization

suite "classification against the fixture catalog":
  let facts = fixtureFacts()

  test "the fixture catalog is the only catalog":
    check registeredPackages().len == 6

  test "a source recipe realizes from source, ahead of an archive":
    check classOf(facts, "fixture-built") == coverage.rzSource

  test "a Linux x86_64 tarball realizes by archive":
    check classOf(facts, "fixture-archive") == coverage.rzArchive

  test "a Nix-only package is nix-or-macos":
    check classOf(facts, "fixture-nix") == coverage.rzNixOrMacos

  test "a macOS app bundle is nix-or-macos":
    check classOf(facts, "fixture-macos") == coverage.rzNixOrMacos

  test "another platform's archive is nix-or-macos, not archive":
    check classOf(facts, "fixture-windows") == coverage.rzNixOrMacos

  test "a declared package nothing realizes is name-only":
    check classOf(facts, "fixture-named") == coverage.rzNameOnly

  test "an unknown name is absent":
    check classOf(facts, "fixture-missing") == coverage.rzAbsent

  test "an alternative row takes its better-realized alternative":
    let rows = coverage.parseReference(Header & "\n" &
      "fixture-named|fixture-archive|fixture-missing\tfixture\tinstaller\n")
    let finding = coverage.classify(facts, rows[0])
    check finding.realization == coverage.rzArchive
    check finding.matched == "fixture-archive"

  test "the summary counts each class once per category and source":
    let rows = coverage.parseReference(Header & "\n" &
      "fixture-built\ta\tinstaller\n" &
      "fixture-archive\ta,b\tinstaller,flathub\n" &
      "fixture-nix\tb\tflathub\n" &
      "fixture-named\tb\tflathub\n" &
      "fixture-missing\tb\tflathub\n")
    let findings = coverage.classifyAll(facts, rows)
    let perCategory = coverage.countBy(findings, coverage.byCategory)
    check perCategory["a"][coverage.rzSource] == 1
    check perCategory["a"][coverage.rzArchive] == 1
    check perCategory["b"][coverage.rzArchive] == 1
    check perCategory["b"][coverage.rzNixOrMacos] == 1
    check perCategory["b"][coverage.rzNameOnly] == 1
    check perCategory["b"][coverage.rzAbsent] == 1
    let perSource = coverage.countBy(findings, coverage.bySource)
    check perSource["installer"][coverage.rzSource] == 1
    check perSource["flathub"][coverage.rzAbsent] == 1
    let report = coverage.renderOrg(findings)
    check "5 packages on linux-x86_64: 1 source, 1 archive, 1 nix-or-macos, " &
      "1 name-only, 1 absent" in report

suite "the reference file":
  test "the header is required":
    expect ValueError:
      discard coverage.parseReference("firefox\tdaily\tinstaller\n")

  test "a row needs three fields":
    expect ValueError:
      discard coverage.parseReference(Header & "\nfirefox\tdaily\n")

  test "a name may appear in one row only":
    expect ValueError:
      discard coverage.parseReference(Header & "\n" &
        "firefox\tdaily\tinstaller\n" & "chromium|firefox\tweb\tflathub\n")

  test "the shipped reference parses and lists the installer's 81 apps":
    let rows = coverage.parseReference(readFile(currentSourcePath.parentDir /
      ".." / "tools" / "everyday-reference.tsv"))
    var installer = 0
    for row in rows:
      if "installer" in row.sources:
        inc installer
    check installer == 81
