#!/bin/sh
# Compatibility entry point for the native XcodeGen app build.
set -eu
exec "$(CDPATH= cd -- "$(dirname "$0")" && pwd)/Scripts/build-app.sh"
