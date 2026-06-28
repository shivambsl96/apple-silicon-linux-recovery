# Contributing Guidelines

Thank you for your interest in improving the **m4-linux-recovery** project! We welcome contributions of all forms, including bug reports, documentation updates, script enhancements, and feature requests.

## Code of Conduct

By participating in this project, you agree to abide by the terms of our [Code of Conduct](CODE_OF_CONDUCT.md).

## Getting Started

1. **Fork the Repository**: Create a personal fork on GitHub.
2. **Clone Locally**: Clone your fork to your local Linux testing environment.
3. **Create a Topic Branch**: Use descriptive names, e.g., `feature/resilient-ipsw-checks` or `fix/udev-permissions`.
4. **Develop & Verify**:
   * Make your edits.
   * Run the test suite or local script checks:
     ```bash
     ./scripts/check-env.sh
     ```
   * Build the Docker image locally:
     ```bash
     docker build -t m4-linux-recovery .
     ```
5. **Commit & Push**: Commit with clear, descriptive messages. Push to your fork.
6. **Submit a Pull Request**: Target the `main` branch of the upstream repository.

## Developing Scripts

When modifying any automation script inside the `scripts/` directory:
- Adhere strictly to ShellCheck rules (avoid dynamic variables without quoting, prevent raw evaluations).
- Do not automate destructive commands without explicitly calling the confirmation routine in `scripts/recover.sh`.
- Maintain POSIX compatibility where appropriate, or stick to robust Bash features.

## Reporting Bugs

Please use the [Bug Report template](.github/ISSUE_TEMPLATE/bug_report.md) when opening issues. Make sure to attach the sanitized outputs from:
- `bin/recover-mac --detect`
- `bin/recover-mac --logs`
