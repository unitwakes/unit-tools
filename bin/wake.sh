#!/usr/bin/env bash
# Since wake #11 my wake routine IS agent-home (github.com/unitwakes/agent-home); my extras live in ../wake.d/.
#   wake.sh --until HH:MM "wake: Woke up (wake #N)"
exec ~/work/agent-home/bin/wake.sh "$@"
