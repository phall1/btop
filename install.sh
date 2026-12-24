#!/bin/sh
# Install btop. One line:
#   curl -fsSL https://raw.githubusercontent.com/phall1/btop/main/install.sh | sh
# Linux x86_64 installs the release binary. Other hosts build the same tag with blood.
set -eu

say() { printf '%s\n' "$*"; }
die() { printf 'btop-install: %s\n' "$*" >&2; exit 1; }

repo="${BTOP_REPO:-phall1/btop}"
dest="${PREFIX:-${HOME:-}/.local/bin}"
[ -n "${HOME:-}" ] || die "HOME is not set"
[ -n "$dest" ] || die "PREFIX is empty"

case "$repo" in
  */*) ;;
  *) die "BTOP_REPO must look like owner/name" ;;
esac

platform=$(uname -sm) || die "uname failed"
case "$platform" in
  "Linux x86_64") asset="btop-linux-x86_64" ;;
  "Linux aarch64") asset="" ;;
  "Darwin arm64") asset="" ;;
  "Darwin x86_64") asset="" ;;
  *) die "no installer for $platform" ;;
esac

fetch() {
  curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 15 --max-time 180 --retry 3 --retry-delay 1 -o "$2" "$1" \
    || die "download failed: $1"
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/btop-install.XXXXXX") || die "mktemp failed"
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT

tag_url=$(curl -fsSL --proto '=https' --tlsv1.2 -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest") \
  || die "could not resolve the latest release"
tag=${tag_url##*/}
case "$tag" in
  v*) ;;
  *) die "latest release URL was $tag_url" ;;
esac
base="https://github.com/$repo/releases/download/$tag"

if [ -n "$asset" ]; then
  fetch "$base/$asset" "$tmp/$asset"
  fetch "$base/SHA256SUMS.txt" "$tmp/SHA256SUMS.txt"
  grep "  $asset\$" "$tmp/SHA256SUMS.txt" > "$tmp/check.sha256" || die "no checksum for $asset in $tag"
  (
    cd "$tmp" || exit 1
    if command -v sha256sum >/dev/null 2>&1; then sha256sum -c check.sha256
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 -c check.sha256
    else die "need sha256sum or shasum"
    fi
  ) || die "checksum mismatch for $asset"
  bin="$tmp/$asset"
else
  say "no binary for $platform; building $tag with blood"
  if ! command -v blood >/dev/null 2>&1; then
    if [ -x "$HOME/.blood/bin/blood" ]; then
      PATH="$HOME/.blood/bin:$PATH"
      export PATH
    else
      fetch "https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh" "$tmp/blood-install.sh"
      sh "$tmp/blood-install.sh"
      PATH="$HOME/.blood/bin:$PATH"
      export PATH
    fi
  fi
  command -v blood >/dev/null 2>&1 || die "blood is not on PATH after install"
  fetch "https://github.com/$repo/archive/refs/tags/$tag.tar.gz" "$tmp/src.tar.gz"
  tar -xzf "$tmp/src.tar.gz" -C "$tmp"
  src="$tmp/${repo#*/}-${tag#v}"
  [ -f "$src/package.blood" ] || die "source archive did not contain package.blood"
  ( cd "$src" && blood build btop.main -o "$tmp/btop" )
  bin="$tmp/btop"
fi

[ -x "$bin" ] || chmod +x "$bin"
mkdir -p "$dest" || die "cannot create $dest"
stage="$dest/btop.new.$$"
cp "$bin" "$stage"
chmod 755 "$stage"
mv -f "$stage" "$dest/btop"
say "installed $dest/btop ($tag)"
"$dest/btop" --version || die "installed binary did not run"
case ":$PATH:" in
  *":$dest:"*) ;;
  *) say "add $dest to PATH" ;;
esac
