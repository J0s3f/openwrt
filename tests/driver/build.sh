#!/bin/bash
# TEST ONLY: build.sh SOURCES OUT : driver with the switches of faults.py (see kernel/build-rt2x00.sh)
h=$(cd "$(dirname "$0")"; pwd); exec bash "$h/../../kernel/build-rt2x00.sh" "$1" "$2" "$h/faults.py"
