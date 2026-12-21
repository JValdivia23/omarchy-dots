# Omarchy System `ConnectTimeout 10` Breaks Interactive SSH `ProxyJump`

- **ID**: `20-omarchy-ssh-connecttimeout-proxyjump`
- **Category**: `System / Network`
- **Hardware / Target**: `Universal (Omarchy)`
- **Severity**: `Warning`

---

## Symptom
Connecting to an SSH host configured with `ProxyJump` (especially when the jump host requires manual password entry, 2FA/Duo approval, or a slow login-node handshake) aborts after ~10 seconds without completing login:

```text
Connection timed out during banner exchange
Connection to UNKNOWN port 65535 timed out
```

Meanwhile, connecting directly to the jump host works normally, and connecting to the target from inside the jump host also works.

## Root Cause
Omarchy installs a system-wide OpenSSH client drop-in at `/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf`:

```sshconfig
Host *
  ServerAliveInterval 15
  ServerAliveCountMax 3
  ConnectTimeout 10
```

OpenSSH applies `ConnectTimeout` on the destination host to the entire banner exchange across `ProxyJump` (`ssh -W`). When there is no already-open `ControlMaster` socket to the jump host, that 10-second timer includes connecting to the jump host, authenticating interactively (password/2FA), and forwarding the connection to the target's SSH banner. Unlike macOS (where `ConnectTimeout` defaults to `0` / disabled), any jump handshake exceeding 10 seconds is terminated with `UNKNOWN port 65535` (OpenSSH's label for piped proxy connections).

## Solution & Fix
Do not edit `/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf` directly (it is managed by Omarchy). OpenSSH evaluates `~/.ssh/config` (and its `Include`d files) before `/etc/ssh/ssh_config`, using first-value-wins semantics.

Add `ConnectTimeout 0` to any `Host` block that uses `ProxyJump` (in your user SSH config or `~/.ssh/config.local`):

```sshconfig
Host internal-host
  HostName <target-address>
  ProxyJump jump-host.example.edu
  ConnectTimeout 0
```

This disables the 10-second banner timeout on `ProxyJump` hosts while keeping Omarchy's 10-second fast-fail intact for direct connections.

```bash
# One-off test without editing config:
ssh -o ConnectTimeout=0 internal-host
```

## Verification
Inspect the effective OpenSSH configuration for both the proxied host and a direct host:

```bash
ssh -G internal-host | grep -E '^(proxyjump|connecttimeout) '
# Expected:
# connecttimeout 0
# proxyjump jump-host.example.edu

ssh -G jump-host.example.edu | grep '^connecttimeout '
# Expected:
# connecttimeout 10
```

Confirm a cold connection (after closing any persisted `ControlMaster` socket with `ssh -O exit jump-host.example.edu`) completes password/2FA authentication cleanly without timing out at 10 seconds.

## Related References
- [`references/config-paths.md`](../config-paths.md)
- `/etc/ssh/ssh_config.d/20-omarchy-keepalive.conf`
