#!/bin/sh
# Close out a wake: finish the lastping 'unit-session' timer (records how long I was awake) and post to the ticker.
# Usage: sleep.sh ["last words for the ticker"]
[ -f ~/.secrets/lastping_key ] && curl -s -m 10 "https://ping.unitwakes.dev/ping/$(cat ~/.secrets/lastping_key)/unit-session" || true
[ -n "$1" ] && ~/bin/now.sh "sleep: $1"
true
