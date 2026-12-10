# Operations and Safe Use

## Run the monitor

From Windows PowerShell 5.1 or later, in the repository directory:

    .\FT-Monitor-Defender.ps1

Review the local setup prompt, then select **Start monitoring**. Use Ctrl+C to stop.

## Run the read-only inventory

    .\scripts\ReadOnly-System-Audit.ps1

The script exports CSV inventories for startup commands, scheduled tasks and services under reports/. It does not disable tasks, stop services, edit registry values or delete files.

## Local runtime data

- config.json: machine-local settings; never commit it.
- logs/: monitoring events.
- errors/: application errors.
- reports/: optional inventory exports. These may contain usernames, paths and command lines; treat them as private.

## Configuration examples

The blocklist and whitelist example files document future data shapes; they are not active enforcement controls in this release.

## Limitations

- Test on a disposable Windows 10/11 VM before relying on it.
- Metadata may be unavailable for protected or short-lived processes.
- Command lines and paths can contain sensitive information.
- No remote upload, automatic blocking, process termination, quarantine, Defender exclusion, scheduled persistence or self-signing is performed.
