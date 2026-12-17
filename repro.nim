import std/[os, strutils]
import repro_project_dsl
import repro_dsl_stdlib/foreign_env
import repro_dsl_stdlib/packages/python3
import ct_test_nim_unittest
import source_tests

package reprobuildPackages:
  nativeBuildDeps:
    "python3 >=3.10"
    "git"
    "nim >=2.2 <3.0"
    "gcc"
    "sh"
    "awk"
    "find"
    "cmp"
    "mv"
    "rm"
    "sort"
    "grep"
    "make"
    "flex"
    "bison"
    "bc"
    "curl"
    "sha256sum"
    "tar"
    "xz"
    # The `.crate` tarballs a cargo recipe's vendor step unpacks are gzip
    # (`tar -xzf`), and tar execs `gzip` from the edge's PATH; without it
    # the from-source Rust recipes cannot vendor under the PATH profile.
    "gzip"
    "sed"
    "mkdir"
    "cp"
    "chmod"
    "ln"
    "cat"
    "head"
    "tail"
    "cut"
    "tr"
    "uname"
    "binutils"
    "m4"
    "dirname"
    "env"
    "mktemp"
    "realpath"

  # The sibling checkouts `config.nims` puts on the compile path: the tests
  # and tools compile against reprobuild's DSL (`../reprobuild/libs/*/src`)
  # and the libraries it imports. Naming them here makes `repro lock refresh`
  # pin each one in `repro.lock`, which is where CI's `clone-siblings` takes
  # the revision of every bare name in `.github/sibling-repos`; it refuses a
  # name the lock does not pin. `pinned:` records only the sibling's commit,
  # not its recipe's dependencies, because this repository compiles their
  # sources and does not build them (reprobuild
  # docs/user-guide/workspace-locking.md, "A sibling that CI only clones
  # belongs in `pinned:`"). Keep this list, config.nims and
  # .github/sibling-repos in step; scripts/test_ci_workflow.py checks it.
  pinned:
    "reprobuild"
    "nim-shm-gset"
    "nim-stackable-hooks"
    "reprobuild-test-adapters"
    "nim-cli-spec"
    "nim-confutils"

  devEnv:
    # Reuse the workspace toolchain until native provisioning replaces the
    # flake. The flake is the WORKSPACE ROOT's, outside this repository, so
    # it exists only when this checkout sits in a workspace. A lone clone,
    # such as the one CI makes beside its siblings, has none there, and an
    # unconditional activation failed every `repro exec` with "could not
    # find a flake.nix file" before any command ran; the declared tools
    # above are then the environment. The file is recorded as an evaluation
    # input either way (a missing one with the digest `missing`), so a
    # workspace flake appearing or disappearing re-derives the environment.
    when not defined(windows):
      providerFileInput(".." / "flake.nix")
      if fileExists(getCurrentDir() / ".." / "flake.nix"):
        useFlakeDevShell("..")
    task("refresh-source-tests",
      "python3 scripts/source_test_catalog.py --write",
      description = "Refresh the source recipe test inventory")
    task("check-package-output",
      "python3 scripts/check_package_output.py",
      description = "Check built package outputs (this checkout's " &
        ".repro/build/from-source-custom/* and .repro/output) for files " &
        "outside their tree")
    task("audit-consumers",
      "python3 scripts/audit_catalog_consumers.py",
      description = "List the workspace repositories whose recipes use this " &
        "catalog and check each declares how its CI reaches it")

  build:
    let catalog = buildAction(
      id = "packages.check-catalog",
      call = inlineExecCall(["python3", "scripts/check_catalog.py"]),
      inputs = ["scripts/check_catalog.py", "scripts/module_root_copies.py"],
      toolIdentityRefs = ["python3"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)
    let catalogTests = buildAction(
      id = "packages.test-catalog",
      call = inlineExecCall(["python3", "scripts/test_check_catalog.py"]),
      inputs = ["scripts/check_catalog.py", "scripts/module_root_copies.py",
                "scripts/test_check_catalog.py"],
      toolIdentityRefs = ["python3"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)
    let packageOutputTests = buildAction(
      id = "packages.test-package-output-check",
      call = inlineExecCall(["python3", "scripts/test_check_package_output.py"]),
      inputs = ["scripts/check_package_output.py",
                "scripts/test_check_package_output.py"],
      toolIdentityRefs = ["python3"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)
    let consumerAuditTests = buildAction(
      id = "packages.test-consumer-audit",
      call = inlineExecCall(["python3", "scripts/test_audit_catalog_consumers.py"]),
      inputs = ["scripts/audit_catalog_consumers.py",
                "scripts/test_audit_catalog_consumers.py"],
      toolIdentityRefs = ["python3", "git"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)
    ## Pull requests into `dev` are gated by this repository's own CI: the
    ## workflow exists, triggers there and never on `agents`, runs the lint
    ## gate and the test collection, and clones every sibling config.nims
    ## reads at a revision repro.lock pins.
    let ciWorkflowTests = buildAction(
      id = "packages.test-ci-workflow",
      call = inlineExecCall(["python3", "scripts/test_ci_workflow.py"]),
      inputs = ["scripts/test_ci_workflow.py", ".github/workflows/ci.yml",
                ".github/sibling-repos", "config.nims", "repro.lock",
                "repro.nim"],
      toolIdentityRefs = ["python3"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)
    let inventory = buildAction(
      id = "packages.check-source-tests",
      call = inlineExecCall(["python3", "scripts/source_test_catalog.py"]),
      inputs = ["scripts/source_test_catalog.py", "source_tests.nim"],
      toolIdentityRefs = ["python3"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)
    let inventoryTests = buildAction(
      id = "packages.test-source-inventory",
      call = inlineExecCall(["python3", "scripts/test_source_test_catalog.py"]),
      inputs = ["scripts/source_test_catalog.py", "scripts/test_source_test_catalog.py"],
      toolIdentityRefs = ["python3"],
      dependencyPolicy = automaticMonitorPolicy(),
      cacheable = false)

    var sourceTests: seq[BuildActionDef] = @[]
    var integrationTests: seq[BuildActionDef] = @[]
    for source in sourceTestFiles:
      let name = source.splitFile.name.replace('_', '-')
      let integration = name == "test-kernel-config-has-attestation-knobs"
      when not (defined(linux) and defined(amd64)):
        if integration:
          continue
      let binary = "build" / "test-bin" / ("build-" & name & ExeExt)
      let compiled = buildNimUnittest.build(
        source = source,
        binary = binary,
        actionId = "packages.build." & name,
        defines = @["reproProviderMode"],
        extraInputs = @["config.nims"])
      appendRegisteredActionToolIdentityRefs(compiled.action.id, ["gcc"])
      let executed = compiled.testBinary.run(
        actionId = "packages.run." & name,
        after = @[compiled.action],
        registerImplicitName = false,
        cacheable = false)
      if name == "test-gettext-source":
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "find", "awk", "cmp", "mv", "rm", "sort", "grep"])
      elif name == "test-python3-with-modules-source":
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "mkdir", "find", "rm", "cp", "chmod", "ln", "readlink"])
      elif name in ["test-python-msgspec-source",
                    "test-python-httpx-socks-source",
                    "test-python-valkey-source",
                    "test-python-markupsafe-source",
                    "test-python-packaging-source",
                    "test-python-jinja2-source",
                    "test-python-setuptools-source",
                    "test-python-markdown-source",
                    "test-python-cython-source"]:
        # Runs the recipe's module-root command steps and the command.
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "mkdir", "chmod", "readlink"])
      elif name in ["test-searxng-source", "test-python-gbinder-source"]:
        # Runs the module-root copy against fixture dependencies.
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "mkdir", "cp", "chmod", "readlink"])
      elif name in ["test-gyp-source", "test-perl-source",
                    "test-linux-headers-source", "test-musl-source"]:
        # Runs the recipe's launcher steps and the launcher itself.
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "mkdir", "cp", "mv", "chmod", "env", "readlink", "python3"])
      elif name == "test-gmp-source":
        # Runs the configure fix against fixture scripts.
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "sed", "grep"])
      elif name == "test-glibc-source":
        # Runs the upstream patch commands against fixture trees.
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "sha256sum", "git", "env", "dirname", "grep"])
      elif name == "test-gobject-introspection-source":
        appendRegisteredActionToolIdentityRefs(executed.id, ["sh", "sed", "chmod"])
      elif integration:
        appendRegisteredActionToolIdentityRefs(executed.id,
          ["sh", "make", "gcc", "binutils", "flex", "bison", "m4", "bc", "curl", "sha256sum",
           "tar", "xz", "sed", "mkdir", "ln", "cat", "head", "tail", "cut",
           "tr", "uname", "find", "awk", "rm", "grep", "dirname", "env",
           "mktemp", "mv", "realpath"])
      discard target(name, executed)
      if integration:
        integrationTests.add(executed)
      else:
        sourceTests.add(executed)

    let graphTest = buildNimUnittest.build(
      source = "tests/test_source_graph.nim",
      binary = "build" / "test-bin" / ("build-source-graph" & ExeExt),
      actionId = "packages.build.source-graph",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(graphTest.action.id, ["gcc"])
    let graphTestRun = graphTest.testBinary.run(
      actionId = "packages.test-source-graph",
      after = @[graphTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The pinned CLI tool tier's two realizations, checked against each
    ## other. It imports both the canonical interfaces (from
    ## `repro_dsl_stdlib` and `packages/interfaces/`) and the eight
    ## `packages/source/` recipes, which no
    ## per-recipe test can do -- the claim is about a PAIR.
    let tierTest = buildNimUnittest.build(
      source = "tests/test_tier_realizations_agree.nim",
      binary = "build" / "test-bin" / ("build-test-tier-realizations" & ExeExt),
      actionId = "packages.build.tier-realizations",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(tierTest.action.id, ["gcc"])
    let tierTestRun = tierTest.testBinary.run(
      actionId = "packages.test-tier-realizations",
      after = @[tierTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The platform coverage report's gate. It fails when a
    ## (package, platform) cell is realized by nothing and explained by
    ## nothing -- the state a new package or a new platform axis arrives in.
    let coverageTest = buildNimUnittest.build(
      source = "tests/test_platform_coverage.nim",
      binary = "build" / "test-bin" / ("build-test-platform-coverage" & ExeExt),
      actionId = "packages.build.platform-coverage",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims", "tools/platform-coverage.tsv",
                      "tools/dev_env_platform_coverage.nim"])
    appendRegisteredActionToolIdentityRefs(coverageTest.action.id, ["gcc"])
    let coverageTestRun = coverageTest.testBinary.run(
      actionId = "packages.test-platform-coverage",
      after = @[coverageTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The everyday-coverage report's counting rules, run against a fixture
    ## catalog: source beats archive, alternatives, per-category counts.
    let everydayCoverageTest = buildNimUnittest.build(
      source = "tests/test_everyday_coverage.nim",
      binary = "build" / "test-bin" / ("build-test-everyday-coverage" & ExeExt),
      actionId = "packages.build.everyday-coverage",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims", "tools/everyday_coverage.nim",
                      "tools/everyday-reference.tsv",
                      "tests/fixtures/everyday-coverage/catalog.nim"])
    appendRegisteredActionToolIdentityRefs(everydayCoverageTest.action.id, ["gcc"])
    let everydayCoverageTestRun = everydayCoverageTest.testBinary.run(
      actionId = "packages.test-everyday-coverage",
      after = @[everydayCoverageTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The lint tools' release-archive slices, held to one identity shape:
    ## URL, `packageId`, platform and `lockIdentity` all agree.
    let lintInterfacesTest = buildNimUnittest.build(
      source = "tests/test_lint_tool_interfaces.nim",
      binary = "build" / "test-bin" / ("build-test-lint-tool-interfaces" & ExeExt),
      actionId = "packages.build.lint-tool-interfaces",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(lintInterfacesTest.action.id, ["gcc"])
    let lintInterfacesTestRun = lintInterfacesTest.testBinary.run(
      actionId = "packages.test-lint-tool-interfaces",
      after = @[lintInterfacesTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The file-transfer tools' release-archive slices (croc, miniserve,
    ## dufs), held to one identity shape, and croc to a release with
    ## upstream's fixes for received files.
    let transferInterfacesTest = buildNimUnittest.build(
      source = "tests/test_transfer_tool_interfaces.nim",
      binary = "build" / "test-bin" / ("build-test-transfer-tool-interfaces" & ExeExt),
      actionId = "packages.build.transfer-tool-interfaces",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(transferInterfacesTest.action.id, ["gcc"])
    let transferInterfacesTestRun = transferInterfacesTest.testBinary.run(
      actionId = "packages.test-transfer-tool-interfaces",
      after = @[transferInterfacesTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The catalog entries of `repro` and `ct` place their completion files
    ## where `repro home apply` finds them. Downloading the host's release
    ## archive is opt-in (`REPRO_PACKAGES_VERIFY_DOWNLOADS=1`).
    let completionEntriesTest = buildNimUnittest.build(
      source = "tests/test_catalog_entries_place_completion.nim",
      binary = "build" / "test-bin" /
        ("build-test-catalog-entries-place-completion" & ExeExt),
      actionId = "packages.build.catalog-entries-place-completion",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(completionEntriesTest.action.id,
      ["gcc"])
    let completionEntriesTestRun = completionEntriesTest.testBinary.run(
      actionId = "packages.test-catalog-entries-place-completion",
      after = @[completionEntriesTest.action],
      registerImplicitName = false,
      cacheable = false)

    ## The macOS application definitions: every one pins a vendor artifact
    ## and the identity of the bundle it delivers, and resolves the way a
    ## home profile resolves it. Installing them for real downloads every
    ## artifact, so that is `just verify-macos-apps`, not a test.
    let macosAppsTest = buildNimUnittest.build(
      source = "tests/test_macos_app_contributions.nim",
      binary = "build" / "test-bin" /
        ("build-test-macos-app-contributions" & ExeExt),
      actionId = "packages.build.macos-app-contributions",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(macosAppsTest.action.id, ["gcc"])
    let macosAppsTestRun = macosAppsTest.testBinary.run(
      actionId = "packages.test-macos-app-contributions",
      after = @[macosAppsTest.action],
      registerImplicitName = false,
      cacheable = false)

    let treeSitterTest = buildNimUnittest.build(
      source = "tests/test_tree_sitter_contribution.nim",
      binary = "build" / "test-bin" / ("build-tree-sitter-contribution" & ExeExt),
      actionId = "packages.build.tree-sitter-contribution",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(treeSitterTest.action.id, ["gcc"])
    let treeSitterTestRun = treeSitterTest.testBinary.run(
      actionId = "packages.test-tree-sitter-contribution",
      after = @[treeSitterTest.action],
      registerImplicitName = false,
      cacheable = false)
    discard target("test-tree-sitter-contribution", treeSitterTestRun)

    let treeSitterGenerationTest = buildNimUnittest.build(
      source = "tests/test_tree_sitter_generation_contribution.nim",
      binary = "build" / "test-bin" /
        ("build-tree-sitter-generation-contribution" & ExeExt),
      actionId = "packages.build.tree-sitter-generation-contribution",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(treeSitterGenerationTest.action.id, ["gcc"])
    let treeSitterGenerationTestRun = treeSitterGenerationTest.testBinary.run(
      actionId = "packages.test-tree-sitter-generation-contribution",
      after = @[treeSitterGenerationTest.action],
      registerImplicitName = false,
      cacheable = false)
    discard target("test-tree-sitter-generation-contribution", treeSitterGenerationTestRun)

    let rustupTest = buildNimUnittest.build(
      source = "tests/test_rustup_contribution.nim",
      binary = "build" / "test-bin" / ("build-rustup-contribution" & ExeExt),
      actionId = "packages.build.rustup-contribution",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(rustupTest.action.id, ["gcc"])
    let rustupTestRun = rustupTest.testBinary.run(
      actionId = "packages.test-rustup-contribution",
      after = @[rustupTest.action],
      registerImplicitName = false,
      cacheable = false)
    discard target("test-rustup-contribution", rustupTestRun)

    ## `config.nims` alone must resolve the reprobuild DSL and what it
    ## imports: the Justfile recipes run a bare `nim`, which gets no other
    ## search path. The test execs the real `nim` on a probe module at run
    ## time, so the run edge carries the `nim` tool and both files as inputs.
    let configNimsTest = buildNimUnittest.build(
      source = "tests/test_config_nims_resolves_dsl.nim",
      binary = "build" / "test-bin" /
        ("build-test-config-nims-resolves-dsl" & ExeExt),
      actionId = "packages.build.config-nims-resolves-dsl",
      defines = @["reproProviderMode"],
      extraInputs = @["config.nims"])
    appendRegisteredActionToolIdentityRefs(configNimsTest.action.id, ["gcc"])
    let configNimsTestRun = configNimsTest.testBinary.run(
      actionId = "packages.test-config-nims-resolves-dsl",
      after = @[configNimsTest.action],
      extraInputs = @["config.nims",
                      "tests/config_nims_probe/dsl_import_probe.nim"],
      registerImplicitName = false,
      cacheable = false)
    appendRegisteredActionToolIdentityRefs(configNimsTestRun.id, ["nim"])
    discard target("test-config-nims-resolves-dsl", configNimsTestRun)

    ## The closure-manifest generators of the gem-closure step: the gem
    ## manifest from a Nix Ruby-with-gems closure, and an MSYS root's
    ## closure from an MSYS2 package database. Both run on recorded inputs
    ## (each test's header says why), so neither needs Nix or the network.
    var generatorTestRuns: seq[BuildActionDef] = @[]
    for (source, name) in [
        ("tests/test_gem_closure_manifest.nim", "gem-closure-manifest"),
        ("tests/test_msys2_root_closure_manifest.nim",
         "msys2-root-closure-manifest")]:
      let generatorTest = buildNimUnittest.build(
        source = source,
        binary = "build" / "test-bin" / ("build-test-" & name & ExeExt),
        actionId = "packages.build." & name,
        defines = @["reproProviderMode"],
        extraInputs = @["config.nims"])
      appendRegisteredActionToolIdentityRefs(generatorTest.action.id, ["gcc"])
      let generatorTestRun = generatorTest.testBinary.run(
        actionId = "packages.test-" & name,
        after = @[generatorTest.action],
        extraInputs =
          if name == "gem-closure-manifest":
            @["tests/fixtures/gem-closure-pinned-nixpkgs.json"]
          else: @[],
        registerImplicitName = false,
        cacheable = false)
      discard target("test-" & name, generatorTestRun)
      generatorTestRuns.add(generatorTestRun)

    discard target("check-catalog", catalog)
    discard target("test-catalog", catalogTests)
    discard target("test-consumer-audit", consumerAuditTests)
    discard target("test-package-output-check", packageOutputTests)
    discard target("test-ci-workflow", ciWorkflowTests)
    discard target("check-source-tests", inventory)
    discard target("test-source-inventory", inventoryTests)
    discard target("test-source-graph", graphTestRun)
    discard target("test-tier-realizations", tierTestRun)
    discard target("test-platform-coverage", coverageTestRun)
    discard target("test-everyday-coverage", everydayCoverageTestRun)
    discard target("test-lint-tool-interfaces", lintInterfacesTestRun)
    discard target("test-transfer-tool-interfaces", transferInterfacesTestRun)
    discard target("test-macos-app-contributions", macosAppsTestRun)
    discard target("test-catalog-entries-place-completion",
      completionEntriesTestRun)
    discard collect("lint", actions = @[catalog, inventory])
    discard collect("test-source-recipes", actions = sourceTests)
    discard collect("test-source-integration", actions = integrationTests)
    discard collect("test", actions =
      @[catalogTests, packageOutputTests, ciWorkflowTests, inventoryTests,
        graphTestRun, tierTestRun,
        coverageTestRun, everydayCoverageTestRun, lintInterfacesTestRun,
        transferInterfacesTestRun, completionEntriesTestRun,
        macosAppsTestRun, treeSitterTestRun, treeSitterGenerationTestRun, rustupTestRun,
        configNimsTestRun] & generatorTestRuns &
        sourceTests)
