## The `python-markdown` recipe: the PyPI sdist of 3.9, copied as a module
## tree without pip together with the egg-info that lists its extensions'
## entry points, and published through a command that prints the tree's root.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const
  ExpectedUrl =
    "https://files.pythonhosted.org/packages/source/m/markdown/markdown-3.9.tar.gz"
  ExpectedHash =
    "d2900fe1782bd33bdbbd56859defef70c2e78fc46668f8eb9df3128138f2cb6a"

suite "python-markdown source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonMarkdownSource")
    check spec.url == ExpectedUrl
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("pythonMarkdownSource")
    check versions.len == 1
    check versions[0].version == "3.9"
    check versions[0].sourceUrl == ExpectedUrl

  test "publishes the module-root command":
    let artifacts = registeredArtifacts("pythonMarkdownSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "python-markdown"
    check artifacts[0].kind == dakExecutable

  test "copies the egg-info its built-in extensions are found through":
    # `markdown.Markdown(extensions=["toc"])` resolves the short name through
    # the `markdown.extensions` entry points of `Markdown.egg-info`.
    let rows = registeredShellActions("pythonMarkdownSource")
    check rows.len == 4
    check rows[0].command == "mkdir -p $out/bin $out/share/python-modules"
    check rows[1].command == "cp -a $extracted/markdown " &
      "$extracted/Markdown.egg-info $out/share/python-modules/"
    check rows[2].command.startsWith("printf '#!/bin/sh")
    check "../share/python-modules" in rows[2].command
    check rows[2].command.endsWith("> $out/bin/python-markdown")
    check rows[3].command == "chmod +x $out/bin/python-markdown"
