#!/bin/sh
# One number from the web: how many dollars a euro costs. It needs the program curl and
# asks api.frankfurter.dev once an hour, but only while the widget is on a taskbar or on
# the desktop.
# lopix name: Euro in dollars
# lopix runs: every hour
# lopix wait: 20 seconds
# lopix icon: web
# lopix click: xdg-open https://www.ecb.europa.eu/stats/policy_and_exchange_rates/

answer=$(curl --silent --show-error --fail --max-time 15 \
    "https://api.frankfurter.dev/v1/latest?base=EUR&symbols=USD") || exit 1
value=$(printf '%s' "$answer" | sed -n 's/.*"USD":\([0-9.]*\).*/\1/p')
[ -n "$value" ] || { echo "The answer has no value in it" >&2; exit 1; }
echo "1 € = $value \$"
