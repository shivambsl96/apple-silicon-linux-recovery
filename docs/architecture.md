# Architecture Design, Boot States, and Recovery Diagrams

This document details the systems design, bootloader progression states, recovery timelines, and supported hardware specifications for **m4-linux-recovery**.

---

## 1. Apple Silicon Boot State Transitions

Restoring an Apple Silicon Mac requires booting several temporary operating systems and bootloader stages into the device's RAM. The target Mac transitions its USB controller profile four times, re-enumerating with distinct Product IDs:

```mermaid
stateDiagram-v2
    [*] --> Port_DFU : Power on with key combo
    Port_DFU --> SecureROM_DFU : Ace3Binary Bootstrap
    SecureROM_DFU --> Recovery_Mode : Upload iBSS Stage-1
    Recovery_Mode --> Restore_Mode : Upload iBEC Stage-2
    Restore_Mode --> macOS_Active : Flash NAND & Cryptographic Seal
    macOS_Active --> [*]

    state Port_DFU {
        note right of Port_DFU : VID:PID 05ac:f014\nROM Fallback Mode
    }
    state SecureROM_DFU {
        note right of SecureROM_DFU : VID:PID 05ac:1881\nSecureROM Active
    }
    state Recovery_Mode {
        note right of Recovery_Mode : VID:PID 05ac:1281\niBoot Stage-1 Running
    }
    state Restore_Mode {
        note right of Restore_Mode : VID:PID 05ac:1905\nVirtual CDC EEM/NCM Network Active
    }
```

---

## 2. System Recovery Flow Diagram

Below is the step-by-step orchestrator sequence managed by the wrapper toolchain and container engine:

```mermaid
sequenceDiagram
    participant User
    participant CLI as recover-mac (Host)
    participant Engine as Podman/Docker
    participant Mac as Target Mac
    participant TSS as Apple TSS Server

    User->>CLI: bin/recover-mac --restore
    activate CLI
    CLI->>CLI: Run check-env.sh (Rules & Net check)
    CLI->>Mac: Scan USB bus for DFU states (detect-device.sh)
    CLI->>Engine: Verify m4-linux-recovery image exists (builds if missing)
    CLI->>User: Display WARNING & Prompt for Erase Confirmation
    User-->>CLI: YES
    CLI->>Engine: Run container (mapping /dev/bus/usb)
    activate Engine
    Engine->>Mac: Query ECID & Nonce
    Engine->>TSS: Request SHSH Blob ticket over HTTP
    TSS-->>Engine: Return cryptographic ticket
    Engine->>Mac: Boot iBSS Stage-1 Bootloader
    Note over Mac: Mac resets to Recovery Mode (05ac:1281)
    Engine->>Mac: Boot iBEC Stage-2 Bootloader (display Apple Logo)
    Note over Mac: Mac resets to Restore Mode (05ac:1905)
    Engine->>Mac: Start Reverse Proxy (routing network packets)
    Engine->>Mac: Partition & format NAND storage
    Engine->>Mac: Flash Cryptex1 (SystemOS), Kernel & BaseSystem
    Engine->>Mac: Cryptex Seal (cryptographic sealing)
    Engine->>Mac: Trigger device reboot
    deactivate Engine
    CLI-->>User: Success: MacBook Air Setup Assistant active
    deactivate CLI
```

---

## 3. USB Communication Details

During the restore sequence, data transfer rates and USB hub protocols vary:

| Stage | Product ID | USB Speed Mode | Protocol | Description |
|---|---|---|---|---|
| **Port DFU** | `05ac:f014` | USB 2.0 (480 Mbps) | Custom DFU | Initial hardware bootstrap |
| **SecureROM DFU** | `05ac:1881` | USB 2.0 (480 Mbps) | Custom DFU | ROM query and iBSS upload |
| **iBoot Recovery** | `05ac:1281` | USB 2.0 (480 Mbps) | Apple Serial USBApl | iBEC upload and console log routing |
| **Restore Mode** | `05ac:1905` | USB 3.0 (5 Gbps / SuperSpeed) | CDC EEM/NCM Network | RAMDisk installer and network proxy |

---

## 4. Recovery Timeline

Typical timings observed during a successful restoration:

```text
0s ------------------- [ DFU Bootstrap ] ------------------- 10 seconds
                       - Upload Ace3Binary
                       - Re-enumerate to 05ac:1881
10s ------------------ [ Stage-1 (iBSS) ] ------------------ 5 seconds
                       - Request ticket from Apple TSS
                       - Upload iBSS payload (Mac resets)
15s ------------------ [ Stage-2 (iBEC) ] ------------------ 10 seconds
                       - Re-enumerate to Recovery Mode
                       - Upload iBEC (Apple Logo turns on)
25s ------------------ [ NAND Format ] --------------------- 15 seconds
                       - Partitioning disk, vault creations
40s ------------------ [ OS Flashing ] --------------------- 5-8 minutes
                       - Flash Cryptex1, Kernel, and BaseSystem
                       - Keep-alive reverse proxy routing
6m ------------------- [ Sealing & Reboot ] ---------------- 1 minute
                       - Cryptographic volume seal
                       - Reboot to Setup Assistant
```

---

## 5. Compatibility Matrices

### Supported Host Linux Distributions
*   **Fedora / Bazzite / Silverblue**: Fully supported (using Podman).
*   **Ubuntu / Debian**: Fully supported (using Docker).
*   **Arch Linux / SteamOS**: Fully supported (using Docker/Podman).

### Supported Target Mac Hardware
*   **M4 Series**: MacBook Air (`Mac16,12` / `j713ap` - tested successfully), MacBook Pro, Mac mini.
*   **M3 Series**: MacBook Air, MacBook Pro, iMac.
*   **M2 Series**: MacBook Air, MacBook Pro, Mac mini, Mac Studio, Mac Pro.
*   **M1 Series**: MacBook Air, MacBook Pro, Mac mini, Mac Studio, iMac.

### Supported macOS Target Releases
*   **macOS Sequoia (15.x)**: Fully supported (recommended build: 15.6.1).
*   **macOS Sonoma (14.x)**: Supported (provided the specific IPSW version is still signed by Apple's TSS servers).
*   **macOS Ventura (13.x)**: Supported (provided the specific IPSW version is still signed by Apple's TSS servers).

---

## 6. Known Unsupported Cases

*   **Charge-Only Cables**: Standard Apple charging cables that only support USB 2.0 power delivery without data lines will not register the device transitions. A high-quality USB-C data sync cable is required.
*   **SEP Hardware Failures**: Physical damage to the Secure Enclave Processor (SEP) or main system logic board will cause signature authorization checks to fail.
*   **Offline Restores**: Restores without an active internet connection on the Linux host are impossible, as Apple Silicon Macs require online personalized signatures from TSS servers.
