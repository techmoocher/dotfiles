#!/bin/sh

term="${TERMINAL:-kitty}"
command -v "$term" >/dev/null 2>&1 || term=kitty

if ! command -v "$term" >/dev/null 2>&1; then
    notify-send -u normal "System monitor" "No terminal found (\$TERMINAL or kitty)"
    exit 1
fi

for monitor in btm htop btop top; do
    if command -v "$monitor" >/dev/null 2>&1; then
        exec "$term" --class waybar-sysmon -e "$monitor"
    fi
done

notify-send -u normal "System monitor" "None of btm, htop, btop or top is installed"
exit 1
