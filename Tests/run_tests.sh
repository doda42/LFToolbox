#!/bin/bash
# run_tests.sh - run the LF Toolbox regression suite with memory and CPU limits (Linux)
#
# Usage:
#   Tests/run_tests.sh                         run on the toolbox containing this Tests folder
#   Tests/run_tests.sh "struct('Groups',{{'FileIO'}})"   pass an Options struct to LFTestRunAll
#
# Environment:
#   LFTEST_MEMORY_MAX   memory cap for the whole run, default 12G; the run is killed, rather than
#                       the machine swapping, if it is exceeded
#   LFTEST_MATLAB       Matlab command, default "matlab"
#
# Copyright (c) 2026 Donald G. Dansereau

set -e
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MEMORY_MAX="${LFTEST_MEMORY_MAX:-12G}"
MATLAB="${LFTEST_MATLAB:-matlab}"
OPTIONS="${1:-struct()}"

cd "$(mktemp -d)"   # neutral start folder, keeps a startup.m in the user's folders out of the way
exec systemd-run --user --scope --quiet -p MemoryMax="$MEMORY_MAX" -p MemorySwapMax=0 -p OOMPolicy=continue \
    nice -n 19 "$MATLAB" -batch "restoredefaultpath; addpath('$TESTS_DIR'); LFTestRunAll($OPTIONS)"
