#!/usr/bin/env bash
set -euo pipefail

# Boots os.img in DOSBox-X. Run ./build.sh first.
# If DOSBox-X is somewhere else: DOSBOX=/path/to/dosbox-x ./run.sh
DOSBOX="${DOSBOX:-/Applications/dosbox-x.app/Contents/MacOS/dosbox-x}"

cd "$(dirname "$0")"

if [[ ! -f os.img ]]; then
  echo "os.img not found. Run ./build.sh first."
  exit 1
fi

if [[ ! -x "$DOSBOX" ]]; then
  echo "DOSBox-X not found at $DOSBOX"
  echo "Try: DOSBOX=/path/to/dosbox-x ./run.sh"
  exit 1
fi

"$DOSBOX" -fastlaunch -c "boot os.img"
