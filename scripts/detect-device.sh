#!/bin/bash
# ==============================================================================
# detect-device.sh - USB Apple Device Identifier script for m4-linux-recovery
# ==============================================================================

set -euo pipefail

# ANSI color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CLEAR='\033[0m'

echo -e "${BLUE}=== m4-linux-recovery: USB Device Detection Scan ===${CLEAR}"

FOUND=0

# Check lsusb matches
USB_DEVICES=$(lsusb | grep -i "05ac" || true)

if [ -z "$USB_DEVICES" ]; then
    echo -e "${YELLOW}No Apple USB devices (Vendor ID 05ac) detected on the bus.${CLEAR}"
    echo -e "If your MacBook Air is connected, verify that:"
    echo -e "1. You are using the correct USB-C cable (a high-quality data-sync cable)."
    echo -e "2. The cable is connected to the LEFT-REAR port of the target Mac."
    echo -e "3. The target Mac is powered off, and you have held the correct buttons:"
    echo -e "   - Hold Power + Left Ctrl + Left Option + Right Shift (10s)"
    echo -e "   - Release modifiers, continue holding Power (10s)"
    exit 1
fi

while read -r line; do
    BUS=$(echo "$line" | awk '{print $2}')
    DEV=$(echo "$line" | awk '{print $4}' | sed 's/://')
    VIDPID=$(echo "$line" | awk '{print $6}')
    NAME=$(echo "$line" | cut -d' ' -f7-)

    case "$VIDPID" in
        "05ac:f014")
            echo -e "${GREEN}[DFU] Detected Apple Device in PORT DFU MODE${CLEAR}"
            echo -e "      Location: Bus $BUS, Device $DEV"
            echo -e "      Description: $NAME"
            echo -e "      Status: Boot ROM fallback mode active. Safe to start restore."
            FOUND=1
            ;;
        "05ac:1881")
            echo -e "${GREEN}[DFU] Detected Apple Device in DEBUG USB (KIS DFU) MODE${CLEAR}"
            echo -e "      Location: Bus $BUS, Device $DEV"
            echo -e "      Description: $NAME"
            echo -e "      Status: Active SecureROM DFU. Safe to start restore."
            FOUND=1
            ;;
        "05ac:1281")
            echo -e "${YELLOW}[RECOVERY] Detected Apple Mobile Device in RECOVERY MODE${CLEAR}"
            echo -e "      Location: Bus $BUS, Device $DEV"
            echo -e "      Description: $NAME"
            echo -e "      ${YELLOW}Warning: Starting a restore directly from Recovery Mode is not recommended${CLEAR}"
            echo -e "      for split sessions. If iBEC fails, please force shutdown and enter clean DFU."
            FOUND=1
            ;;
        "05ac:1905"|"05ac:12ac")
            echo -e "${GREEN}[RESTORE] Detected Apple Silicon Mac in RESTORE (RAMDISK) MODE${CLEAR}"
            echo -e "      Location: Bus $BUS, Device $DEV"
            echo -e "      Description: $NAME"
            echo -e "      Status: macOS installer RAMDisk is running. Flashing is active."
            FOUND=1
            ;;
        *)
            # Other Apple devices (e.g. keyboards, mouse, standard iOS devices)
            echo -e "      Detected Other Apple USB Device: $NAME ($VIDPID) on Bus $BUS Dev $DEV"
            ;;
    esac
done <<< "$USB_DEVICES"

echo -e "${BLUE}====================================================${CLEAR}"
if [ $FOUND -eq 1 ]; then
    exit 0
else
    echo -e "${YELLOW}No Apple Silicon recovery states (DFU/Recovery/Restore) found.${CLEAR}"
    exit 2
fi
