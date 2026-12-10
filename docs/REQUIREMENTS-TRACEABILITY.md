# Requirements Traceability

This document maps the supplied project briefs to the current repository. It distinguishes implemented behavior from planned research.

| Requirement | Current repository evidence | Status |
|---|---|---|
| Local Windows monitoring utility; not a full antivirus/EDR | README and architecture | Documented |
| First-run local config and log folders | Main PowerShell script | Initial implementation |
| Process NEW/EXIT events | WMI subscriptions | Initial implementation; Windows validation pending |
| PID, parent PID, path and command line | CIM metadata lookup | Best effort |
| Suspicious writable-path warning | Configurable path fragments | Basic heuristic only |
| Five-column TSV logs | Main script | Implemented; automated tests pending |
| Blocklist and whitelist JSON | Example schemas | Examples added; enforcement not implemented |
| Startup, task and service inventory | scripts/ReadOnly-System-Audit.ps1 | Read-only inventory added |
| Process tree and extended telemetry | Roadmap | Planned |
| DLL, memory-region and thread inspection | Roadmap | Research/planned |
| TCP mapping and network anomaly detection | Roadmap | Planned |
| Rapid file-change / ransomware behavior | Roadmap | Planned |
| Interactive stop/pause response | Roadmap | Planned; no automatic termination |
| Webhook / Telegram / n8n | Roadmap | Planned; no remote transfer |
| ESP32 companion and DNS filtering | Roadmap | Separate future work |

## Interpretation rules

- A requirement in a source brief is not evidence that the feature exists in code.
- A suspicious path, unsigned file, open port, or unusual resource value is an investigation lead, not a malware verdict.
- Memory inspection needs a threat model, privilege analysis, compatibility matrix and controlled tests.
- Remote telemetry requires explicit opt-in, field-level redaction, transport security and delivery audit logs.
- Process termination, quarantine, firewall changes and deletion must be separate, confirmed response actions.
