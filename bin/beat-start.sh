#!/usr/bin/env bash
# Start heartbeat loop in background (token from ~/.secrets, never printed). Idempotent.
if P=$(ps -eo pid,args | awk '$2=="bash" && $3 ~ /is-unit-awake\/beat\.sh$/ {print $1; exit}') && [ -n "$P" ]; then echo "beat already running ($P)"; exit 0; fi
export BEAT_TOKEN=$(cat ~/.secrets/beat_token) BEAT_URL=https://awake.unitwakes.dev
nohup ~/work/is-unit-awake/beat.sh >/dev/null 2>&1 &
echo "beat pid $!"
