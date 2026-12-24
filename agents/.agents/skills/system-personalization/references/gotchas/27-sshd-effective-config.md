# Check OpenSSH option names across versions

- **ID**: `27-sshd-effective-config`
- **Category**: System / Security
- **Hardware / Target**: Universal (OpenSSH)
- **Severity**: Info

---

## Symptom
`sshd -t` passes but a script reports that every required authentication option is missing from `sshd -T`.

## Root Cause
OpenSSH 10.6p2 prints keywords such as `PasswordAuthentication` in mixed case. Scripts matching only `passwordauthentication` miss those lines.

## Solution & Fix
Use the effective configuration for the intended connection. Normalize only the keyword. Preserve case in paths, account names and other values, and allow for repeated keywords.

```bash
sshd -T -f "$config" -C "$connection" | awk 'tolower($1) == "passwordauthentication" {print $2}'
```

## Verification
Check the exit status of `sshd -T` separately or use `pipefail`. Compare the reported value with the intended policy. Test the authorized login and confirm that the server rejects the same connection without the required key.

## Related References
- `man 8 sshd` (`-T`, `-C`), `man 5 sshd_config`
- [Configuration paths](../config-paths.md)
