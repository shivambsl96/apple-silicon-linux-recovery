# Frequently Asked Questions (FAQ)

### Q: Which Mac models are supported by this toolkit?
**A:** This toolkit is verified for **all Apple Silicon Macs** (M1, M2, M3, M4, and newer chips) including the MacBook Air, MacBook Pro, Mac mini, Mac Studio, and Mac Pro.

---

### Q: Can I perform a restore completely offline?
**A:** **No.** Apple Silicon Macs enforce strict secure boot validation. During the restore, the device queries its internal SecureROM components and contacts Apple's TSS verification servers to obtain personalized cryptographic signatures (APTickets) for the bootloaders. Without active internet access on the Linux host, the restore will fail.

---

### Q: Does this utility require root permissions?
**A:** No, provided that you install the recommended host udev rule `/etc/udev/rules.d/99-apple-dfu.rules` which grants write access (`0666`) to Apple USB vendor ID `05ac` devices. This enables rootless container runners (like rootless Podman/Docker) to interact with the USB bus. However, we recommend privileged mapping to avoid namespace conflicts.

---

### Q: Can I downgrade my macOS version using this tool?
**A:** You can only install macOS versions that are **currently signed by Apple**. Apple typically signs the latest public release. If you attempt to restore an older macOS version that is no longer signed, the Apple TSS servers will reject the personalization request, and the restore will abort.

---

### Q: What is the difference between Port DFU and SecureROM DFU?
**A:**
*   **Port DFU Mode (`05ac:f014`)**: A low-level hardware fallback state that occurs when the system controller is unresponsive. It requires an initial bootstrap payload (`Ace3Binary`) to initialize the main controller.
*   **SecureROM DFU Mode (`05ac:1881`)**: The primary software DFU mode where the SecureROM is active and waiting for a signed bootloader payload (`iBSS`).

This toolkit automatically detects both states and handles the progression seamlessly.

---

### Q: Will this utility erase my files?
**A:** Yes, the default workflow uses the `-e` (erase) command line switch to re-partition and format the internal NAND storage. This is necessary to clear corrupted boot variables and secure vaults. Make sure you have backups before starting.
