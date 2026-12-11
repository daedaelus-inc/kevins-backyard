#!/bin/bash
# Double-click in Finder to build and launch DAEDAELUS Kevin's Backyard.
# Output is also written to build.log beside this file.
cd "$(dirname "$0")"
bash ./build.sh 2>&1 | tee build.log
echo "exit: ${PIPESTATUS[0]}" >> build.log
