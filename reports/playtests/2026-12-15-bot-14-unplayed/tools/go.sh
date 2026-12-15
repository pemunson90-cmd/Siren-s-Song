#!/usr/bin/env bash
# go.sh SESSION LOG OPERATION THREAD CHANNEL VOTE SORLEY : enter one mission on a fresh profile and let the automatic pilot play it
cd "$(dirname "$0")"
python3 enter.py "$@" 2>&1 | tail -n +7 | cut -c1-1500 | grep -vE '^  (STRIP|EXIT)'
python3 auto.py "$1" "$2" 2>&1 | grep -vE '^  (STRIP|OBJ)' | cut -c1-460
