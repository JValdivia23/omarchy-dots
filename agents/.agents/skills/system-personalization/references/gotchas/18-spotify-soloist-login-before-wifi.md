# Spotify Soloist Can Attempt Login Before Wi-Fi Connects

- **ID**: `18-spotify-soloist-login-before-wifi`
- **Category**: System / Network
- **Hardware / Target**: Linux systems running Soloist as a systemd user service
- **Severity**: Warning

## Symptom

After boot, `spotify-soloist.service` is running and the receiver is discoverable on the LAN, but `soloist ctl status` shows `logged in: no`. Omarchy Spotify can browse the library but reports “No Spotify Connect device available” if the built-in receiver is off.

## Root Cause

Soloist attempted to restore its session before NetworkManager finished connecting Wi-Fi. It logged `login failed: make sure the API key is valid` and stayed running without a session. The unit's `After=network-online.target` runs in the user manager, where that target was not loaded; it could not wait for the system manager's network target.

## Solution & Fix

Compare the service and network timestamps to confirm this case:

```bash
journalctl --user -b -u spotify-soloist.service
journalctl -b -u NetworkManager --grep 'CONNECTED_GLOBAL'
```

The user unit in `~/dotfiles/core/.config/systemd/user/spotify-soloist.service` runs `nm-online --quiet --timeout=30` in `ExecStartPre`. This queries NetworkManager directly before launching Soloist. If there is still no connection after 30 seconds, the attempt fails and the existing restart policy retries five seconds later.

Reload the unit and restart it after changing the configuration:

```bash
systemctl --user daemon-reload
systemctl --user restart spotify-soloist.service
soloist ctl status
```

## Verification

`soloist ctl status` reports `logged in: yes`. During playback, `wpctl status` shows an active Spotify stream routed to the selected output.

## Related References

- [Configuration paths](../config-paths.md)
