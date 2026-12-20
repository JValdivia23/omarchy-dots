# ARM64 Discord Phoenix Channel Manifests & FEX 4K Fallback

- **ID**: `02-macbook-arm64-discord-phoenix-channel`
- **Category**: `System`
- **Hardware / Target**: `MacBook Pro (16-inch, M4 Pro) / Arch Linux ARM (aarch64)`
- **Severity**: `Warning`

---

## Symptom
- Official Arch Linux ARM repositories (`extra`) do not carry `discord`, and Discord's legacy Electron Linux installer (`arch=arm64`) returns HTTP 400.
- Querying Discord Phoenix's `stable`, `ptb`, or `canary` update manifests for `platform=linux&arch=arm64` returns HTTP 500 (`could not build manifest`).
- The only published `linux/arm64` build (`development` `2.0.2`, built `2026-12-02`) launches natively on M4 Pro but immediately displays **"Build expired — This build has expired. Please update to the latest version."**
- Invoking `FEX` or `FEXBash` directly under the default 16 KiB Apple Silicon page size fails with `<jemalloc>: Unsupported system page size`.

## Root Cause
1. Discord is actively publishing fresh `linux/x64` Phoenix `stable` builds (e.g. `2.0.101989`, built `2026-12-18`), while `linux/arm64` `stable` is not yet published and the `arm64` `development` build (`2.0.2`) has passed its built-in dev-build expiry window.
2. On Apple Silicon running `linux-aurora` with `user4k=on`, default userspace processes run at 16 KiB pages; `FEX` requires entering 4 KiB user-page mode first via `/usr/bin/userpages 4k`.
3. Official unpatched Phoenix builds also require an active **Discord Nitro Early Access** entitlement to sign in.

## Solution & Fix
The `macbook` profile provides a SHA-256 verified user-space installer and architecture-aware launcher under `profiles/macbook/`:
- `discord-phoenix-update` (`~/.local/bin/discord-phoenix-update`):
  - On `aarch64`, checks official `linux/arm64` **`stable`** first (so it automatically migrates to native `arm64` once Discord ships `arm64` `stable`), and otherwise downloads official `linux/x64` **`stable`** (`2.0.101989`).
  - Verifies `package_sha256`, atomically unpacks the brotli `.distro` archive into `~/.local/opt/discord-phoenix`, records `.version`/`.channel`/`.arch`, and syncs hicolor icons to `~/.local/share/icons/hicolor/`.
- `discord-phoenix` (`~/.local/bin/discord-phoenix`):
  - Resolves `bin/discord-phoenix` (or `discord-packaging.json` fallback).
  - Runs native `arm64` builds directly, or launches `x64` builds via `userpages 4k FEX <binary> "$@"`.
- `com.discord.libdiscord.desktop`: Desktop launcher entry kept alongside Omarchy's preinstalled `Discord.desktop` web app.
- `brotli` added to `profiles/macbook/packages.txt` and automatic install hook added to `profiles/macbook/setup.sh`.

```bash
# Install or check for updates (automatically switches to native arm64 once stable ships)
discord-phoenix-update

# Force reinstall or explicitly target a channel/arch
discord-phoenix-update --force --arch x64 --channel stable
```

## Verification
- `userpages 4k FEXBash -c 'uname -m && getconf PAGESIZE'` reports `x86_64` and `4096`.
- `discord-phoenix-update` downloaded and SHA-256 verified `x64/stable` `2.0.101989` (built `2026-12-18`).
- `discord-phoenix` initialized under FEX (`target_triple=x86_64-unknown-linux-gnu`, `process_arch=x86_64 native_arch=aarch64`) cleanly.

## Related References
- [`profiles/macbook/setup.sh`](../setup.sh)
- [`profiles/macbook/packages.txt`](../packages.txt)
- [`01-macbook-arm64-steam-fex-and-dota2.md`](01-macbook-arm64-steam-fex-and-dota2.md)
