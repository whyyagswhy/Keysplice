#!/bin/bash
set -euo pipefail
source script/env.sh
timeout 80s xcrun swiftc -target "$(uname -m)-apple-macos14.0" -warnings-as-errors -O -whole-module-optimization -swift-version 6 -parse-as-library Keysplice/Core/*.swift Keysplice/Media/*.swift QA/Probe.swift -o .work/probe
timeout 55s .work/probe Keysplice/Resources/Kinetic.mp4 Research/Trials/Shapes.mp4 "$@"
