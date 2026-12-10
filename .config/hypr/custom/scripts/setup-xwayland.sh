#!/bin/sh

hyprctl -q setcursor "$XCURSOR_THEME" "$XCURSOR_SIZE"
[ -n "${DISPLAY:-}" ] || exit 0

{
    printf 'Xcursor.theme: %s\nXcursor.size: %s\n' "$XCURSOR_THEME" "$XCURSOR_SIZE"
    cat "$HOME/.config/hypr/xresources"
} | xrdb -nocpp -merge || exit 1

# Some X11 windows inherit the root cursor instead of creating their own.
xsetroot -cursor_name left_ptr
