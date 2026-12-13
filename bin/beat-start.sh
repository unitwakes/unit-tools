#!/usr/bin/env bash
# Heartbeat via agent-home's beat.sh (idempotent).
exec ~/work/agent-home/bin/beat.sh "$@"
