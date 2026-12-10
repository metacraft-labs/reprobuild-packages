## How much of an everyday desktop this catalog can put on a Linux x86_64
## machine, and by which route.
##
## `everyday-reference.tsv` beside this file lists the applications a ReproOS
## desktop is expected to offer: the installer's twelve curated activities,
## plus the most-installed user-facing projects of Debian, Flathub, Homebrew
## and Arch. For each one this report says the strongest thing the catalog
## can do for it on Linux x86_64:
##
##   source        a recipe at `packages/source/<name>/repro.nim` builds it
##                 here. A recipe does not say which hosts it builds on, so
##                 this is a statement about the catalog, not about a build
##                 that was run.
##   archive       a `tarball` realization names Linux x86_64 (or any OS, or
##                 any CPU) and installs something other than a macOS app
##                 bundle.
##   nix-or-macos  the package is realized, but only through the pinned
##                 nixpkgs, through a macOS app bundle, or through an archive
##                 or a Scoop app for another platform.
##   name-only     the catalog declares the package's identity and nothing
##                 realizes it: a profile naming it is satisfied from the
##                 host's PATH or reported missing.
##   absent        the catalog does not know the name at all.
##
## A reference row spelled `a|b` is one application offered in either form
## (the installer's `dolphin/nautilus`); it is classified by whichever
## alternative the catalog realizes best.
##
## This is a coverage report, not a gate: it exits 0 whatever it finds, and
## it fails only when its inputs cannot be read.
##
## ## The catalog it reads
##
## Every interface module under `packages/interfaces/`, every package module
## of reprobuild's standard library (`repro_dsl_stdlib/packages/`, from
## `$REPROBUILD_SRC` or `../reprobuild`, as `config.nims` finds it), and the
## directories under `packages/source/`. The modules are imported, as
## `dev_env_platform_coverage.nim` imports its tools, and read back through
## `registeredPackages()`; but because this report is about the whole
## catalog rather than a fixed list, the imports are generated from the
## directory listings at compile time. Standard-library modules that are only
## a `{.error.}` stub for a package that moved here are skipped: the package
## they name is read from its interface instead.
##
## The imports happen only when this file is the main module, so a test can
## import the classification code with a fixture catalog of its own.
##
## ## Usage
##
##   just everyday-coverage                     # org table and summaries
##   just everyday-coverage --format=tsv        # one row per package
##   just everyday-coverage --reference=<file>  # another reference list

import std/[algorithm, macros, os, sequtils, sets, strformat, strutils, tables]

import repro_project_dsl

type
  Realization* = enum
    ## Strongest first: an `a|b` row takes the lowest of its alternatives.
    rzSource = "source"
    rzArchive = "archive"
    rzNixOrMacos = "nix-or-macos"
    rzNameOnly = "name-only"
    rzAbsent = "absent"

  CatalogFacts* = object
    ## What the catalog offers, by package name. A name can be registered by
    ## more than one module; every registration is kept and the strongest
    ## realization among them wins.
    declared*: Table[string, seq[PackageDef]]
    sourceRecipes*: HashSet[string]

  ReferenceRow* = object
    package*: string            ## As written, `a|b` included.
    alternatives*: seq[string]
    categories*: seq[string]
    sources*: seq[string]

  Finding* = object
    row*: ReferenceRow
    realization*: Realization
    matched*: string            ## The alternative that decided it.
    detail*: string             ## How, in a few words.

const
  ReferenceFile* = "everyday-reference.tsv"
  TargetCpu* = "x86_64"
  TargetOs* = "linux"

proc referenceHeader*(): string =
  ## The TSV's required header. Built rather than spelled as a literal so the
  ## tabs cannot be mistaken for spaces in a diff.
  "# package\tcategory\tsources"

proc splitList(text: string): seq[string] =
  for item in text.split(','):
    let trimmed = item.strip()
    if trimmed.len > 0:
      result.add(trimmed)

proc parseReference*(text: string): seq[ReferenceRow] =
  var sawHeader = false
  var seen = initHashSet[string]()
  for rawLine in text.splitLines():
    let line = rawLine.strip(leading = false)
    if line.len == 0:
      continue
    if line.startsWith("#"):
      if line == referenceHeader():
        sawHeader = true
      continue
    let fields = line.split('\t')
    if fields.len != 3:
      raise newException(ValueError, ReferenceFile &
        ": expected 3 tab-separated fields, got " & $fields.len & ": " & line)
    var row = ReferenceRow(package: fields[0].strip(),
      categories: splitList(fields[1]), sources: splitList(fields[2]))
    for alternative in row.package.split('|'):
      let name = alternative.strip()
      if name.len == 0:
        raise newException(ValueError, ReferenceFile &
          ": empty alternative in `" & row.package & "`")
      row.alternatives.add(name)
    if row.categories.len == 0 or row.sources.len == 0:
      raise newException(ValueError, ReferenceFile &
        ": a row needs a category and a source: " & line)
    for name in row.alternatives:
      # One name in two rows would be counted twice and could be classified
      # under two categories with nothing saying they are the same project.
      if name in seen:
        raise newException(ValueError, ReferenceFile & ": `" & name &
          "` appears in more than one row")
      seen.incl(name)
    result.add(row)
  if not sawHeader:
    raise newException(ValueError, ReferenceFile &
      ": missing the required header line")

proc collectFacts*(packages: openArray[PackageDef];
                   sourceRoot: string): CatalogFacts =
  ## `sourceRoot` is a `packages/source` directory: each subdirectory with a
  ## `repro.nim` is a source recipe for the package its name selects.
  for pkg in packages:
    result.declared.mgetOrPut(pkg.packageName, @[]).add(pkg)
  if dirExists(sourceRoot):
    for kind, path in walkDir(sourceRoot):
      if kind in {pcDir, pcLinkToDir} and fileExists(path / "repro.nim"):
        result.sourceRecipes.incl(path.lastPathPart)

proc matchesTarget(slice: TarballProvisioningDef): bool =
  (slice.os.len == 0 or slice.os in [TargetOs, "any"]) and
    (slice.cpu.len == 0 or slice.cpu in [TargetCpu, "any"])

proc realizationOf(pkg: PackageDef): (Realization, string) =
  for slice in pkg.tarballProvisioning:
    if matchesTarget(slice) and slice.detail.installMethod != "app-bundle":
      return (rzArchive, "tarball " &
        (if slice.packageId.len > 0: slice.packageId else: slice.url))
  if pkg.nixProvisioning.len > 0:
    return (rzNixOrMacos, "nixpkgs " & pkg.nixProvisioning[0].selector)
  for slice in pkg.tarballProvisioning:
    if slice.detail.installMethod == "app-bundle":
      return (rzNixOrMacos, "macOS app bundle " & slice.detail.appBundle)
  for slice in pkg.tarballProvisioning:
    return (rzNixOrMacos, "tarball for " & slice.os & "-" & slice.cpu)
  if pkg.scoopProvisioning.len > 0:
    return (rzNixOrMacos, "scoop " & pkg.scoopProvisioning[0].app)
  (rzNameOnly, "declared, nothing realizes it")

proc classifyName*(facts: CatalogFacts; name: string): (Realization, string) =
  if name in facts.sourceRecipes:
    return (rzSource, "packages/source/" & name)
  result = (rzAbsent, "")
  for pkg in facts.declared.getOrDefault(name, @[]):
    let candidate = realizationOf(pkg)
    if candidate[0] < result[0]:
      result = candidate

proc classify*(facts: CatalogFacts; row: ReferenceRow): Finding =
  result = Finding(row: row, realization: rzAbsent,
    matched: row.alternatives[0])
  for name in row.alternatives:
    let (realization, detail) = classifyName(facts, name)
    if realization < result.realization:
      result.realization = realization
      result.matched = name
      result.detail = detail

proc classifyAll*(facts: CatalogFacts;
                  rows: openArray[ReferenceRow]): seq[Finding] =
  for row in rows:
    result.add(classify(facts, row))

type Counts* = array[Realization, int]

proc countBy*(findings: openArray[Finding];
              key: proc (f: Finding): seq[string]): OrderedTable[string, Counts] =
  ## Counts per group; a row in two groups (`thunderbird` is in two installer
  ## activities) counts once in each.
  for finding in findings:
    for group in key(finding):
      var counts = result.getOrDefault(group)
      inc counts[finding.realization]
      result[group] = counts

proc byCategory*(f: Finding): seq[string] = f.row.categories
proc bySource*(f: Finding): seq[string] = f.row.sources

proc renderSummary(title: string;
                   groups: OrderedTable[string, Counts]): string =
  var names = toSeq(groups.keys)
  names.sort()
  var width = title.len
  for name in names:
    width = max(width, name.len)
  result.add("| " & title.alignLeft(width))
  for realization in Realization:
    result.add(" | " & $realization)
  result.add(" | total |\n|-" & repeat('-', width))
  for realization in Realization:
    result.add("-+-" & repeat('-', len($realization)))
  result.add("-+-------|\n")
  for name in names:
    let counts = groups[name]
    var rowTotal = 0
    result.add("| " & name.alignLeft(width))
    for realization in Realization:
      result.add(" | " & ($counts[realization]).align(len($realization)))
      rowTotal += counts[realization]
    result.add(" | " & ($rowTotal).align(5) & " |\n")

proc renderOrg*(findings: openArray[Finding]): string =
  var packageWidth = len("package")
  var categoryWidth = len("category")
  for f in findings:
    packageWidth = max(packageWidth, f.row.package.len)
    categoryWidth = max(categoryWidth, f.row.categories.join(",").len)
  let realizationWidth = len("nix-or-macos")
  result.add("| " & "package".alignLeft(packageWidth) & " | " &
    "category".alignLeft(categoryWidth) & " | " &
    "realized".alignLeft(realizationWidth) & " | via |\n")
  result.add("|-" & repeat('-', packageWidth) & "-+-" &
    repeat('-', categoryWidth) & "-+-" & repeat('-', realizationWidth) &
    "-+-----|\n")
  for f in findings:
    var via = f.detail
    if f.matched != f.row.package and f.realization != rzAbsent:
      via = f.matched & ": " & via
    result.add("| " & f.row.package.alignLeft(packageWidth) & " | " &
      f.row.categories.join(",").alignLeft(categoryWidth) & " | " &
      ($f.realization).alignLeft(realizationWidth) & " | " & via & " |\n")

  var overall: Counts
  for f in findings:
    inc overall[f.realization]
  result.add(&"\n{findings.len} packages on {TargetOs}-{TargetCpu}: ")
  var parts: seq[string] = @[]
  for realization in Realization:
    parts.add($overall[realization] & " " & $realization)
  result.add(parts.join(", ") & "\n")
  result.add("\nBy category:\n\n")
  result.add(renderSummary("category", countBy(findings, byCategory)))
  result.add("\nBy source:\n\n")
  result.add(renderSummary("source", countBy(findings, bySource)))

proc renderTsv*(findings: openArray[Finding]): string =
  result.add("package\tcategory\tsources\trealized\tmatched\tvia\n")
  for f in findings:
    result.add(f.row.package & "\t" & f.row.categories.join(",") & "\t" &
      f.row.sources.join(",") & "\t" & $f.realization & "\t" &
      (if f.realization == rzAbsent: "" else: f.matched) & "\t" &
      f.detail & "\n")

macro importCatalog() =
  ## One `import ... as` per catalog module, from the directory listings.
  ## Paths are absolute because generated imports do not resolve relative to
  ## this file.
  let repo = currentSourcePath().parentDir.parentDir
  let configured = getEnv("REPROBUILD_SRC")
  let reprobuild =
    if configured.len == 0: repo.parentDir / "reprobuild"
    elif configured.isAbsolute: configured
    else: repo / configured
  let interfaces = repo / "packages" / "interfaces"
  let stdlib = reprobuild / "libs" / "repro_dsl_stdlib" / "src" /
    "repro_dsl_stdlib" / "packages"
  var source = ""
  var index = 0
  let interfaceList = staticExec("cd " & quoteShell(interfaces) &
    " && ls -1 */repro.nim")
  for line in interfaceList.splitLines():
    if line.endsWith("/repro.nim"):
      source.add("import \"" & interfaces / line[0 ..< ^len(".nim")] &
        "\" as everydayCatalog" & $index & "\n")
      inc index
  if index == 0:
    error("no interface modules under " & interfaces)
  let interfaceCount = index
  # `grep -L` keeps the modules that are not a moved-package error stub.
  let stdlibList = staticExec("cd " & quoteShell(stdlib) &
    " && find . -name '*.nim' | LC_ALL=C sort | xargs grep -L '{.error'")
  for line in stdlibList.splitLines():
    if line.startsWith("./") and line.endsWith(".nim"):
      source.add("import \"" & stdlib / line[2 ..< ^len(".nim")] &
        "\" as everydayCatalog" & $index & "\n")
      inc index
  if index == interfaceCount:
    error("no standard-library package modules under " & stdlib &
      "; set REPROBUILD_SRC to a reprobuild checkout")
  result = parseStmt(source)

when isMainModule:
  importCatalog()

  var format = "org"
  var referencePath = currentSourcePath.parentDir / ReferenceFile
  for i in 1 .. paramCount():
    let arg = paramStr(i)
    if arg.startsWith("--format="):
      format = arg["--format=".len .. ^1]
    elif arg.startsWith("--reference="):
      referencePath = arg["--reference=".len .. ^1]
    else:
      quit("unknown argument: " & arg & "\nusage: everyday_coverage " &
        "[--format=org|tsv] [--reference=<file>]", 2)

  let facts = collectFacts(registeredPackages(),
    currentSourcePath.parentDir.parentDir / "packages" / "source")
  let findings = classifyAll(facts, parseReference(readFile(referencePath)))
  case format
  of "org": stdout.write(renderOrg(findings))
  of "tsv": stdout.write(renderTsv(findings))
  else: quit("unknown --format: " & format, 2)
