#!/bin/bash
# ==============================================================================
# recover.sh - Complete DFU Restore Orchestrator for m4-linux-recovery
# ==============================================================================

set -euo pipefail

# ANSI color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CLEAR='\033[0m'

LOG_DIR="./logs"
mkdir -p "$LOG_DIR"

echo -e "${BLUE}=== m4-linux-recovery: Active Restore Engine ===${CLEAR}"

# 1. Check pre-flight environment
if ! ./scripts/check-env.sh; then
    echo -e "${RED}Environment check failed. Cannot proceed with restore.${CLEAR}"
    exit 1
fi

# 2. Detect device state
echo -e "\nChecking USB device state..."
if ! ./scripts/detect-device.sh; then
    echo -e "${RED}No recovery-ready Apple device detected. Check cables and try again.${CLEAR}"
    exit 1
fi

# Determine container manager
ENGINE=""
if command -v docker &>/dev/null; then
    ENGINE="docker"
elif command -v podman &>/dev/null; then
    ENGINE="podman"
fi

# 3. Choose the IPSW package
IPSW_FILE=""
IPSW_FILES=( *.ipsw )

if [ ${#IPSW_FILES[@]} -eq 0 ] || [ ! -e "${IPSW_FILES[0]}" ]; then
    echo -e "${RED}Error: No macOS IPSW firmware package found in the working directory.${CLEAR}"
    echo -e "Please drop your downloaded firmware (e.g. UniversalMac_15.6.1_24G90_Restore.ipsw) here and try again."
    exit 1
elif [ ${#IPSW_FILES[@]} -eq 1 ]; then
    IPSW_FILE="${IPSW_FILES[0]}"
    echo -e "${GREEN}Using firmware package: $IPSW_FILE${CLEAR}"
else
    echo -e "${YELLOW}Multiple IPSW packages detected. Please select one:${CLEAR}"
    select opt in "${IPSW_FILES[@]}"; do
        if [ -n "$opt" ]; then
            IPSW_FILE="$opt"
            break
        fi
    done
fi

# 4. Host usbmuxd Daemon check
# Restore mode requires usbmuxd running on the host to route connection handshakes.
if ! pgrep -x "usbmuxd" &>/dev/null; then
    echo -e "${YELLOW}[WARN] usbmuxd daemon is not running on the host.${CLEAR}"
    echo -e "Attempting to start usbmuxd via sudo..."
    if command -v sudo &>/dev/null; then
        sudo usbmuxd || { echo -e "${RED}Failed to start usbmuxd. Verify sudo permissions.${CLEAR}"; exit 1; }
        echo -e "${GREEN}Started usbmuxd successfully.${CLEAR}"
    else
        echo -e "${RED}sudo is missing. Please start the 'usbmuxd' service manually on your host system.${CLEAR}"
        exit 1
    fi
fi

# 5. Build/Verify the Container Image
IMAGE_NAME="m4-linux-recovery"
IMAGE_TAG="latest"

if ! $ENGINE image inspect "$IMAGE_NAME:$IMAGE_TAG" &>/dev/null; then
    echo -e "${YELLOW}Container image '$IMAGE_NAME' not found. Building toolchain from source...${CLEAR}"
    echo -e "This will compile libusb and the libimobiledevice stack. This takes a few minutes."
    $ENGINE build -t "$IMAGE_NAME:$IMAGE_TAG" .
    echo -e "${GREEN}Container toolchain compiled successfully!${CLEAR}"
else
    echo -e "${GREEN}[OK] Container image '$IMAGE_NAME:$IMAGE_TAG' verified.${CLEAR}"
fi

# 6. SAFETY GATE: Double confirmation before erasing NAND storage
echo -e "\n${RED}#################################################################"
echo -e "#                       !!! WARNING !!!                         #"
echo -e "# You are about to trigger an ERASE RESTORE on the target Mac.   #"
echo -e "# ALL DATA ON THE DEVICE WILL BE PERMANENTLY AND IRREVERSIBLY    #"
echo -e "# DESTROYED.                                                    #"
echo -e "#################################################################${CLEAR}"
echo -e "Target Firmware: $IPSW_FILE"
echo -e "Detected Device State: $(lsusb | grep -i "05ac" | head -n 1)"
echo -e "================================================================="
read -r -p "Are you absolutely sure you want to proceed? Type 'YES' to continue: " CONFIRM

if [ "$CONFIRM" != "YES" ]; then
    echo -e "${YELLOW}Restore aborted by user.${CLEAR}"
    exit 0
fi

# 7. Start the Restore
TIMESTAMP=$(date +%s)
LOG_FILE="$LOG_DIR/restore_$TIMESTAMP.log"

echo -e "\nStarting idevicerestore inside container... Logs saved to $LOG_FILE"
echo -e "The terminal will monitor output. Do not disconnect the USB-C cable."
echo -e "-----------------------------------------------------------------\n"

# Run container with dynamic USB mount and host networking
# Mounting current folder to /recovery to access IPSW package and output logs.
set +e
$ENGINE run --rm \
    --privileged \
    --network=host \
    -v /dev/bus/usb:/dev/bus/usb \
    -v /var/run/dbus:/var/run/dbus \
    -v "$(pwd)":/recovery \
    -it "$IMAGE_NAME:$IMAGE_TAG" \
    -e -d "/recovery/$IPSW_FILE" 2>&1 | tee "$LOG_FILE"

RESTORE_RESULT=${PIPESTATUS[0]}
set -e

echo -e "\n-----------------------------------------------------------------"
if [ "$RESTORE_RESULT" -eq 0 ]; then
    echo -e "${GREEN}SUCCESS: The restore completed successfully!${CLEAR}"
    echo -e "Your Apple Silicon Mac should be booting into the macOS Setup Assistant."
else
    echo -e "${RED}ERROR: Restore failed with exit code $RESTORE_RESULT.${CLEAR}"
    echo -e "Verify the logs at $LOG_FILE"
    echo -e "Common solutions:"
    echo -e "1. If it timed out waiting for DFU disconnect, check that you have the udev rule active."
    echo -e "2. If it failed with TSS signatures, verify your host internet and check if macOS is still signed."
    echo -e "3. To resume after an interruption, boot your Mac back to DFU and run this script again."
fi
exit "$RESTORE_RESULT"
