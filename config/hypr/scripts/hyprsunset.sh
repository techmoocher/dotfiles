#!/bin/bash

# Hyprsunset helper
#   start   launch hyprsunset at the preset for the current time of day
#   toggle  switch the running hyprsunset between the day and night presets

PRESETS="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprsunset-presets.conf"

day_temperature=6800
night_temperature=5500
day_start=08:00
night_start=20:00

warn() {
    echo "hyprsunset.sh: $*" >&2
}

notify() {
    warn "$*"
    command -v notify-send >/dev/null 2>&1 && notify-send -a Hyprsunset "Night light" "$*"
}

valid_temperature() {
    [[ $1 =~ ^[0-9]{4,5}$ ]] && (( 10#$1 >= 1000 && 10#$1 <= 20000 ))
}

valid_time() {
    [[ $1 =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]]
}

minutes() {
    echo $(( 10#${1%%:*} * 60 + 10#${1##*:} ))
}

load_presets() {
    [[ -r $PRESETS ]] || { warn "no readable $PRESETS, using defaults"; return; }

    local key value
    while IFS='=' read -r key value || [[ -n $key ]]; do
        key="${key//[[:space:]]/}"
        value="${value//[[:space:]]/}"
        [[ -z $key || $key == \#* ]] && continue
        case $key in
            day_temperature|night_temperature)
                if valid_temperature "$value"; then
                    printf -v "$key" '%d' "$(( 10#$value ))"
                else
                    warn "invalid $key '$value', keeping ${!key}"
                fi ;;
            day_start|night_start)
                if valid_time "$value"; then
                    printf -v "$key" '%s' "$value"
                else
                    warn "invalid $key '$value', keeping ${!key}"
                fi ;;
            *)
                warn "unknown key '$key' ignored" ;;
        esac
    done < "$PRESETS"

    if [[ $day_start == "$night_start" ]]; then
        warn "day_start equals night_start, using 08:00 and 20:00"
        day_start=08:00
        night_start=20:00
    fi
}

preset_for_now() {
    local now day night
    now=$(minutes "$(date +%H:%M)")
    day=$(minutes "$day_start")
    night=$(minutes "$night_start")

    if (( day < night ? (now >= day && now < night) : (now >= day || now < night) )); then
        echo "$day_temperature"
    else
        echo "$night_temperature"
    fi
}

query() {
    local reply
    reply=$(hyprctl hyprsunset temperature 2>/dev/null) || return 1
    valid_temperature "$reply" || return 1
    echo "$(( 10#$reply ))"
}

apply() {
    [[ $(hyprctl hyprsunset temperature "$1" 2>/dev/null) == ok ]]
}

start() {
    local target
    target=$(preset_for_now)

    if query >/dev/null; then
        apply "$target" || warn "hyprsunset rejected ${target}K"
        return
    fi

    command -v hyprsunset >/dev/null 2>&1 || { notify "hyprsunset is not installed"; exit 1; }
    exec hyprsunset --temperature "$target"
}

toggle() {
    local current target
    if ! current=$(query); then
        notify "Hyprsunset is not running"
        exit 1
    fi

    if (( (current - night_temperature) ** 2 <= (current - day_temperature) ** 2 )); then
        target=$day_temperature
    else
        target=$night_temperature
    fi

    apply "$target" || { notify "Could not set ${target}K"; exit 1; }
}

load_presets

case $1 in
    start)  start ;;
    toggle) toggle ;;
    *)      echo "usage: ${0##*/} start|toggle" >&2; exit 2 ;;
esac
