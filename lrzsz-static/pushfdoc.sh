#!/bin/bash
set -e
cd "$(dirname "$0")"

dest=/root/remotefs/fdoc.liuwenru/tools/static_tools
for arch in x86_64 aarch64; do
  (cd "dist/$arch" && sha256sum -c SHA256SUMS)
done
for arch in x86_64 aarch64; do
  for name in lrz lsz; do
    cp "dist/$arch/$name" "$dest/$arch/$name"
    chmod 0755 "$dest/$arch/$name"
    cmp "dist/$arch/$name" "$dest/$arch/$name"
  done
  for name in rz sz rx sx rb sb lrx lsx lrb lsb; do
    if ! target=$(readlink "dist/$arch/$name") || [[ $target != lrz && $target != lsz ]]; then
      printf 'Expected a relative lrz/lsz symlink: dist/%s/%s\n' "$arch" "$name" >&2
      exit 1
    fi
    ln -sfT -- "$target" "$dest/$arch/$name"
    if [[ $(readlink "$dest/$arch/$name") != "$target" ]]; then
      printf 'Published symlink does not match: %s/%s/%s\n' "$dest" "$arch" "$name" >&2
      exit 1
    fi
  done
done
"$dest/archive.sh"
