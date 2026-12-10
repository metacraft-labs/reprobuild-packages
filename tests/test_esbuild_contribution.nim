## Production registration, range selection and published metadata use the
## real canonical `esbuild` interface and this contribution; no stand-in
## interface is substituted. Range controls use the production selector over
## the imported real records; the test neither downloads an archive nor runs
## an executable.
import std/[os, sequtils, strutils, unittest]
import repro_project_dsl
import repro_interface_artifacts
import repro_interface_artifacts/contribution_records
import repro_tool_profiles/realization_selection
import "../packages/contributions/esbuild/repro"

const EsbuildArms = [
  # (registry platform, cpu, os, executable)
  ("linux-x64", "x86_64", "linux", "bin/esbuild"),
  ("linux-arm64", "aarch64", "linux", "bin/esbuild"),
  ("darwin-x64", "x86_64", "macos", "bin/esbuild"),
  ("darwin-arm64", "aarch64", "macos", "bin/esbuild"),
  ("win32-x64", "x86_64", "windows", "esbuild.exe"),
  ("win32-arm64", "aarch64", "windows", "esbuild.exe")]

proc contributionRoot(): string =
  currentSourcePath.parentDir.parentDir / "packages/contributions/esbuild"

proc targetFor(cpu, osName: string): RealizationTarget =
  let platformOs =
    case osName
    of "linux": poLinux
    of "macos": poMacos
    else: poWindows
  if cpu == "x86_64": realizationTargetFor(pcX86_64, platformOs, mlX86_64_v1)
  else: realizationTargetFor(pcAArch64, platformOs)

suite "esbuild release-binary contribution":
  test "keeps the canonical interface and offers one archive per platform":
    let packages = registeredPackages()
    let canonical = packages.filterIt(it.packageName == "esbuild")
    require canonical.len == 1
    check canonicalPackageInterfaceFingerprint(canonical[0], packages) ==
      EsbuildInterfaceFingerprint
    let contributions = registeredProvisioningContributions()
    require contributions.len == 1
    let contribution = contributions[0]
    check contribution.targetPackage == "esbuild"
    check contribution.targetInterfaceFingerprint == EsbuildInterfaceFingerprint
    check contribution.contributor == "github:metacraft-labs/reprobuild-packages"
    check contribution.tarballProvisioning.len == EsbuildArms.len
    for (platform, cpu, osName, executable) in EsbuildArms:
      let matches = contribution.tarballProvisioning.filterIt(
        it.cpu == cpu and it.os == osName)
      require matches.len == 1
      let arm = matches[0]
      check arm.url == "https://registry.npmjs.org/@esbuild/" & platform &
        "/-/" & platform & "-" & EsbuildVersion & ".tgz"
      check arm.archiveType == "tar.gz"
      check arm.stripComponents == 1
      check arm.executablePath == executable
      check arm.packageId == "esbuild@" & EsbuildVersion
      check arm.sha256.len == 64
      check arm.lockIdentity == "tarball:esbuild@" & EsbuildVersion & ":" &
        osName & "-" & cpu & ":sha256:" & arm.sha256

  test "every platform satisfies only the offered realization version":
    let artifact = artifactFromRegisteredDsl(contributionRoot() / "repro.nim")
    require artifact.projectInterface.provisioningContributions.len == 1
    let records =
      artifact.projectInterface.provisioningContributions[0].tarballProvisioning
    for (platform, cpu, osName, executable) in EsbuildArms:
      let target = targetFor(cpu, osName)
      for constraint in [">=0.28", "==" & EsbuildVersion]:
        let chosen = selectTarballRecord(records, target,
          versionRange = constraint)
        check chosen.status == kcSelected
        require chosen.index >= 0
        check records[chosen.index].detail.version == EsbuildVersion
        check records[chosen.index].executablePath == executable
        check records[chosen.index].url.endsWith("/" & platform & "-" &
          EsbuildVersion & ".tgz")
      for wrong in ["<0.28.2", ">=0.29.0", "==0.28.1"]:
        check selectTarballRecord(records, target,
          versionRange = wrong).status == kcVersionNotOffered

  test "published records match the actual imported contribution":
    let root = contributionRoot()
    let artifact = artifactFromRegisteredDsl(root / "repro.nim")
    let fresh = renderContributionRecords(
      artifact.projectInterface.provisioningContributions, root)
    if getEnv("REPRO_UPDATE_CONTRIBUTION_RECORDS") == "1":
      writeFile(root / "provisioning-contributions.json", fresh)
    check readFile(root / "provisioning-contributions.json") == fresh

