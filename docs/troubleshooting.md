# Troubleshooting Guide

This guide details common errors, timeouts, and failures encountered during Apple Silicon DFU restorations on Linux, along with step-by-step instructions to resolve them.

---

## 1. Timeout: `Device did not disconnect` / `Possibly invalid iBSS/iBEC`

### Symptom:
The restore starts, uploads `iBSS` or `iBEC` to 100%, and then hangs for several minutes before failing with:
```text
Device did not disconnect. Possibly invalid iBSS.
Reset device and try again.
```

### Cause:
1. **Missing Host udev Rule**: The host has not set read/write permissions for the Apple USB nodes, preventing the container from re-opening the port during the reset cycle.
2. **Udev-Enabled Libusb**: You are running standard container images instead of our custom-built udev-disabled image, meaning `libusb` is waiting for a udev event that never arrives inside the container namespace.

### Solution:
*   Ensure the udev rule is active on the host:
    ```bash
    cat /etc/udev/rules.d/99-apple-dfu.rules
    # Should contain: SUBSYSTEM=="usb", ATTR{idVendor}=="05ac", MODE="0666"
    ```
*   Verify that your container image was built from the local `Dockerfile` rather than pulled from a standard repository. Check with:
    ```bash
    bin/recover-mac --check
    ```

---

## 2. TSS Error: `TSS server returned error code` / `Could not fetch ticket`

### Symptom:
The tool fails early in the signature extraction phase:
```text
Getting ApNonce in DFU mode...
Trying to fetch new SHSH blob
TSS server returned error code ...
Could not fetch ticket.
```

### Cause:
1. **No WAN/Internet connection**: The host cannot communicate with Apple's TSS validation servers (`gs.apple.com`).
2. **Unsigned macOS Firmware (IPSW)**: You are attempting to restore a macOS version that Apple is no longer signing. Apple Silicon Macs enforce strict signature verification, and Apple stops signing older macOS versions shortly after new releases.

### Solution:
*   Verify that your host has internet access: `ping gs.apple.com`.
*   Ensure you are using the latest signed macOS release (we recommend checking sites like `ipsw.me` to verify which versions are currently signed for your hardware identifier).

---

## 3. Communication Error: `Connection refused` on usbmuxd

### Symptom:
When the Mac transitions to Restore Mode (`05ac:1905`), the tool crashes with:
```text
Failed to connect to usbmuxd socket: Connection refused
Could not establish connection to com.apple.mobile.restored
```

### Cause:
The `usbmuxd` daemon is not running on the host system, or its socket `/var/run/usbmuxd` is inaccessible.

### Solution:
*   Start the usbmuxd daemon on your Linux host:
    ```bash
    sudo usbmuxd
    ```
*   Verify it is running:
    ```bash
    ps aux | grep usbmuxd
    ```

---

## 4. Device Hangs: Mac boots into fallback internal Recovery mode instead of Restore Mode

### Symptom:
After sending `iBEC`, the target Mac displays the Apple Logo but hangs, eventually dropping into a standard recovery screen asking for password activation, rather than entering Restore Mode.

### Cause:
**Split Session Attempt**: You attempted to run `recover.sh` when the Mac was *already* in Recovery mode from a previous failed run. The SecureROM only accepts a personalized bootloader sequence starting from a **clean DFU boot**.

### Solution:
1. Disconnect the USB-C cable.
2. Force shutdown the target Mac by holding the **Power button** for 15 seconds.
3. Perform the DFU button sequence to enter clean DFU mode (black screen).
4. Re-run:
   ```bash
   bin/recover-mac --restore
   ```
