#!/usr/bin/env bats
# desktop brightness: one level for the laptop panel (brightnessctl) and the external monitor
# (ddcutil over DDC/CI), which share no control. Fake brightnessctl and ddcutil record what they're
# asked and keep the levels they set.

setup() {
	BRIGHTNESS="$BATS_TEST_DIRNAME/../.local/lib/desktop/bin/brightness"
	export CALLS="$BATS_TEST_TMPDIR/calls" PANEL="$BATS_TEST_TMPDIR/panel" MONITOR="$BATS_TEST_TMPDIR/monitor"
	export XDG_STATE_HOME="$BATS_TEST_TMPDIR/state"
	mkdir -p "$BATS_TEST_TMPDIR/bin" "$XDG_STATE_HOME"
	# brightnessctl: -m -c backlight lists the level in $PANEL; set records it and keeps it
	# shellcheck disable=SC2016 # expands when the fake runs
	cat >"$BATS_TEST_TMPDIR/bin/brightnessctl" <<-'EOF'
		#!/bin/sh
		case " $* " in
		*" -m "*)
			[ -s "$PANEL" ] || exit 1
			printf 'intel_backlight,backlight,%s,0%%,19200\n' "$(( $(cat "$PANEL") * 192 ))"
			;;
		*" set "*)
			echo "brightnessctl $*" >>"$CALLS"
			for level; do :; done
			echo "${level%\%}" >"$PANEL"
			;;
		esac
	EOF
	# ddcutil: detect lists the laptop's own DDC bus first (it takes no DDC/CI), then the monitor on bus 16
	# shellcheck disable=SC2016
	cat >"$BATS_TEST_TMPDIR/bin/ddcutil" <<-'EOF'
		#!/bin/sh
		[ "$1" = detect ] && {
			[ -f "$CALLS" ] && echo "ddcutil detect" >>"$CALLS"
			cat <<-DETECT
				Invalid display
				   I2C bus:  /dev/i2c-11
				   DRM_connector:           card1-eDP-1
				   EDID synopsis:
				      Mfg id:               BOE - BOE

				Display 1
				   I2C bus:  /dev/i2c-16
				   DRM_connector:           card0-HDMI-A-1
				   VCP version:         2.1
			DETECT
			exit 0
		}
		bus="" cmd="" vals=""
		while [ $# -gt 0 ]; do
			case $1 in
			--bus) bus=$2 && shift 2 ;;
			--brief | --noverify) shift ;;
			*) case $cmd in "" ) cmd=$1 ;; *) vals="$vals $1" ;; esac && shift ;;
			esac
		done
		case $cmd in
		getvcp) echo "VCP 10 C $(cat "$MONITOR") 100" ;;
		setvcp) set -- $vals && echo "ddcutil bus=$bus setvcp 10 $2" >>"$CALLS" && echo "$2" >"$MONITOR" ;;
		esac
	EOF
	chmod +x "$BATS_TEST_TMPDIR"/bin/*
	export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
	echo 40 >"$PANEL" && echo 40 >"$MONITOR"
}

no_monitor() { # a ddcutil that finds no display to talk to (no DDC monitor, or DDC/CI off in its menu)
	printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/bin/ddcutil" && chmod +x "$BATS_TEST_TMPDIR/bin/ddcutil"
}

@test "set puts both screens at the level" {
	run "$BRIGHTNESS" set 70
	[ "$status" -eq 0 ]
	[ "$(cat "$PANEL")" = 70 ]
	[ "$(cat "$MONITOR")" = 70 ]
	grep -qx "ddcutil bus=16 setvcp 10 70" "$CALLS"
}

@test "up steps from the panel's level, and both follow" {
	run "$BRIGHTNESS" up
	[ "$status" -eq 0 ]
	[ "$output" = 45 ]
	[ "$(cat "$PANEL")" = 45 ]
	[ "$(cat "$MONITOR")" = 45 ]
}

@test "get takes the panel's level" {
	run "$BRIGHTNESS" get
	[ "$output" = 40 ]
}

@test "the laptop panel's own DDC bus is skipped: the monitor's is used" {
	"$BRIGHTNESS" set 30
	grep -qx "ddcutil bus=16 setvcp 10 30" "$CALLS"
	! grep -q "bus=11" "$CALLS"
}

@test "the bus is looked up once, then kept" {
	"$BRIGHTNESS" set 50
	[ "$(cat "$XDG_STATE_HOME/desktop/brightness-bus")" = 16 ]
	"$BRIGHTNESS" set 55
	[ "$(grep -c '^ddcutil detect' "$CALLS")" = 1 ]
}

@test "a level outside 1..100 is pulled in" {
	run "$BRIGHTNESS" set 0
	[ "$(cat "$PANEL")" = 1 ]
	run "$BRIGHTNESS" set 250
	[ "$(cat "$PANEL")" = 100 ]
}

@test "set without a number is a usage error" {
	run "$BRIGHTNESS" set bright
	[ "$status" -eq 2 ]
}

@test "no backlight: the monitor alone answers" {
	rm -f "$PANEL"
	run "$BRIGHTNESS" get
	[ "$output" = 40 ]
	run "$BRIGHTNESS" down
	[ "$output" = 35 ]
	[ "$(cat "$MONITOR")" = 35 ]
}

@test "no DDC display: the panel alone, quietly" {
	no_monitor
	run "$BRIGHTNESS" set 60
	[ "$status" -eq 0 ]
	[ "$(cat "$PANEL")" = 60 ]
}

@test "neither screen: get fails, so the shell hides the level" {
	no_monitor
	rm -f "$PANEL"
	run "$BRIGHTNESS" get
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
