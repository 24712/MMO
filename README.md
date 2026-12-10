# FT Monitor Defender (MMO)

**FT Monitor Defender** is a modular, local-first Windows host-monitoring and security-alerting utility. The project is designed to observe system activity, record useful telemetry, and help a user investigate suspicious behavior.

> **Important:** MMO is not an antivirus, EDR, firewall replacement, or a guarantee of protection. The first release is a monitoring prototype. It does not silently block, terminate, quarantine, or delete anything.

## Project status

| Component | Status |
|---|---|
| PowerShell CLI entry point | Initial implementation |
| First-run local setup | Implemented |
| Process start/stop event monitoring | Initial implementation; requires testing on supported Windows versions |
| TSV event and error logs | Implemented |
| Suspicious-path heuristic | Basic warning only; not a malware verdict |
| Automatic process termination / file deletion | Not implemented |
| Memory injection and deep DLL inspection | Planned research |
| Network anomaly detection and MITM detection | Planned; not implemented |
| Telegram / Webhook / n8n integrations | Planned; disabled in this release |
| ESP32 companion / DNS filtering | Separate future work; not implemented |

## Requirements

- Windows 10 or Windows 11.
- Windows PowerShell 5.1 or later.
- Standard user permissions for basic process-event monitoring. Some process metadata may be unavailable without elevation.
- No third-party PowerShell modules are required by the initial monitor.

## Quick start

1. Download or clone this repository.
2. Open **Windows PowerShell** in the repository directory.
3. Run:

   ```powershell
   .\FT-Monitor-Defender.ps1
   ```

4. On first run, review the local setup notice and choose whether to create the local configuration.
5. Choose **Start monitoring** from the menu.
6. Press **Ctrl+C** to stop monitoring.

If the local execution policy prevents running the script, review your organization's policy and Microsoft's PowerShell execution-policy documentation. Do not blindly weaken the machine-wide policy.

## Local files

The application creates these files beside the script:

- `config.json` — local user configuration (ignored by Git).
- `logs\` — append-only monitoring event logs in TSV format.
- `errors\` — application error logs in TSV format.

`config.example.json` is a safe template intended for source control. Never commit credentials, bot tokens, private webhook URLs, or personal telemetry.

## Log format

TSV records use five columns:

`Timestamp    Level    Source    Target    Details`

Dynamic text is sanitized so tabs and line breaks cannot corrupt the row. Target and details fields are quoted.

## Safety model

- Monitoring and reporting come first; response actions require a separate, explicit design and user consent.
- This version only reports suspicious paths as heuristic warnings.
- No automatic Defender exclusions, hidden persistence, self-signing, startup task creation, or remote upload is performed.
- Treat all alerts as investigation leads, not proof of compromise.
- Run tests in a disposable Windows VM before relying on the tool.

## Repository layout

```text
MMO/
├── FT-Monitor-Defender.ps1
├── config.example.json
├── README.md
├── CHANGELOG.md
├── SECURITY.md
├── .gitignore
└── docs/
    ├── ARCHITECTURE.md
    └── ROADMAP.md
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Security policy](SECURITY.md)
- [Changelog](CHANGELOG.md)

## Naming

The documentation uses **FT Monitor Defender** as the project name and **MMO** as the repository/project short name. Earlier working labels included **AFT Sentinel** and **Mono Monitor Defender**.

## License

No open-source license has been selected yet. Until a license is added, standard copyright applies and reuse permissions should not be assumed.
