## Checks shared by the contract tests of the recipes that build with
## `npm_tree_package` (`npm_tree_package.nim` beside this file).
##
## Each such recipe commits two files: `npm-build-closure.package-lock.json`,
## the lock its build installs, and `npm-build-closure.manifest`, the archives
## the build may install from. The build runs `npm ci --omit=dev` offline, so
## the two have to agree exactly: a production member of the lock with no
## manifest entry fails the build with `ENOTCACHED`, and a manifest entry the
## lock does not install is an archive downloaded for nothing. These procs
## read both files back and hold them to that, and read the recipe's emitted
## build and install edges back for the shape the helper promises.

import std/[json, os, sets, strutils]

import repro_project_dsl

import ./npm_tree_package

type
  ClosureManifestEntry* = object
    ## One `<path> <sha256> <url>` line of a closure manifest.
    path*: string
    sha256*: string
    url*: string

proc parseClosureManifest*(path: string): seq[ClosureManifestEntry] =
  ## Every entry of the manifest at `path`; comment and blank lines skipped.
  ## A line that is not three fields raises, naming it.
  for raw in readFile(path).splitLines():
    let line = raw.strip()
    if line.len == 0 or line.startsWith("#"):
      continue
    let fields = line.splitWhitespace()
    if fields.len != 3:
      raise newException(ValueError, path & ": not a three-field entry: " &
        line)
    result.add(ClosureManifestEntry(path: fields[0], sha256: fields[1],
      url: fields[2]))

proc readLock*(path: string): JsonNode =
  parseJson(readFile(path))

proc productionKeys*(lock: JsonNode): seq[string] =
  ## The lock's `packages` keys whose archives `npm ci --omit=dev` installs:
  ## every entry under `node_modules/` but those npm marks `dev` and links
  ## (which have no archive; `linkEntries` lists them).
  for key, entry in lock["packages"].pairs:
    if not key.startsWith("node_modules/"):
      continue
    if entry{"dev"}.getBool(false) or entry{"link"}.getBool(false):
      continue
    result.add(key)

proc linkEntries*(lock: JsonNode): seq[(string, string)] =
  ## Every link of the lock, as `(key, resolved)`. A link to the project
  ## itself has an empty `resolved`.
  for key, entry in lock["packages"].pairs:
    if entry{"link"}.getBool(false):
      result.add((key, entry{"resolved"}.getStr("?")))

proc linkTargetIsDevelopmentOnly*(lock: JsonNode; resolved: string): bool =
  ## The link target `resolved` is a workspace the lock marks `dev`: the
  ## production install never needs it, and the build's link pruning removes
  ## the dangling link npm may still create for it.
  let target = lock["packages"]{resolved}
  not target.isNil and target{"dev"}.getBool(false)

proc lockRootIs*(lock: JsonNode; name, version: string): bool =
  ## The lock's own project is the release the recipe pins.
  let root = lock["packages"][""]
  lock["lockfileVersion"].getInt() == 3 and
    root{"name"}.getStr() == name and root{"version"}.getStr() == version

proc admitted(entry: JsonNode; field, value: string): bool =
  ## npm's check of one `os`/`cpu`/`libc` list: a `!`-prefixed value
  ## excludes, and any positive value makes the list an allow-list.
  if not entry.hasKey(field):
    return true
  var anyPositive = false
  for item in entry[field]:
    let v = item.getStr()
    if v.startsWith("!"):
      if v[1 .. ^1] == value:
        return false
    else:
      anyPositive = true
      if v == value:
        return true
  not anyPositive

proc installedKeys*(lock: JsonNode; os, cpu, libc: string): seq[string] =
  ## The lock's `packages` keys whose archives a full `npm ci` (development
  ## dependencies included) installs on the given npm platform: every entry
  ## under `node_modules/` but links, and those whose `os`, `cpu` or `libc`
  ## constraint excludes the platform.
  for key, entry in lock["packages"].pairs:
    if not key.startsWith("node_modules/") or entry{"link"}.getBool(false):
      continue
    if entry.admitted("os", os) and entry.admitted("cpu", cpu) and
        entry.admitted("libc", libc):
      result.add(key)

proc manifestMatches*(manifest: seq[ClosureManifestEntry]; lock: JsonNode;
                      expected: seq[string]): seq[string] =
  ## Every disagreement between the manifest and the `expected` members of
  ## the lock, as readable lines; empty when they agree. Each expected
  ## member has exactly one entry, at its lock position and `resolved` URL,
  ## with a 64-hex sha256, and the manifest names nothing else.
  let production = expected
  var wanted = initHashSet[string]()
  for key in production:
    wanted.incl(key)
  var seen = initHashSet[string]()
  for entry in manifest:
    if entry.path in seen:
      result.add("listed twice: " & entry.path)
    seen.incl(entry.path)
    if entry.path notin wanted:
      result.add("not an expected member of the lock: " & entry.path)
      continue
    let resolved = lock["packages"][entry.path]{"resolved"}.getStr()
    if entry.url != resolved:
      result.add(entry.path & ": manifest URL " & entry.url &
        " is not the lock's " & resolved)
    if entry.sha256.len != 64 or
        not entry.sha256.allCharsInSet({'0' .. '9', 'a' .. 'f'}):
      result.add(entry.path & ": not a sha256: " & entry.sha256)
  for key in production:
    if key notin seen:
      result.add("member missing from the manifest: " & key)

proc manifestMatchesLock*(manifest: seq[ClosureManifestEntry];
                          lock: JsonNode): seq[string] =
  ## `manifestMatches` for the lock's production members: the closure of
  ## `npm ci --omit=dev`.
  manifestMatches(manifest, lock, productionKeys(lock))

proc productionMembersNeedingMoreThanFiles*(lock: JsonNode): seq[string] =
  ## Production members the offline, script-free install could not serve:
  ## one that declares an install script (the build passes
  ## `--ignore-scripts`), builds a native addon, is constrained to an
  ## OS, CPU or libc, or is not a registry archive. Empty for a closure of
  ## plain JavaScript. (Links are not members; see `linkEntries`.)
  for key in productionKeys(lock):
    let entry = lock["packages"][key]
    if entry{"hasInstallScript"}.getBool(false):
      result.add(key & ": declares an install script")
    if entry{"gypfile"}.getBool(false):
      result.add(key & ": builds a native addon")
    for field in ["os", "cpu", "libc"]:
      if entry.hasKey(field):
        result.add(key & ": constrained by `" & field & "`")
    if entry{"inBundle"}.getBool(false):
      result.add(key & ": not an archive of its own")
    elif not entry{"resolved"}.getStr().startsWith(
        "https://registry.npmjs.org/"):
      result.add(key & ": not a registry archive: " &
        entry{"resolved"}.getStr())

proc shellScriptOf*(action: BuildActionDef): string =
  ## The `sh -c` program of an inline exec action.
  for arg in action.call.arguments:
    if arg.name == "argv":
      let argv = arg.encodedValue.split('\x1f')
      doAssert argv.len == 3 and argv[0] == "sh" and argv[1] == "-c",
        "not an `sh -c` action: " & action.id
      return argv[2]
  raise newException(ValueError, "no argv on action " & action.id)

proc actionById*(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "no action with id " & id)

proc treeBuildScript*(packageName: string): string =
  shellScriptOf(actionById(npmTreeBuildActionId(packageName)))

proc treeInstallScript*(packageName: string): string =
  shellScriptOf(actionById(npmTreeInstallActionId(packageName)))

proc undeclaredBuildTools*(packageName: string): seq[string] =
  ## The commands the build program runs that its action does not declare as
  ## tools; a path-provisioned build finds only declared tools on `PATH`.
  let action = actionById(npmTreeBuildActionId(packageName))
  for tool in ["sh", "npm", "node", "mkdir", "cp", "rm"]:
    if tool notin action.toolIdentityRefs:
      result.add(tool)

proc launcherLine*(libName, script: string): string =
  ## The line of a POSIX launcher that runs `script` of the package
  ## installed at `usr/lib/node_modules/<libName>`.
  "exec node \"$d/../lib/node_modules/" & libName & "/" & script &
    "\" \"$@\""

proc recipeFile*(testFile, name: string): string =
  ## A file beside the recipe whose test is `testFile`.
  testFile.parentDir / name
