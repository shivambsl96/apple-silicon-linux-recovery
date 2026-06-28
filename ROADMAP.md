# Project Roadmap

This document outlines the milestones and upcoming feature developments planned for **m4-linux-recovery**.

---

## Short-Term Milestones (v1.1.0)
- [ ] **CDC EEM/NCM Network Checks**: Automate scanning of host network interfaces inside `check-env.sh` to ensure the Linux kernel has CDC Ethernet modules loaded during Restore Mode proxying.
- [ ] **Multi-Arch Container Builds**: Compile the container toolchain against `linux/arm64`, enabling users to recover bricked Apple Silicon Macs from other ARM64 Linux machines (e.g. Raspberry Pi 5 or Asahi Linux).
- [ ] **Automatic IPSW Discovery**: Enhance `bin/recover-mac --download` to query the `ipsw.me` API for the target model and automatically retrieve the direct CDN download URL of the currently signed release.

---

## Medium-Term Milestones (v1.2.0)
- [ ] **Enhanced DFU State Polling**: Build a background listener wrapper daemon that monitors USB bus changes and alerts the user audibly or visually the exact second the Mac shifts from Port DFU to active DFU mode.
- [ ] **Local Signature Caching**: Add local cache mapping for SHSH tickets (`.shsh2` / `.shsh` files) to allow offline signature validation checks during dry runs.

---

## Long-Term Vision (v2.0.0)
- [ ] **GUI Front-End**: Create a clean, native GTK/Qt desktop application interface showing recovery stage bars, device connectivity models, and interactive tutorials.
- [ ] **Linux Distribution Packaging**: Build native packages (`.deb`, `.rpm`, Flatpak, AUR) wrapping the compiled binaries to completely remove container runtime dependency requirements.
- [ ] **Community Hardware Matrix**: Build an open database where users can report their successful recovery sessions (host kernel, Mac model, cable type) to identify compatibility trends.
