# MMO Architecture

## 1. Purpose

MMO (FT Monitor Defender) is a local Windows host-monitoring and alerting utility. Its initial implementation prioritizes process lifecycle visibility and durable local event logs.

It is not intended to replace Microsoft Defender, a commercial antivirus product, an EDR platform, or a network firewall.

## 2. Initial data flow

```text
Windows WMI process events
          |
          v
PowerShell event handler
          |
          +----> optional Win32_Process metadata lookup
          |
          v
basic path heuristic
          |
          v
TSV event writer ----> logs/
          |
          +-----------> errors/ (application failures only)
```

## 3. Modules

| Module | Responsibility | Initial state |
|---|---|---|
| Setup | Create local folders and config | Implemented |
| Process monitor | Receive process start/stop notifications | Initial implementation |
| Metadata collector | Read PID, parent PID, path and command line | Best effort |
| Path heuristic | Flag configured user-writable paths | Basic warning |
| Event writer | Append sanitized TSV rows | Implemented |
| Response engine | Stop, quarantine or delete | Not implemented |
| Network monitor | Map network connections to processes | Planned |
| Memory inspection | DLL, memory regions and thread analysis | Research/planned |
| Remote integrations | Webhook / Telegram / n8n | Planned; disabled |

## 4. Log schema

Every row contains five columns:

1. Timestamp
2. Level
3. Source
4. Target
5. Details

The Target and Details values are quoted. Tabs and line breaks in dynamic values are replaced with spaces, and embedded quotes are doubled.

## 5. Safety boundaries

- Alerts are heuristic indicators, not malware verdicts.
- The initial monitor does not kill processes or delete files.
- The initial monitor does not create scheduled tasks or hidden startup persistence.
- The initial monitor does not alter Defender settings or execution policy.
- No telemetry is uploaded to a remote service.
- Configuration and runtime logs are local and excluded from Git.

## 6. Known limitations

- WMI event delivery and metadata availability vary by Windows version and permissions.
- A process can exit before its metadata is queried.
- Some protected processes may not expose path or command-line data.
- A suspicious directory is not inherently malicious; legitimate applications also run from these locations.
- This prototype has not yet been validated across a Windows version matrix.
