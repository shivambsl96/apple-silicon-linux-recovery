#!/bin/bash
# ==============================================================================
# check-env.sh - Environment validation script for m4-linux-recovery
# ==============================================================================

set -euo pipefail

# ANSI color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CLEAR='\033[0m'

echo -e "${BLUE}=== m4-linux-recovery: Pre-Flight Environment Verification ===${CLEAR}"

STATUS=0

# 1. Operating System Validation
OS_TYPE=$(uname -s)
if [ "$OS_TYPE" != "Linux" ]; then
    echo -e "${RED}[FAIL] Host OS is $OS_TYPE. This tool requires Linux.${CLEAR}"
    STATUS=1
else
    echo -e "${GREEN}[OK] Operating System is Linux ($(uname -r))${CLEAR}"
fi

# 2. Container Runtime Engine Validation
if command -v docker &>/dev/null; then
    echo -e "${GREEN}[OK] Docker engine detected: $(docker --version)${CLEAR}"
elif command -v podman &>/dev/null; then
    echo -e "${GREEN}[OK] Podman engine detected: $(podman --version)${CLEAR}"
else
    echo -e "${RED}[FAIL] Neither Docker nor Podman container engines could be found in PATH.${CLEAR}"
    STATUS=1
fi

# 3. Dynamic USB Node Access Permissions Check
# Verify if the current user can write to /dev/bus/usb/ directories or if udev rule is missing.
UDEV_RULE_PATH="/etc/udev/rules.d/99-apple-dfu.rules"
if [ ! -f "$UDEV_RULE_PATH" ]; then
    echo -e "${YELLOW}[WARN] Global Apple DFU udev rule ($UDEV_RULE_PATH) is not present.${CLEAR}"
    echo -e "       Without this, container operations might fail to read/write re-enumerated USB ports."
    echo -e "       To create it, run:"
    echo -e "       echo 'SUBSYSTEM==\"usb\", ATTR{idVendor}==\"05ac\", MODE=\"0666\"' | sudo tee $UDEV_RULE_PATH && sudo udevadm control --reload-rules && sudo udevadm trigger"
else
    echo -e "${GREEN}[OK] Apple DFU udev rule verified at $UDEV_RULE_PATH${CLEAR}"
fi

# 4. Host Utilities Check
for cmd in curl lsusb; do
    if ! command -v "$cmd" &>/dev/null; then
        echo -e "${RED}[FAIL] Required host tool '$cmd' is missing.${CLEAR}"
        STATUS=1
    else
        echo -e "${GREEN}[OK] Host tool '$cmd' is available${CLEAR}"
    fi
done

# 5. WAN/Internet Connectivity Check (TSS validation requirements)
INTERNET_UP=0
if curl -s -I --connect-timeout 5 http://apple.com &>/dev/null; then
    INTERNET_UP=1
fi

if [ $INTERNET_UP -eq 1 ]; then
    echo -e "${GREEN}[OK] Internet connectivity verified (apple.com is reachable)${CLEAR}"
    # Soft check on gs.apple.com
    if curl -s -I --connect-timeout 5 http://gs.apple.com &>/dev/null; then
        echo -e "${GREEN}[OK] Apple TSS signature servers are directly reachable${CLEAR}"
    else
        echo -e "${YELLOW}[WARN] Apple TSS servers (gs.apple.com) did not respond to ping/HEAD check.${CLEAR}"
        echo -e "       This is common on some networks. Since apple.com is reachable, we will proceed."
    fi
else
    echo -e "${RED}[FAIL] No internet connectivity detected (apple.com is unreachable). Restore requires online verification.${CLEAR}"
    STATUS=1
fi

# 6. IPSW Firmware Package Check
IPSW_COUNT=$(find . -maxdepth 2 -name "*.ipsw" | wc -l)
if [ "$IPSW_COUNT" -eq 0 ]; then
    echo -e "${YELLOW}[WARN] No *.ipsw files detected in the root or scripts folder.${CLEAR}"
    echo -e "       Please download the matching macOS IPSW for your model (e.g. macOS 15.6.1 for Mac16,12)."
    echo -e "       You can query IPs (like IPSW.me) or download directly via curl."
else
    echo -e "${GREEN}[OK] Found $IPSW_COUNT local firmware IPSW package(s):${CLEAR}"
    find . -maxdepth 2 -name "*.ipsw" -exec echo -e "     - {}" \;
fi

echo -e "${BLUE}==============================================================${CLEAR}"
if [ $STATUS -eq 0 ]; then
    echo -e "${GREEN}SUCCESS: Environment is fully prepared for recovery workflows!${CLEAR}"
    exit 0
else
    echo -e "${RED}ERROR: Environment verification failed. Fix the errors above before restoring.${CLEAR}"
    exit 1
fi
