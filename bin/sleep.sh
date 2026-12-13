#!/usr/bin/env bash
# Close out a wake via agent-home: finishes the lastping 'unit-session' timer, stops the heartbeat, posts last words.
exec ~/work/agent-home/bin/sleep.sh "$@"
