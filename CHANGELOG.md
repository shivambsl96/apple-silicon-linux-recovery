# Changelog

All notable changes to the **m4-linux-recovery** project will be documented in this file. The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/) and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-06-29

### Added
- First public release of the M4 Linux Mac Recovery tool.
- Automated Dockerfile compiling udev-disabled `libusb` and the complete `libimobiledevice`/`idevicerestore` stack from upstream Git HEAD.
- Environment checks (`check-env.sh`) validating OS requirements, udev permissions, and container engines.
- USB port-scanning client (`detect-device.sh`) identifying Port DFU, DFU, Recovery, and Restore states.
- Interactive orchestration restore client (`recover.sh`) with state resume checkpoints.
- Friendly CLI runner wrapper (`bin/recover-mac`).
- Detailed technical specs on USB polling, and TSS signatures under `docs/`.
