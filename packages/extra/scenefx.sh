#!/usr/bin/env bash
# scenefx, the library that draws swayfx's rounded corners and shadows. The repo's 0.5 build has
# three defects that show up as jagged window corners: the integer pixman cutout eats the top-left
# corner's antialiased pixels (fixed upstream by scenefx#228), the box shadow does not fade to zero
# at its edge (upstream 34da7f6), and the corner shader puts the whole 1px coverage ramp outside
# the shape on one sample only, so at fractional output scales (1.25: a window's edge lands on a
# quarter or half device pixel) the ramp quantises into 2-3 flat steps. Patched to a 1px ramp
# centred on the edge and sampled 2x2 per pixel. Built from the 0.5 tag with those three as
# patches, which keeps the same version and ABI as the repo package: swayfx-git keeps linking
# libscenefx-0.5.so and needs no rebuild. Empty pacman cache and no run: swap in the new library
# and restart the compositor.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

here="$(dirname "${BASH_SOURCE[0]}")"

# Fedora: the distro package is used as is.
command -v pacman >/dev/null || exit 0

# Skip only if the current package release includes fractional-origin compensation for both texture and rounded-rect paths.
if pacman -Q scenefx 2>/dev/null | grep -q ' 0\.5-7$'; then
	exit 0
fi

sudo pacman -S --needed --noconfirm base-devel git meson ninja wayland-protocols
sudo pacman -Sw --needed --noconfirm scenefx # its wlroots0.20 and the rest come with it

cp "$here"/scenefx-*.patch "$tmp/"
cat >"$tmp/PKGBUILD" <<'EOF'
pkgname=scenefx
pkgver=0.5
pkgrel=7
pkgdesc="A wlroots companion library that provides effects (rounded corners, shadows, blur)"
arch=("x86_64")
url="https://github.com/wlrfx/scenefx"
license=("MIT")
depends=("glibc" "lcms2" "libdrm" "libglvnd" "libxkbcommon" "mesa" "pixman" "wayland" "wlroots0.20")
makedepends=("git" "meson" "ninja" "wayland-protocols")
provides=("scenefx")
conflicts=("scenefx-git")
source=(
	"scenefx::git+https://github.com/wlrfx/scenefx.git#tag=0.5"
	"scenefx-clip-cutout.patch"
	"scenefx-shadow-fade.patch"
	"scenefx-corner-aa.patch"
		"scenefx-fractional-origin.patch"
)
sha256sums=("SKIP" "SKIP" "SKIP" "SKIP" "SKIP")

prepare() {
	cd scenefx
	patch -Np1 -i "$srcdir/scenefx-clip-cutout.patch"
	patch -Np1 -i "$srcdir/scenefx-shadow-fade.patch"
	patch -Np1 -i "$srcdir/scenefx-corner-aa.patch"
		patch -Np1 -i "$srcdir/scenefx-fractional-origin.patch"
}

build() {
	cd scenefx
	meson setup build --prefix=/usr --buildtype=release -D examples=false
	meson compile -C build
}

package() {
	cd scenefx
	DESTDIR="$pkgdir" meson install -C build
}
EOF

# Built before anything installed, so a failed build leaves the current library in place.
(cd "$tmp" && makepkg -f --nodeps --noconfirm)
sudo pacman -U --noconfirm "$tmp"/scenefx-[0-9]*-x86_64.pkg.tar.zst
log_info built name=scenefx note='restart sway (log out and back in) to load it'
