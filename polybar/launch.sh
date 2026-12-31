#!/bin/sh
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
for device in /sys/class/backlight/*; do
    [ -d "$device" ] || break
    export VV_BACKLIGHT="${device##*/}"
    break
done
for device in /sys/class/power_supply/*; do
    [ -r "$device/type" ] || continue
    case "$(cat "$device/type")" in
        Battery) export VV_BATTERY="${device##*/}" ;;
        Mains) export VV_ADAPTER="${device##*/}" ;;
    esac
done

config="$XDG_CONFIG_HOME/polybar/config"
polybar --reload --config="$config" mybar &
exec polybar --reload --config="$config" bottombar
