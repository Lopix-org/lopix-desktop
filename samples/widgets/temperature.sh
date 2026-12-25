#!/bin/sh
# The warmest part of this computer. A click shows all of them.
# lopix name: Temperature
# lopix runs: every 5 seconds
# lopix icon: gauge
# lopix show: graph
# lopix full: 100

most=0
menu=
for input in /sys/class/hwmon/hwmon*/temp*_input; do
    value=$(cat "$input" 2>/dev/null) || continue
    [ -n "$value" ] || continue
    degrees=$((value / 1000))
    label=$(cat "${input%_input}_label" 2>/dev/null) || label=
    chip=$(cat "$(dirname "$input")/name")
    menu="$menu$chip $label: $degrees °C
"
    [ "$degrees" -gt "$most" ] && most=$degrees
done

if [ -z "$menu" ]; then
    echo "This computer does not tell its temperatures" >&2
    exit 1
fi
[ "$most" -ge 85 ] && echo "lopix color: error"
[ "$most" -ge 70 ] && [ "$most" -lt 85 ] && echo "lopix color: warning"
echo "$most °C"
printf '%s' "$menu"
