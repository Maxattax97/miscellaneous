# shellcheck shell=bash
bspc monitor -d I II III IV V VI VII VIII IX X
bspc config border_width 1
bspc config window_gap 6
bspc config split_ratio 0.50
bspc config borderless_monocle true
bspc config gapless_monocle true
bspc config automatic_scheme alternate

xsetroot -solid '#24364b'
if [ "${1:-0}" -eq 0 ]; then
    polybar --config=/etc/misc-workstation/polybar.ini workstation &
fi
