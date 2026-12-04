#!/bin/bash
# Build one release binary of herdr-worktrunk: the build action of this folder runs this script, in
# the checkout of the project. The script writes herdr-worktrunk-<build> in OUTPUT.
# scripts/install.sh downloads the binary with this name: do not change it.
#
#   BUILD     the name of the build: linux-x86_64, linux-aarch64, macos-x86_64 or macos-aarch64
#   VERSION   the version of the release, from VERSION
#   OUTPUT    the folder of the release files
#
# The musl targets link statically, so the Linux binary runs on each Linux distribution. The macOS
# runner is arm64: the build of x86_64 is a cross build.
set -euo pipefail

build=${BUILD:?the build action gives the name of the build}
version=${VERSION:?the build action gives the version of the release}
output=${OUTPUT:?the build action gives the folder of the release files}

# The version of the binary comes from Cargo.toml: it must be the version of the release.
cargo_version=$(sed -n 's/^version = "\(.*\)"$/\1/p' Cargo.toml)
if [ "$cargo_version" != "$version" ]; then
  echo "::error::Cargo.toml gives the version $cargo_version, and VERSION gives $version."
  exit 1
fi

# herdr and scripts/install.sh read the version in herdr-plugin.toml: install.sh downloads the
# binaries of this version. It must also be the version of the release.
plugin_version=$(sed -n 's/^version[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' herdr-plugin.toml | head -n 1)
if [ "$plugin_version" != "$version" ]; then
  echo "::error::herdr-plugin.toml gives the version $plugin_version, and VERSION gives $version."
  exit 1
fi

case "$build" in
  linux-x86_64) target=x86_64-unknown-linux-musl ;;
  linux-aarch64) target=aarch64-unknown-linux-musl ;;
  macos-x86_64) target=x86_64-apple-darwin ;;
  macos-aarch64) target=aarch64-apple-darwin ;;
  *)
    echo "::error::The build $build has no target: give linux-x86_64, linux-aarch64, macos-x86_64 or macos-aarch64."
    exit 1
    ;;
esac

rustup target add "$target"
cargo build --release --locked --target "$target"
asset="herdr-worktrunk-$build"
cp "target/$target/release/herdr-worktrunk" "$output/$asset"

case "$build" in
  linux-*)
    description=$(file -b "$output/$asset")
    case "$description" in
      *"statically linked"* | *"static-pie linked"*) ;;
      *)
        echo "::error::$asset is not statically linked: $description"
        exit 1
        ;;
    esac
    ;;
esac
echo "Built $asset for $target"
