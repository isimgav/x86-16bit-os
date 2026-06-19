#!/bin/bash

# Define the path to the DOSBox-X executable inside the App bundle
# This is the standard installation path for macOS
DOSBOX_PATH="/Applications/dosbox-x.app/Contents/MacOS/dosbox-x"

# Run DOSBox-X with your config file
# The '-noconsole' equivalent isn't always needed on Mac,
# but we keep the config flag.
"$DOSBOX_PATH" -conf dosbox-x.conf

echo ""
echo "DOSBox-X has been closed."

# 'pause' equivalent in Unix/Mac
read -p "Press [Enter] key to continue..."