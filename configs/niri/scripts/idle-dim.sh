#!/bin/sh

timeout=600
percent=5
power=/sys/class/power_supply
backlight=$(find /sys/class/backlight -mindepth 1 -maxdepth 1 | head -n 1)
state=${XDG_RUNTIME_DIR}/idle-dim.brightness
pidfile=${XDG_RUNTIME_DIR}/idle-dim.pid

on_battery() {
    cat "${power}"/BAT*/status 2>/dev/null | grep -qx Discharging
}

set_brightness() {
    busctl call --quiet org.freedesktop.login1 \
        /org/freedesktop/login1/session/auto \
        org.freedesktop.login1.Session SetBrightness \
        ssu backlight "${backlight##*/}" "$1"
}

dim() {
    [ -f "${state}" ] && return
    current=$(cat "${backlight}/brightness")
    target=$(($(cat "${backlight}/max_brightness") * percent / 100))
    [ "${current}" -le "${target}" ] && return
    echo "${current}" > "${state}"
    set_brightness "${target}"
}

restore() {
    [ -f "${state}" ] || return 0
    set_brightness "$(cat "${state}")"
    rm -f "${state}"
}

stop() {
    if [ -f "${pidfile}" ]; then
        pid=$(cat "${pidfile}")
        kill "${pid}" 2>/dev/null
        while kill -0 "${pid}" 2>/dev/null; do
            sleep 0.05
        done
        rm -f "${pidfile}"
    fi
    restore
}

[ -n "${backlight}" ] || exit 0

case "$1" in
    run)
        rm -f "${pidfile}"
        restore
        exec swayidle timeout "${timeout}" "'$0' watch" resume "'$0' stop"
        ;;
    watch)
        echo $$ > "${pidfile}"
        trap 'exit 0' TERM
        while :; do
            if on_battery; then
                dim
            else
                restore
            fi
            sleep 2 &
            wait $!
        done
        ;;
    stop)
        stop
        ;;
    *)
        echo "Usage: $0 run|watch|stop" >&2
        exit 1
        ;;
esac
