#!/usr/bin/env bash
# fireflys-pixel-cursors is missing cursor names that Qt and GTK ask for (split_h,
# split_v, size_all, pointing_hand, left_ptr_watch, ...). When libXcursor cannot
# find one, the app falls back to the "default" theme, and the system
# default-cursors package inherits Elysia, so a few widgets suddenly show Elysia
# art. Alias the missing names to the nearest Firefly cursor instead.
#
# Flatpak WPS additionally needs (kept as flatpak overrides, not here):
#   XCURSOR_THEME=fireflys-pixel-cursors
#   XCURSOR_PATH=$HOME/.local/share/icons:/run/host/user-share/icons:/run/host/share/icons
# because ~/.local/share/icons/default/index.theme is a relative symlink into
# ~/dot-files that does not resolve under /run/host/user-share.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

theme="${XDG_DATA_HOME:-$HOME/.local/share}/icons/fireflys-pixel-cursors/cursors"
[[ -d $theme ]] || exit 0

declare -A aliases=(
	[up_arrow]=default [size_all]=move [split_v]=size_ver [split_h]=size_hor
	[pointing_hand]=hand2 [left_ptr_watch]=busy [openhand]=hand2 [closedhand]=hand2
	[dnd-link]=link [grab]=hand2 [grabbing]=hand2 [hand1]=hand2
	[col-resize]=size_hor [row-resize]=size_ver [all-scroll]=move [circle]=crossed_circle
	[no_drop]=no-drop [dnd_no_drop]=no-drop [not_allowed]=not-allowed
	[pencil]=text [draft]=text [top_left_arrow]=left_ptr
	[left-arrow]=default [right-arrow]=default [down-arrow]=default
	[size-bdiag]=size_bdiag [size-fdiag]=size_fdiag [size-hor]=size_hor [size-ver]=size_ver
	[sb_h_double_arrow]=size_hor [sb_v_double_arrow]=size_ver
)

added=0
for name in "${!aliases[@]}"; do
	target=${aliases[$name]}
	[[ -e $theme/$target ]] || { log_warn missing_target name="$name" target="$target"; continue; }
	[[ -e $theme/$name || -L $theme/$name ]] || { ln -s "$target" "$theme/$name"; added=$((added + 1)); }
done
((added == 0)) || log_info installed name=fireflys-pixel-cursors aliases="$added"
