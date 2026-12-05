#!/usr/bin/env bash
set -euo pipefail

for recipe in Formula/*.rb Casks/*.rb; do ruby -c "$recipe"; done
# Exercise the same --version smoke test as the formula on this host's artifact.
case "$(uname -s)/$(uname -m)" in
  Darwin/arm64) asset=darwin_arm64 ;;
  Darwin/x86_64) asset=darwin_amd64 ;;
  Linux/aarch64) asset=linux_arm64 ;;
  Linux/x86_64) asset=linux_amd64 ;;
  *) echo "unsupported host" >&2; exit 1 ;;
esac
read -r url checksum < <(ruby -e '
  text = File.read("Formula/pleno-dlp.rb")
  entry = text.match(/url "([^"]*_#{ARGV.fetch(0)}\.tar\.gz)"\s+sha256 "([0-9a-f]{64})"/) or abort "missing artifact"
  puts entry.captures.join(" ")
' "$asset")
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
curl --fail --silent --show-error --location "$url" -o "$scratch/archive"
(cd "$scratch" && echo "$checksum  archive" | shasum -a 256 -c - && tar -xzf archive && ./pleno-dlp --version)
