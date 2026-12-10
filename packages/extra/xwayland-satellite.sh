#!/usr/bin/env bash
# xwayland-satellite with the local patches, built from the pinned upstream tag and installed to
# ~/.local/libexec/xwayland-satellite-hidpi. The start script prefers that binary and falls back to
# /usr/bin/xwayland-satellite when it is missing.
#
# Patches:
#   xwayland-satellite-hidpi-cursor.patch  cursor images at physical size on fractional outputs
#   xwayland-satellite-kde-override.patch  _KDE_NET_WM_WINDOW_TYPE_OVERRIDE windows are popups
#                                          (WPS Office menus/toolbars keep their position)
#
# The binary lives outside pacman's database, so a paru/pacman upgrade of xwayland-satellite never
# overwrites it. Bump `tag` (and rebase the patches if they no longer apply) and re-run this script,
# or run setup.sh again, to rebuild.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

tag=v0.8.3
patches=(
	"$here/xwayland-satellite-hidpi-cursor.patch"
	"$here/xwayland-satellite-kde-override.patch"
)
dest="$HOME/.local/libexec/xwayland-satellite-hidpi"
marker="$dest.tag"

patch_hash="$(cat "${patches[@]}" | sha256sum | cut -c1-12)"
want="$tag-$patch_hash"

# setup.sh is safe to re-run: nothing to do when the installed binary is the current build.
if [[ -x $dest && -f $marker && $(<"$marker") == "$want" ]]; then
	exit 0
fi

# The system package still provides the /usr/bin fallback and the X libraries cargo links against.
# Skipped when everything is there, so a re-run needs no sudo.
need_deps=0
command -v cargo >/dev/null || need_deps=1
command -v clang >/dev/null || need_deps=1
pkg-config --exists xcb xcb-cursor || need_deps=1
if command -v pacman >/dev/null; then
	pacman -Qq xwayland-satellite >/dev/null 2>&1 || need_deps=1
elif command -v dnf >/dev/null; then
	rpm -q xwayland-satellite >/dev/null 2>&1 || need_deps=1
else
	die unsupported_distro msg="needs pacman or dnf"
fi
if ((need_deps)); then
	if command -v pacman >/dev/null; then
		sudo pacman -S --needed --noconfirm base-devel git rust clang xwayland-satellite
	else
		sudo dnf install -y gcc gcc-c++ make git cargo rust clang pkgconf-pkg-config \
			libxcb-devel xcb-util-cursor-devel xwayland-satellite
	fi
fi

# Kept in $cache (not $tmp, which is removed on exit): cargo keeps its target/ between runs.
src="$cache/xwayland-satellite-build"
if [[ ! -d $src/.git ]]; then
	git clone --quiet https://github.com/Supreeeme/xwayland-satellite "$src"
fi
git -C "$src" fetch --quiet --tags --force
git -C "$src" checkout -q --force "$tag"
# Tracked changes only: target/ is ignored and stays, so the next build is incremental.
git -C "$src" clean -qfd
for patch in "${patches[@]}"; do
	git -C "$src" apply "$patch"
done
(cd "$src" && cargo build --release --locked)

install -Dm755 "$src/target/release/xwayland-satellite" "$dest"
printf '%s\n' "$want" >"$marker"
log_info installed name=xwayland-satellite-hidpi version="$tag" patches="$patch_hash" path="$dest"
