#!/bin/bash
set -e
cd "$(dirname "$0")"

dest=/root/remotefs/fdoc.liuwenru/tools/static_tools
test -x "$dest/archive.sh"
for arch in x86_64 aarch64; do
  test -d "$dest/$arch"
  (cd "dist/$arch" && test -x traceroute && sha256sum -c SHA256SUMS)
done
for arch in x86_64 aarch64; do
  cp "dist/$arch/traceroute" "$dest/$arch/traceroute"
  chmod 0755 "$dest/$arch/traceroute"
  cmp "dist/$arch/traceroute" "$dest/$arch/traceroute"
done
(cd "$dest" && ./archive.sh)
