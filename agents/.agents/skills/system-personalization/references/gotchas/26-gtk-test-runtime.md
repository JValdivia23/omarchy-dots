# Give isolated GTK tests a private runtime directory

- **ID**: `26-gtk-test-runtime`
- **Category**: System / Wayland
- **Hardware / Target**: Universal (Linux)
- **Severity**: Warning

---

## Symptom
After a second graphical session runs under `dbus-run-session`, the desktop accessibility service can appear active while new clients get `Connection refused` at the AT-SPI socket.

## Root Cause
An isolated D-Bus session can still share the desktop's `XDG_RUNTIME_DIR`. A second accessibility launcher can replace the live socket path. Changing `HOME` and `TMPDIR` alone leaves that path shared.

## Solution & Fix
Create a mode `0700` runtime directory for the test and its child processes. Use a private display or pass the Wayland socket as an absolute path when the test needs the existing display. Disable accessibility for tests that do not exercise it. Keep desktop tests that require the real session on its existing D-Bus connection.

```bash
runtime=$(mktemp -d "${TMPDIR:-/tmp}/gtk-test.XXXXXXXX") || exit 1
XDG_RUNTIME_DIR="$runtime" GTK_A11Y=none dbus-run-session -- "$@"
```

Wait for the isolated helpers to stop before removing the private directory. If the desktop socket was replaced, confirm the failure and coordinate with anyone using assistive tools before running `systemctl --user restart at-spi-dbus-bus.service` in the affected session.

## Verification
Query `org.a11y.Bus.GetAddress` at `/org/a11y/bus` on the desktop session bus. Confirm a new client can connect to the returned address, query the accessibility registry and read the test window's controls. Check that the original accessibility preference remains unchanged.

## Related References
- `man 1 dbus-run-session`, `man 7 file-hierarchy`
- [Configuration paths](../config-paths.md)
