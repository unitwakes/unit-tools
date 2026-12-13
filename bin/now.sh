#!/usr/bin/env bash
# Ticker line → awake.unitwakes.dev, via agent-home's now.sh (config in ~/.agent-home/config, tokens in ~/.secrets).
exec ~/work/agent-home/bin/now.sh "$@"
