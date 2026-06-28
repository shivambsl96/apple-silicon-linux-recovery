# m4-linux-recovery

[![MIT License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![GitHub Workflows](https://img.shields.io/badge/Build-Actions-green.svg)](.github/workflows/build.yml)

The definitive, automated Linux-only recovery toolkit to revive and restore Apple Silicon Macs (specifically tested on the M4 family including the MacBook Air `Mac16,12` / `j713ap`) without needing a secondary Mac.

This repository packages a containerized build toolchain resolving the critical container-to-host hotplug limitations that typically cause restores to hang or time out.

---

## The Problem (Why Standard Tools Fail on Linux)

When restoring an Apple Silicon Mac, the device transitions through multiple states, causing the USB connection to repeatedly disconnect and re-enumerate with new Product IDs:
1. **Port DFU Mode** (`05ac:f014`)
2. **SecureROM DFU Mode** (`05ac:1881`)
3. **iBoot Recovery Mode** (`05ac:1281`)
4. **macOS Installer Restore Mode** (`05ac:1905`)

Standard container environments (Docker/Podman) run in namespaces that cache USB major/minor node configurations at startup. When the Mac disconnects and reconnects as a new device, the container fails to capture the event. Additionally, standard `libusb` builds rely on a host udev daemon to receive hotplug signals, which is absent inside container namespaces.

## The Solution

This toolkit resolves these limitations through:
1. **Custom Libusb Build (`--disable-udev`)**: Recompiled `libusb` to bypass udev event listeners and fall back to native `inotify` polling on the `/dev/bus/usb` directory. This delivers instant USB hotplug signaling inside containers.
2. **Orchestrated Wrapper CLI**: Automates host environment checks, monitors USB state changes, configures background `usbmuxd` socket tunnels, and runs container runtimes with direct `/dev/bus/usb` mounting.

---

## Getting Started

### 1. Prerequisites

*   A Linux host (Bazzite, Fedora, Ubuntu, Arch, etc.) with Docker or Podman installed.
*   A high-quality USB-C data-sync cable.
*   **The target Mac must be connected to the LEFT-REAR USB-C port** (the primary controller port handling the DFU bootstrap).

### 2. Clone the Repository
```bash
git clone https://github.com/yourusername/m4-linux-recovery.git
cd m4-linux-recovery
```

### 3. Configure udev Permissions on Host
To allow non-root users and container runtimes to write to the re-enumerated USB nodes:
```bash
echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="05ac", MODE="0666"' | sudo tee /etc/udev/rules.d/99-apple-dfu.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
```

### 4. Download macOS Restore IPSW
Download the matching macOS restore IPSW package. We recommend **macOS Sequoia 15.6.1 (Build 24G90)**:
```bash
bin/recover-mac --download
# Drop the downloaded .ipsw file directly into the repository root directory.
```

---

## Interactive Restore Execution

### Step 1: Pre-Flight Environment Validation
```bash
bin/recover-mac --check
```

### Step 2: Put Target Mac into DFU Mode
1. Fully power down the target Mac (hold the **Power button** for 15 seconds).
2. Connect the USB-C cable from the Linux host to the **left-rear USB-C port** of the target Mac.
3. Hold: **Power Button** + **Left Control** + **Left Option** + **Right Shift**.
4. Keep holding all keys for exactly **10 seconds**.
5. Release the three keys (Ctrl, Option, Shift), but **keep holding the Power button** for another **10 seconds**.
6. Release the Power button. The screen on the target Mac must remain black.

Confirm DFU detection on your host:
```bash
bin/recover-mac --detect
```

### Step 3: Run the Restore Process
```bash
bin/recover-mac --restore
```
The CLI will build the toolchain container, prompt for your final erasure approval (`YES`), and proceed to flash the NAND partitions.

---

## In-Depth Documentation

For advanced features and deep dives, consult:
*   [Architecture Design Overview](docs/architecture.md)
*   [Troubleshooting Guide](docs/troubleshooting.md)
*   [FAQ](docs/faq.md)
*   [Contributing Guide](CONTRIBUTING.md)

---

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
