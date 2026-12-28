#!/bin/bash
# Warns when the battery reaches 20, 10 and 5 %

supply=${1:-/sys/class/power_supply}
ls "$supply"/BAT* > /dev/null 2>&1 || exit

# Wakes up on every power event, else once a minute
exec 3< <(exec udevadm monitor --udev --subsystem-match=power_supply)
trap 'kill $!' EXIT

last=100
while true; do
    level=$(sort -n "$supply"/BAT*/capacity | tail -n 1)
    if grep -q Discharging "$supply"/BAT*/status; then
        for step in 5 10 20; do
            [ "$level" -le $step ] && [ $last -gt $step ] || continue
            [ $step = 20 ] && urgency=normal || urgency=critical
            dunstify -r 5000 -u $urgency -i battery-caution "Battery : $level%" "Plug in the charger"
            last=$step
            break
        done
    elif [ $last != 100 ]; then
        dunstify -C 5000
        last=100
    fi
    read -rt 60 -u 3 || [ $? -gt 128 ] || sleep 60
done
