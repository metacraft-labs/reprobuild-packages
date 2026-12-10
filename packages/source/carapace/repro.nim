## `carapace` from source: a completion engine for bash, zsh, fish,
## nushell, elvish, PowerShell and others (carapace-sh/carapace-bin).
##
## carapace ships completers for about a thousand commands and bridges to
## other completion frameworks. `carapace _carapace <shell>` prints the
## snippet a shell sources to use them; it is generated from the completers
## compiled into the executable.
##
## ## What the version pins, and where the source comes from
##
## 1.8.6, upstream's newest release tag (`v1.8.6`, commit
## `bfd5302756ca0291dcff7a8cf1bcf5430e5f5e67`, 2026-12-06). The source is a
## `git archive --format=tar` of that commit (no top-level directory, so
## nothing is stripped). Upstream publishes no source archive of its own
## beside its binaries, so the SHA-256 below was computed over an archive
## made for this recipe with git 2.43.0, and git 2.56.1 wrote the same
## bytes. The bytes of a `git archive`
## stream depend on git's tar writer as well as on the tree, so a mismatch
## after a git upgrade is checked against the tree first:
## `git rev-parse v1.8.6^{tree}` is `CarapaceTreeId` whatever git wrote the
## archive.
##
## `go.mod` says `go 1.26.2`, so the recipe asks for Go 1.26.2 or newer: an
## older `go` would try to download a newer toolchain.
##
## ## Why this recipe does not call `go_package`
##
## The command does not compile from the tag as it is. Three
## `//go:generate` lines in `cmd/carapace/main.go` run upstream's own
## generator (`go run ../carapace-generate`), which writes the completer
## table (`cmd/carapace/cmd/completers/`, `completers_release/`), the macro
## table (`pkg/actions/actions_generated.go`) and the condition table
## (`pkg/conditions/conditions_generated.go`). Those files are
## `.gitignore`d, so they are in no tag and in no module archive, and
## `go build ./cmd/carapace` fails without them. Upstream's release
## (`.goreleaser.yml`) and Nixpkgs (`preBuild = "go generate ./..."`) both
## run the generator first.
##
## `go_package` has no step between the module download and the build, and
## it keeps the fetched tree read-only. So the build block below emits the
## same three edges `go_package` emits (fetch, `go mod download`, build),
## built from the same pieces (`goModCacheDir`, `goCacheDir`, the
## `-trimpath` assembler wrapper), with the build edge copying the fetched
## tree to a scratch directory and running the generator there before
## `go build`. The fetched tree stays untouched.
##
## The generator is a package of the same module: it imports only modules
## that `go.sum` pins, shells out to `go list`, `go doc` and
## `go mod edit`, and reaches no network, so it runs with `GOPROXY=off`
## like the build. Only `./cmd/carapace` is generated, not `./...`: the
## other directive (`cmd/carapace/cmd/shim`) cross-builds Windows shims that
## only a Windows build embeds.
##
## ## Build flags
##
## Upstream's release and Nixpkgs both build `./cmd/carapace` with
## `-tags release` (the release completer table) and
## `-ldflags "-s -w -X main.version=<version>"`; upstream's release
## configuration also sets `CGO_ENABLED=0`, which Nixpkgs leaves unset.
## This recipe does all three, with `-trimpath` as every Go recipe here.
## Spack has no carapace package.
##
## The build also passes `-buildvcs=false`. The scratch copy has no `.git`,
## so Go would otherwise stamp the `vcs.*` settings of whatever checkout
## encloses the build directory whenever `git` is on the step's `PATH`,
## and the executable would change with every commit of this catalog.
## Nixpkgs exposes no override arguments, so this recipe exposes no
## configurables.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/carapace --tool-provisioning=path` with go 1.27.4 and
## git 2.56.1 from nixpkgs on `PATH`. The executable is static, holds no
## path of the checkout, answers `carapace-bin 1.8.6`, lists 9078
## completers and 1168 macros (so the generator's `go doc` scan found
## them), and `carapace _carapace bash` prints the bash snippet.

import std/[os, strutils]

import repro_project_dsl
import repro_project_dsl/shell_fetch
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CarapaceVersion* = "1.8.6"
  CarapaceCommit* = "bfd5302756ca0291dcff7a8cf1bcf5430e5f5e67"
    ## Tag `v1.8.6`, a lightweight tag.
  CarapaceGitUrl* = "https://github.com/carapace-sh/carapace-bin.git"
  CarapaceArchiveSha256* =
    "268171f12555628256bee2655b947a2927ff01b48438ec6b1187205f5daeb16a"
    ## `git archive --format=tar <commit> | sha256sum`, taken with git
    ## 2.43.0 from bytes fetched for this recipe (2026-12-10), and the same
    ## with git 2.56.1.
  CarapaceTreeId* = "22c0c31852586f08691129e0a4379e54a2b907b8"
    ## `git rev-parse <commit>^{tree}`.
  CarapaceMainPackage* = "./cmd/carapace"
  CarapaceTags* = @["release"]
  CarapaceLdflags* = "-s -w -X main.version=" & CarapaceVersion
  CarapaceFetchScratch = ".repro/fetch"
    ## Where every constructor puts a source archive and its stamp, so the
    ## source is fetched once however many edges ask for it.
  CarapaceGenerateDir = GoScratchSubdir / "generate"
    ## The writable copy of the source the generator runs in.

proc q(value: string): string =
  ## Escape for a double-quoted shell word.
  value.replace("\\", "\\\\").replace("\"", "\\\"").replace("$", "\\$").
    replace("`", "\\`")

proc carapaceGoEnv*(modCache, goCache, toolexecRoot: string): string =
  ## The environment of every `go` command after the download: the
  ## recipe's own module cache with the proxy off, so a module `go.sum`
  ## did not pin is an error rather than a download.
  "GOMODCACHE=\"" & q(modCache) & "\" GOCACHE=\"" & q(goCache) & "\" " &
    GoAsmTrimVar & "=\"" & q(toolexecRoot) & "\" " &
    "GOPROXY=off GOFLAGS=-mod=mod CGO_ENABLED=0 GOTOOLCHAIN=local "

proc carapaceBuildScript*(srcAbs, workAbs, modCache, goCache, asmWrapper,
                          output: string): string =
  ## Copy the fetched tree, generate, build. Rendered rather than written
  ## out so the test reads the exact commands the edge runs.
  let env = carapaceGoEnv(modCache, goCache, modCache)
  result = "set -e; "
  result.add("rm -rf \"" & q(workAbs) & "\"; ")
  result.add("mkdir -p \"" & q(parentDir(workAbs)) & "\" \"" &
    q(parentDir(output)) & "\" \"" & q(parentDir(asmWrapper)) & "\"; ")
  result.add("cp -R \"" & q(srcAbs) & "\" \"" & q(workAbs) & "\"; ")
  result.add("printf '%s' '" & goAsmTrimpathWrapper() & "' > \"" &
    q(asmWrapper) & "\"; chmod 755 \"" & q(asmWrapper) & "\"; ")
  result.add("cd \"" & q(workAbs) & "\"; ")
  # GOOS/GOARCH empty: the generator runs on the build host, as in
  # Nixpkgs' `GOOS= GOARCH= go generate`.
  result.add(env & "GOOS= GOARCH= go generate \"" & CarapaceMainPackage &
    "\"; ")
  result.add(env & "go build -trimpath -buildvcs=false -toolexec \"" &
    q(asmWrapper) &
    "\" -tags \"" & CarapaceTags.join(",") & "\" -ldflags \"" &
    CarapaceLdflags & "\" -o \"" & q(output) & "\" \"" &
    CarapaceMainPackage & "\"")

proc emitCarapaceActions(pkgName: string): GoPackageResult =
  requireCrossTargetConsulted("carapace")
  let root = activeProviderProjectRoot()
  let spec = registeredFetchSpec(pkgName)
  let srcAbs = root / "src"
  let scratch = root / CarapaceFetchScratch
  let tarball = scratch / (spec.hashHex & ".tar")
  let stamp = scratch / (spec.hashHex & ".stamp")
  createDir(scratch)

  # Fetch: `git archive` of the pinned commit, verified, unpacked to src/.
  let staged = srcAbs & ".repro-extract-" & spec.hashHex
  var fetchScript = "set -e; rm -rf \"" & q(staged) & "\"; mkdir -p \"" &
    q(staged) & "\"; "
  fetchScript.add(gitArchiveFetchScript(q(spec.url), q(spec.gitRevision),
    q(tarball)))
  fetchScript.add("echo \"" & spec.hashHex & "  " & q(tarball) &
    "\" | sha256sum -c -; ")
  fetchScript.appendTarExtraction(tarball, staged, spec.extractStrip)
  fetchScript.add("rm -rf \"" & q(srcAbs) & "\"; mv \"" & q(staged) &
    "\" \"" & q(srcAbs) & "\"; ")
  fetchScript.appendVerifiedFetchStamp(stamp)
  var fetchTools = shellFetchToolIdentityRefs(@["sha256sum"],
    archiveUrl = spec.url)
  fetchTools.add("git")
  let fetchEdge = buildAction(
    id = "go-fetch-" & pkgName,
    call = inlineExecCall(@["sh", "-c", fetchScript], root),
    outputs = @[stamp],
    pool = "fetch",
    cacheable = false,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = "carapace.fetch",
    env = shellFetchRuntimeEnv(),
    toolIdentityRefs = fetchTools)

  # The module download: the one step that reaches the module proxy, and
  # the one that checks every module against go.sum.
  let modCache = goModCacheDir(root)
  let downloadStamp = goModDownloadStampPath(root)
  let downloadScript = "set -e; mkdir -p \"" & q(modCache) & "\"; cd \"" &
    q(srcAbs) & "\"; GOMODCACHE=\"" & q(modCache) & "\" GOTOOLCHAIN=local " &
    "GOFLAGS=-mod=mod go mod download all; mkdir -p \"" &
    q(parentDir(downloadStamp)) & "\"; : > \"" & q(downloadStamp) & "\""
  let downloadEdge = buildAction(
    id = "go-mod-download-" & pkgName,
    call = inlineExecCall(@["sh", "-c", downloadScript], root),
    deps = @[fetchEdge.id],
    inputs = @[stamp],
    outputs = @[downloadStamp],
    pool = "fetch",
    cacheable = false,
    dependencyPolicy = automaticMonitorPolicy(@[modCache]),
    commandStatsId = "carapace.mod_download",
    toolIdentityRefs = @["sh", "mkdir", "go"])

  # Generate and build, offline, in a copy of the source.
  let destdir = goDestdir(root)
  let output = destdir / "usr" / "bin" / "carapace"
  let goCache = goCacheDir(root)
  let asmWrapper = goAsmTrimpathWrapperPath(root)
  let workAbs = root / CarapaceGenerateDir
  let buildEdge = buildAction(
    id = "go-build-" & pkgName,
    call = inlineExecCall(@["sh", "-c", carapaceBuildScript(srcAbs, workAbs,
      modCache, goCache, asmWrapper, output)], root),
    deps = @[downloadEdge.id],
    inputs = @[downloadStamp],
    outputs = @[output],
    pool = "compile",
    dependencyPolicy = automaticMonitorPolicy(@[destdir, modCache, goCache,
      parentDir(asmWrapper), workAbs]),
    commandStatsId = "carapace.build",
    toolIdentityRefs = @["sh", "rm", "mkdir", "cp", "printf", "chmod", "go"],
    contentKeyedToolCaches = @[modCache, goCache])
  setRegisteredActionDeclaredOutputs(buildEdge.id, @[destdir])
  setRegisteredActionReadOnlyRoots(buildEdge.id, @[srcAbs])
  GoPackageResult(buildEdge: downloadEdge, compileEdge: buildEdge,
    installEdge: buildEdge, destdir: destdir,
    components: standardComponents())

package carapaceSource:
  versions:
    "1.8.6":
      sourceRevision = CarapaceCommit
      sourceUrl = CarapaceGitUrl
      sourceRepository = CarapaceGitUrl

  fetch:
    gitUrl: CarapaceGitUrl
    gitRevision: CarapaceCommit
    sha256: CarapaceArchiveSha256
    # `git archive` has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.26.2`. cgo is off, so no C compiler.
    "go >=1.26.2"
    # The fetch: `git archive` of the pinned commit, unpacked by `tar`.
    "git"
    "tar"
    # The build edge copies the fetched tree before generating into it.
    "cp"
    "mkdir"
    "rm"

  config:
    discard

  executable carapace:
    discard

  build:
    setCurrentOwningPackageOverride("carapaceSource")
    try:
      let pkg = emitCarapaceActions("carapaceSource")
      discard pkg.executable("carapace")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
