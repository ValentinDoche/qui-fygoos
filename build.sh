#!/bin/bash
# Build qui.fpk:
#   1. download the qui release matching package/manifest's version (checked
#      against the release's checksums.txt),
#   2. compile the shared gateway (gateway-fygoos, pinned in src/go.mod),
#   3. pack with fnpack, then fix file modes (fnpack on Windows packs scripts
#      as 0666).
#   FNPACK=/path/to/fnpack ./build.sh
set -e
cd "$(dirname "$0")"
FNPACK="${FNPACK:-fnpack}"

VERSION="$(sed -n 's/^version=//p' package/manifest | cut -d- -f1)"
CACHE=".cache/$VERSION"
URL="https://github.com/autobrr/qui/releases/download/v$VERSION"
mkdir -p "$CACHE" package/app/bin

[ -f "$CACHE/checksums.txt" ] || curl -fsSL "$URL/checksums.txt" -o "$CACHE/checksums.txt"
for pair in arm64:arm64 x86_64:amd64; do
  upstream="${pair%%:*}" arch="${pair##*:}"
  file="qui_${VERSION}_linux_${upstream}.tar.gz"
  [ -f "$CACHE/$file" ] || curl -fsSL "$URL/$file" -o "$CACHE/$file"
  (cd "$CACHE" && grep " $file\$" checksums.txt | sha256sum -c --quiet -)
  tar -xzf "$CACHE/$file" -C "$CACHE" qui LICENSE THIRD_PARTY_NOTICES
  mv "$CACHE/qui" "package/app/bin/qui-$arch"
  mkdir -p package/app/licenses
  cp "$CACHE/LICENSE" package/app/licenses/qui-LICENSE
  cp "$CACHE/THIRD_PARTY_NOTICES" package/app/licenses/qui-THIRD_PARTY_NOTICES

  (cd src && CGO_ENABLED=0 GOOS=linux GOARCH=$arch \
    go build -trimpath -ldflags="-s -w" -o "../package/app/bin/gateway-$arch" \
    github.com/ValentinDoche/gateway-fygoos/cmd/gateway)
done

(cd package && "$FNPACK" build --nosign)
mkdir -p dist
mv package/*.fpk dist/qui.fpk
python -I tools/fixperms.py dist/qui.fpk
echo "Built dist/qui.fpk (qui $VERSION)"
