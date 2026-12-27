#!/bin/bash
# Writes the Installed-Size field, counted like dpkg-gencontrol does:
# files rounded up to 1 KiB, everything else 1 KiB each.
# usage: set-installed-size.sh PACKAGE_ROOT
set -euo pipefail
size=$(find "$1" -mindepth 1 -path "$1/DEBIAN" -prune -o -printf '%y %s\n' |
  awk '$1=="f"{n+=int(($2+1023)/1024);next}{n++}END{print n}')
sed -i "/^Installed-Size:/d; /^Architecture:/a Installed-Size: $size" "$1/DEBIAN/control"
echo "Installed-Size: $size KiB"
