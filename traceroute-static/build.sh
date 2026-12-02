#!/bin/sh
set -eu

cd "$(dirname "$0")"
version=$(sed -n 's/^ARG TRACEROUTE_VERSION=//p' Dockerfile)
platform=${1:-$(uname -m)}
if [ "$#" -gt 0 ]; then shift; fi
case "$platform" in
  amd64|x86_64|linux/amd64) arch=amd64; output_arch=x86_64 ;;
  arm64|aarch64|linux/arm64) arch=arm64; output_arch=aarch64 ;;
  *) echo "用法: $0 [amd64|aarch64] [Docker 构建参数...]" >&2; exit 2 ;;
esac

mkdir -p dist
export_tar=$(mktemp "dist/.export-$output_arch.XXXXXXXX")
trap 'rm -f "$export_tar"' EXIT
docker buildx build "$@" --builder default --platform "linux/$arch" \
  --target artifact --output "type=tar,dest=$export_tar" .

output_dir="dist/$output_arch"
mkdir -p "$output_dir"
# SSHFS 不恢复 tar 的属主和时间戳。
tar --no-same-owner -m -xf "$export_tar" -C "$output_dir"
(cd "$output_dir" && test -x traceroute && sha256sum -c SHA256SUMS)
archive="dist/traceroute-$version-linux-$output_arch-static.tar.gz"
tar -czf "$archive" -C "$output_dir" traceroute traceroute.8 COPYING COPYING.LIB SHA256SUMS
printf '二进制: %s/%s/traceroute\n压缩包: %s/%s\n' "$PWD" "$output_dir" "$PWD" "$archive"
