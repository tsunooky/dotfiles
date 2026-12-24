#!/bin/bash

if type "xrandr"; then
  for m in $(polybar -m | cut -d: -f1); do
    MONITOR=$m polybar --reload main &
  done
else
  polybar --reload main &
fi
