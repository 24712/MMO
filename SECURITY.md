# Security Policy

## Supported scope

The current prototype targets Windows 10 and Windows 11. Compatibility and security behavior are not yet guaranteed; testing is in progress.

## Reporting a vulnerability

Do not publish exploit details, credentials, personal data, or sensitive logs in a public issue. Use GitHub's private vulnerability reporting feature if it is enabled for this repository. Otherwise contact the repository owner privately.

## Safe-use principles

- Use the tool only on systems you own or are authorized to administer.
- Review the source before running it with elevated privileges.
- Treat warnings as leads for investigation, not definitive malware detection.
- Keep local logs private; they may contain usernames, executable paths and command-line arguments.
- Never commit `config.json`, tokens, private webhook URLs, or machine-specific logs.
- Do not add automatic Defender exclusions or hidden persistence.
- Test changes in a disposable virtual machine before use on a primary system.

## Current limitations

The initial release is monitoring-only. It does not provide complete antivirus, EDR, ransomware prevention, memory-forensics, or MITM-detection capabilities.
