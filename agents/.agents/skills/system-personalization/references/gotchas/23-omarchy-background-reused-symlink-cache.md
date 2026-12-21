# Reused Background Symlink Path Snaps Back to Cached Wallpaper

- **ID**: `23-omarchy-background-reused-symlink-cache`
- **Category**: `Display`
- **Hardware / Target**: `Universal`
- **Severity**: `Warning`

---

## Symptom

When switching wallpapers with `omarchy-aether` between two images that share the same file extension (e.g., `.jpg` → `.jpg`), the theme colors, symlinks, and `owe status` update normally, and the new wallpaper briefly wipes in during the transition—but the desktop snaps right back to the previous cached wallpaper the moment the transition animation finishes.

## Root Cause

An interaction between `omarchy-aether` and Omarchy `4.6.0`'s `/usr/share/omarchy/shell/plugins/background/Background.qml`:

1. `omarchy-aether`'s `ThemeInstaller::stage()` previously wrote every staged wallpaper to the same filename `backgrounds/current.<ext>`, so consecutive same-extension selections shared the identical path `~/.local/state/omarchy/current/theme/backgrounds/current.<ext>`.
2. During `themeTransition`, `Background.qml` calls `requestNativeSize(finalPath)`, which returns early whenever `nativeSizes[path]` is already populated. Because `pruneNativeSizes()` preserves `displayedBackground`, the `seenPathSignatures` check inside `sizeProbe` never re-runs for an unchanged path.
3. Consequently, `reloadVersion` stays unchanged, `nativeSizes[finalPath]` keeps the old dimensions, the temporary transition overlay (`cache: false`) unmounts at the end of the wipe, and the base `BackgroundMedia` (`cached: true`) keeps displaying the old `QQuickPixmapCache` entry.

## Solution & Fix

Give each staged wallpaper a deterministic, identity-keyed filename in `~/Projects/omarchy-aether/src/themeinstaller.cpp` (`backgrounds/current-<sha256-12>.<ext>`, hashing canonical path, file size, and mtime in milliseconds), avoiding edits to read-only `/usr/share/omarchy/`:

- Updated `src/themeinstaller.cpp` (`ThemeInstaller::stage`) to include `QCryptographicHash` and `QDateTime` and derive `current-<digest>.<ext>` (omitting the dot when a file has no suffix).
- Updated `tests/aether_tests.cpp` (`stagingPreservesAnImageFromTheDirectoryBeingReplaced`) and added `stagingGivesDifferentWallpapersDistinctNames` covering distinct same-extension paths, determinism, and in-place replacement.
- Bumped `pkgrel` to `2` in `pkgbuild/PKGBUILD`, rebuilt with `makepkg -f`, and installed `omarchy-aether 0.2.0-2` via `pkexec pacman -U`.

For an immediate visual refresh without rebuilding or restarting the shell:

```bash
omarchy-shell background setInstant "$HOME/.local/state/omarchy/current/theme/backgrounds/current.jpg"
```

## Verification

```bash
cd ~/Projects/omarchy-aether && ./bin/test
pacman -Q omarchy-aether
```

- Confirmed `Totals: 44 passed, 0 failed, 0 skipped, 0 blacklisted`.
- Confirmed `omarchy-aether 0.2.0-2` is installed.
- On the next wallpaper selection through `omarchy-aether`, `~/.local/state/omarchy/current/theme/backgrounds/` contains `current-<12hex>.<ext>`, giving `Background.qml` a fresh path and bypassing the stale `QQuickPixmapCache` entry.

## Related References

- [`12-native-wallpaper-picker-identity.md`](12-native-wallpaper-picker-identity.md)
- [`02-omarchy-read-only-safety.md`](02-omarchy-read-only-safety.md)
- [`references/config-paths.md`](../config-paths.md)
