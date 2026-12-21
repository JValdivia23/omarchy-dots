# Omarchy `PluginShellApi` Does Not Expose `shell.json` `plugins[]` Settings

- **ID**: `21-omarchy-plugin-shell-config-fallback`
- **Category**: `System`
- **Hardware / Target**: `Universal (Omarchy)`
- **Severity**: `Warning`

---

## Symptom
A third-party Omarchy Quickshell plugin configured only under `"plugins"` in `~/.config/omarchy/shell.json` (not in `bar.layout`, e.g. `quickshell.spotify` when `jairo.spotify` owns the bar widget) ignores its saved settings and runs with hardcoded defaults.

For Quick Spotify, this caused `Service.qml` to treat `builtInReceiver` as `"On"` and `soloistReceiver` as `"Off"`. Starting playback then launched legacy `omarchy-spotify.service` (`librespot`), whose systemd `Conflicts=` immediately killed `quick-spotify-soloist.service`, leaving playback broken with `error audio key 0 1`.

## Root Cause
Omarchy injects a capability-scoped `PluginShellApi` (`/usr/share/omarchy/shell/services/PluginShellApi.qml`) as `shell` for third-party plugins. That facade exposes `shell.barConfig` (`config.bar`), **not** `shell.shellConfig` (`config.plugins`). Any plugin `configuredEntry()` lookup that reads only `shell.shellConfig` or `shell.barConfig` returns `null` whenever the plugin has no entry inside `bar.layout`.

## Solution & Fix
1. **Default dead receivers off:** In `JValdivia23/Quick-Spotify` (`9f5bd60`), defaulted `builtInReceiver` to `"Off"` across `manifest.json`, `Service.qml`, `Panel.qml`, and `standalone/shell.qml`, and guarded `startEngine()` / the Devices menu buttons so Soloist is started instead of legacy `omarchy-spotify.service`.
2. **Fallback `FileView` for `plugins[]` settings:** In `Service.qml`, added a read-only `FileView` watching `${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/shell.json` when `shell && !shell.shellConfig`, falling back to its `plugins[]` entry in `configuredEntry()`.
3. **Runtime recovery if legacy daemon ever starts:**
```bash
systemctl --user stop omarchy-spotify.service
systemctl --user start quick-spotify-soloist.service
```

## Verification
- `omarchy plugin validate ~/.config/omarchy/plugins/quickshell.spotify` passes.
- `scripts/test-quickshell.sh`, `qmltestrunner` (191/191), and `tests/test-scripts.sh` pass, including regression assertions in `tests/integration/AppSmoke.qml`.
- `systemctl --user is-active quick-spotify-soloist.service` returns `active` and `omarchy-spotify.service` remains `inactive`.

## Related References
- [`references/config-paths.md`](../config-paths.md)
- [`15-shell-plugin-cached-reloads.md`](15-shell-plugin-cached-reloads.md)
