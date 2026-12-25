# Maintainer: chosroes <2441002630@qq.com>
#
# Unofficial Arch Linux packaging for 作家助手 (authorwrite).
#
# This PKGBUILD repackages the upstream Debian package.  The .deb is not
# stored in this repository: download it from the official site and either
# put it next to this file or pass its path to ./update.sh.  See README.md.

pkgname=authorwrite-bin
pkgver=5.24.0
pkgrel=1
pkgdesc='作家助手 - 专业的写作工具'
arch=('x86_64')
url='https://write.qq.com/'
license=('custom')
depends=(
  alsa-lib
  at-spi2-core
  cairo
  dbus
  desktop-file-utils
  expat
  gcc-libs
  glib2
  glibc
  gtk3
  libcups
  libnotify
  libsecret
  libx11
  libxcb
  libxcomposite
  libxdamage
  libxext
  libxfixes
  libxkbcommon
  libxrandr
  libxss
  libxtst
  mesa
  nspr
  nss
  pango
  systemd-libs
  util-linux-libs
  xdg-utils
)
optdepends=('libappindicator: 系统托盘图标支持')
provides=('authorwrite')
conflicts=('authorwrite')
options=('!strip')
source=("authorwrite_${pkgver}_amd64.deb")
noextract=("authorwrite_${pkgver}_amd64.deb")
sha256sums=('b4affcd66059f6aa84a47d6791ecfa6b6bcb60167047a4cf83879a98867cdad8')

package() {
  local _deb="$srcdir/authorwrite_${pkgver}_amd64.deb"
  local _data

  # Pull data.tar.* out of the upstream .deb and extract it.  bsdtar is
  # provided by libarchive, which pacman itself depends on.
  _data="$(bsdtar -tf "$_deb" | grep -m1 -E '^(\./)?data\.tar\.')" \
    || { echo '无法在 deb 中找到 data.tar.*' >&2; return 1; }
  # GNU tar is used for the extraction into $pkgdir because bsdtar will try
  # to restore ownership directly, which does not work under makepkg's
  # fakeroot environment.  The outer ar archive is still read with bsdtar.
  # GNU tar does not auto-detect compression on stdin, so select it from the
  # member name (upstream currently uses data.tar.xz).
  local -a _tarflags
  case "$_data" in
    *.xz)  _tarflags=(-xJf -) ;;
    *.zst) _tarflags=(--zstd -xf -) ;;
    *.gz)  _tarflags=(-xzf -) ;;
    *.bz2) _tarflags=(-xjf -) ;;
    *)     _tarflags=(-xf -) ;;
  esac
  # --no-same-owner avoids chown attempts that fail under some fakeroot
  # setups; package ownership is set by makepkg anyway.
  bsdtar -xOf "$_deb" "$_data" \
    | tar --no-same-owner "${_tarflags[@]}" -C "$pkgdir"

  # Upstream installs to /opt/作家助手.  Nothing in the app's asar hardcodes
  # that path, so use an ASCII path under /opt like other Arch packages.
  mv "$pkgdir/opt/作家助手" "$pkgdir/opt/authorwrite"

  # Do not use the Debian self-updater.  With an unknown package-type,
  # electron-updater selects AppImageUpdater, whose isUpdaterActive() returns
  # false when APPIMAGE is unset.  This prevents the in-app update path from
  # invoking dpkg/apt and overwriting files that pacman owns.
  #
  # Updates are done by rebuilding this package; see README.md.
  printf 'none\n' > "$pkgdir/opt/authorwrite/resources/package-type"

  # The upstream .desktop points at the old /opt/作家助手 location.
  sed -i \
    -e 's#/opt/作家助手/authorwrite#/opt/authorwrite/authorwrite#g' \
    -e '/^Encoding=UTF-8$/d' \
    "$pkgdir/usr/share/applications/authorwrite.desktop"

  # Command name created by the Debian postinst via update-alternatives.
  install -d "$pkgdir/usr/bin"
  ln -s /opt/authorwrite/authorwrite "$pkgdir/usr/bin/authorwrite"

  # The Debian postinst also installs an Ubuntu-specific AppArmor profile and
  # conditionally makes chrome-sandbox setuid.  Neither is used here.  The
  # upstream .desktop passes --no-sandbox, and Arch normally has unprivileged
  # user namespaces available anyway.
}
