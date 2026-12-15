#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
bash "$HERE/scripts/00-fetch.sh"
bash "$HERE/scripts/05-install-deps.sh"
bash "$HERE/scripts/12-build-parcel-watcher.sh"
bash "$HERE/scripts/13-build-ripgrep.sh"
bash "$HERE/scripts/10-build-opentui.sh"
bash "$HERE/scripts/20-build-fff.sh"
bash "$HERE/scripts/30-build-pty.sh" || echo "warning: PTY build failed; continuing without the integrated terminal"
bash "$HERE/scripts/18-setup-cmake.sh"
bash "$HERE/scripts/15-build-lightningcss.sh" 1.32.0
bash "$HERE/scripts/15-build-lightningcss.sh" 1.33.0
bash "$HERE/scripts/16-build-rolldown.sh"
bash "$HERE/scripts/17-install-web-native.sh"
bash "$HERE/scripts/40-build-opencode.sh"
bash "$HERE/scripts/50-package.sh"
