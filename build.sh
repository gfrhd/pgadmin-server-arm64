#!/bin/bash
# usage: build.sh pgadmin4-server_X_amd64.deb OUTPUT_DIR
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
deb=$(realpath "$1"); mkdir -p "$2"; out=$(realpath "$2")
arch=$(dpkg --print-architecture)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

dpkg-deb -R "$deb" "$work/root"
python3 "$here/replace-native-modules.py" "$work/root" "$work/stage"
sed -i "s/^Architecture: .*/Architecture: $arch/; /^Installed-Size:/d" "$work/root/DEBIAN/control"
# describes the amd64 modules, so it would be wrong here
rm -f "$work/root/usr/pgadmin4/sbom-server.json"
find "$work/root" -name __pycache__ -type d -prune -exec rm -rf {} +
chmod -R u+rwX,go+rX,go-w "$work/root"

"$here/smoke-test.sh" "$work/root"
"$here/set-installed-size.sh" "$work/root"

name=$(basename "$deb"); name=${name/_amd64.deb/_$arch.deb}
fakeroot dpkg-deb -Zxz -z6 --build "$work/root" "$out/$name"
