# MMO Roadmap

This roadmap separates implemented behavior from planned work. A feature must not be described as implemented until code and tests demonstrate it.

## Phase 0 — Repository foundation

- [x] Establish project README and naming.
- [x] Add safe example configuration.
- [x] Add local runtime-data exclusions.
- [x] Add architecture, security and change documentation.

## Phase 1 — Local process monitoring

- [x] First-run configuration creation.
- [x] Separate event and error directories.
- [x] TSV append logging with field sanitization.
- [x] Initial WMI process start/stop event subscriptions.
- [x] Best-effort PID, parent PID, executable path and command-line collection.
- [x] Heuristic warning for configured user-writable paths.
- [ ] Validate behavior on Windows 10 and Windows 11.
- [ ] Add automated tests and sample log fixtures.
- [ ] Add log rotation and retention controls.

## Phase 2 — Process inventory and startup audit

- [ ] Process snapshot and process-tree view.
- [ ] Startup registry inventory (Run / RunOnce), read-only.
- [ ] Scheduled task inventory, read-only.
- [ ] Service inventory with image path and signer metadata.
- [ ] Digital-signature and file-hash reporting.

## Phase 3 — Network visibility

- [ ] Map TCP connections and listening ports to process IDs.
- [ ] Separate loopback, private LAN and public destinations.
- [ ] Establish per-process baselines before anomaly alerts.
- [ ] Document limits of MITM detection; do not claim detection from traffic volume alone.

## Phase 4 — Deeper host inspection

- [ ] Loaded module inventory and signer/path metadata.
- [ ] Research safe memory-region and thread inspection.
- [ ] Evaluate privilege requirements and compatibility.
- [ ] Build a disposable-VM test plan before enabling advanced inspection.

## Phase 5 — Response controls

- [ ] Interactive prompt mode.
- [ ] Pause/resume controls.
- [ ] Explicit allowlist/blocklist policy format.
- [ ] Optional process termination only after confirmation and evidence capture.
- [ ] No silent deletion or automatic destructive action.

## Phase 6 — Integrations

- [ ] Optional webhook support with explicit opt-in.
- [ ] Telegram notifications with secrets stored outside the repository.
- [ ] Retry, timeout, redaction and delivery audit controls.
- [ ] Remote mode remains disabled by default.

## Separate future project — ESP32 companion

- [ ] Define threat model and hardware role.
- [ ] Authenticate devices and protect update channels.
- [ ] Document DNS filtering limitations, including DoH and DoT.
- [ ] Keep ESP32 firmware and Windows host agent as separately testable components.
