#!/bin/sh
# Install btop. No variables:
#   curl -fsSL https://github.com/phall1/btop/releases/latest/download/install.sh | sh
set -eu

die() { printf 'btop-install: %s\n' "$*" >&2; exit 1; }
say() { printf '%s\n' "$*"; }

[ -n "${HOME:-}" ] || die "HOME is not set"
repo="${BTOP_REPO:-phall1/btop}"
case "$repo" in */*) ;; *) die "bad repo" ;; esac

# A directory the user can run from, without setting anything.
if [ -n "${PREFIX:-}" ]; then
  dest=$PREFIX
else
  dest=""
  old_ifs=$IFS
  IFS=:
  for dir in $PATH; do
    [ -n "$dir" ] || continue
    if [ -d "$dir" ] && [ -w "$dir" ]; then dest=$dir; break; fi
  done
  IFS=$old_ifs
  if [ -z "$dest" ]; then dest="$HOME/.local/bin"; fi
fi

platform=$(uname -sm) || die "uname failed"
case "$platform" in
  "Linux x86_64") asset="btop-linux-x86_64" ;;
  "Linux aarch64") asset="btop-linux-aarch64" ;;
  "Darwin arm64") asset="btop-macos-arm64" ;;
  "Darwin x86_64") asset="btop-macos-x86_64" ;;
  *) die "no installer for $platform" ;;
esac

# 0 on success. A missing release asset is not fatal; the caller builds instead.
try_fetch() {
  url=$1
  out=$2
  i=0
  while [ "$i" -lt 4 ]; do
    code=$(curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 15 --max-time 180 -o "$out" -w '%{http_code}' "$url" || true)
    if [ "$code" = "200" ] && [ -s "$out" ]; then return 0; fi
    rm -f "$out"
    if [ "$code" = "404" ]; then return 1; fi
    i=$((i + 1))
    sleep 1
  done
  return 1
}

fetch() {
  try_fetch "$1" "$2" || die "download failed: $1"
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/btop-install.XXXXXX") || die "mktemp failed"
trap 'rm -rf "$tmp"' EXIT

tag_url=$(curl -fsSL --proto '=https' --tlsv1.2 --retry 4 --retry-delay 1 -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest") \
  || die "could not resolve the latest release"
tag=${tag_url##*/}
case "$tag" in v*) ;; *) die "latest release URL was $tag_url" ;; esac
base="https://github.com/$repo/releases/download/$tag"

if try_fetch "$base/$asset" "$tmp/$asset" && try_fetch "$base/SHA256SUMS.txt" "$tmp/SHA256SUMS.txt"; then
  grep "  ${asset}\$" "$tmp/SHA256SUMS.txt" > "$tmp/check.sha256" || die "no checksum for $asset in $tag"
  (
    cd "$tmp" || exit 1
    if command -v sha256sum >/dev/null 2>&1; then sha256sum -c check.sha256
    else shasum -a 256 -c check.sha256
    fi
  ) || die "checksum mismatch for $asset"
  bin="$tmp/$asset"
else
  say "no $asset in $tag; building with blood"
  if ! command -v blood >/dev/null 2>&1 && [ -x "$HOME/.blood/bin/blood" ]; then
    PATH="$HOME/.blood/bin:$PATH"
    export PATH
  fi
  if ! command -v blood >/dev/null 2>&1; then
    fetch "https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh" "$tmp/blood-install.sh" \
      || fetch "https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh" "$tmp/blood-install.sh"
    sh "$tmp/blood-install.sh"
    PATH="$HOME/.blood/bin:$PATH"
    export PATH
  fi
  command -v blood >/dev/null 2>&1 || die "blood is not installed"
  fetch "https://github.com/$repo/archive/refs/tags/$tag.tar.gz" "$tmp/src.tar.gz"
  tar -xzf "$tmp/src.tar.gz" -C "$tmp"
  src="$tmp/${repo#*/}-${tag#v}"
  [ -f "$src/package.blood" ] || die "source archive did not contain package.blood"
  # The published lock has no provenance receipts until fetch. That is the Mac failure.
  ( cd "$src" && blood pkg fetch && blood build btop.main -o "$tmp/btop" )
  bin="$tmp/btop"
fi

mkdir -p "$dest" || die "cannot create $dest"
stage="$dest/btop.new.$$"
cp "$bin" "$stage"
chmod 755 "$stage"
mv -f "$stage" "$dest/btop"
say "installed $dest/btop ($tag)"
"$dest/btop" --version || die "installed binary did not run"
case ":$PATH:" in
  *":$dest:"*) ;;
  *) say "open a new shell, or run: export PATH=\"$dest:\$PATH\"" ;;
esac
