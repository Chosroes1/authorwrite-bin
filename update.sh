#!/usr/bin/env bash
#
# Point the packaging at a newly downloaded upstream .deb.
#
# Usage:
#   ./update.sh /path/to/authorwrite_<version>_amd64.deb
#   ./update.sh                     # use the single authorwrite_*_amd64.deb
#                                   # already in this directory
#
# The script copies the .deb into this directory, updates pkgver/pkgrel and
# the checksum in PKGBUILD, and regenerates .SRCINFO.  It never downloads
# anything and never builds or installs a package.

set -euo pipefail

cd -- "$(dirname -- "$(readlink -f -- "$0")")"

die() {
  printf '错误：%s\n' "$*" >&2
  exit 1
}

command -v makepkg >/dev/null 2>&1 || die '未找到 makepkg，请先安装 base-devel。'
command -v bsdtar >/dev/null 2>&1 || die '未找到 bsdtar，请安装 libarchive。'

deb="${1:-}"
if [[ -z "$deb" ]]; then
  shopt -s nullglob
  debs=(authorwrite_*_amd64.deb)
  shopt -u nullglob
  case ${#debs[@]} in
    0)
      die '当前目录没有 authorwrite_*_amd64.deb。请先从 https://write.qq.com/download/ 下载 Linux X64-deb，再运行：./update.sh <deb 路径>'
      ;;
    1)
      deb="${debs[0]}"
      ;;
    *)
      printf '当前目录有多个 deb，请指定要使用哪一个：\n' >&2
      printf '  %s\n' "${debs[@]}" >&2
      exit 1
      ;;
  esac
fi

[[ -f "$deb" ]] || die "找不到文件：$deb"

base="${deb##*/}"
if [[ ! "$base" =~ ^authorwrite_(.+)_amd64\.deb$ ]]; then
  die "文件名应为 authorwrite_<version>_amd64.deb，实际为：$base"
fi
version="${BASH_REMATCH[1]}"
if [[ ! "$version" =~ ^[0-9][A-Za-z0-9._+]*$ ]]; then
  die "无法从文件名得到合法的 pkgver：$version"
fi

# Keep the .deb in the packaging directory; .gitignore excludes it.
if [[ ! "$deb" -ef "./$base" ]]; then
  cp -f -- "$deb" "./$base"
fi

# Cross-check the version embedded in the Debian control file when possible.
control_member="$(bsdtar -tf "./$base" 2>/dev/null | grep -m1 -E '^(\./)?control\.tar\.' || true)"
if [[ -n "$control_member" ]]; then
  control_text="$(bsdtar -xOf "./$base" "$control_member" 2>/dev/null \
    | bsdtar -xOf - ./control 2>/dev/null || true)"
  control_version="$(printf '%s\n' "$control_text" \
    | awk -F': ' '$1 == "Version" { print $2; exit }')"
  if [[ -n "$control_version" && "$control_version" != "$version" ]]; then
    die "文件名版本 $version 与 deb control 中的 Version $control_version 不一致"
  fi
fi

sum="$(sha256sum -- "./$base" | awk '{print $1}')"

sed -i -E \
  -e "s/^pkgver=.*/pkgver=${version}/" \
  -e "s/^pkgrel=.*/pkgrel=1/" \
  -e "s/^sha256sums=\(.*\)$/sha256sums=('${sum}')/" \
  PKGBUILD

grep -q "^pkgver=${version}$" PKGBUILD || die '更新 PKGBUILD 的 pkgver 失败。'
grep -q "^sha256sums=('${sum}')$" PKGBUILD || die '更新 PKGBUILD 的 sha256sums 失败。'

makepkg --printsrcinfo > .SRCINFO

cat <<EOF
已更新：
  pkgver = ${version}
  sha256 = ${sum}

下一步（不要用 root 运行 makepkg）：
  makepkg -si
EOF
