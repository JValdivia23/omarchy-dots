# FEX stack overflow on 16 KiB pages: Median XL and NFSMW

- **ID**: `03-macbook-arm64-fex-16k-windows-games`
- **Category**: `System`
- **Hardware / Target**: `MacBook Pro M4 Pro, Arch Linux ARM, 16 KiB kernel pages`
- **Severity**: `Warning`

---

## Symptom

Diablo II: Median XL freezes on the cathedral before the menu appears. Audio and GPU workers can stay alive after the main thread dies. Need for Speed: Most Wanted (2005) can lose its window with the same Wine `virtual_setup_exception stack overflow` error. Check `ps -L -C Game.exe,speed.exe -o pid,lwp,stat,comm` for a `Z` main thread.

## Root Cause

The WOW64 FEX build in `GE-Proton11-19-aarch64` (`FEX-2612-49-g8d41b19`) assumes 4096-byte guards around its call/return stack. On this 16384-byte host, the first guard fault could escape FEX and recur in `KiUserExceptionDispatcher` until Wine exhausted the stack. The builtin DLL comes from the runner. Replacing only the prefix copy failed in testing.

Two independent problems remained after fixing the guards:

- Median XL's D2GL calls `exit(0)` during process detach. Returning from detach exposed a second wait: the graphics destructor waits indefinitely for a render thread Wine has already stopped.
- NFSMW could fault at `speed.exe` address `0082D5F1` during startup or race loading. The single-core setting below worked across repeated races. The exact cause of that fault is unconfirmed.

## Solution & Fix

1. Keep Steam's runner intact. Both installed launchers default to `PROTONPATH="$HOME/Games/.runners/GE-Proton11-19-aarch64-16k"` and `FEX_SMCCHECKS=full`. Use native `umu-run` with separate `~/Games/.prefixes/` directories.
2. The private runner is a Btrfs reflink copy with a modified `files/lib/wine/aarch64-windows/libwow64fex.dll`. Its allocation, release and fault bounds use 16 KiB guards around the same 4 MiB usable stack.
3. Median XL uses `-3dfx -fullscreen true` with its local `glide3x.dll`. The patched DLL returns success after `timeEndPeriod(1)` and waits at most 100 ms per GPU semaphore in `Context::~Context`. Keep the existing Fog.dll workaround, `PROTON_NO_D7VK=1` and `ddraw=n,b`.
4. NFSMW uses `PROTON_CPU_TOPOLOGY=1:6` (one performance core on this machine) and `dinput8=n,b`. Its Widescreen Fix has `FixHUD = 1` and `HudWidescreenMode = 0`: the latter's 16:9 layout clips the map, speedometer and standings on this panel.

The local helper accepts only the two tested original DLL hashes and writes to a new file. To reproduce the outputs for comparison, use a private staging directory:

```bash
backup="$HOME/.local/state/omarchy/agent-backups/20261221-130006.qo567w2r"
runners="$HOME/Games/.runners"
stock="$HOME/.local/share/Steam/compatibilitytools.d/GE-Proton11-19-aarch64"
dll=files/lib/wine/aarch64-windows/libwow64fex.dll
stage=$(mktemp -d "$runners/verify.XXXXXXXX") || exit 1
python3 "$runners/medianxl-16k.py" "$stock/$dll" "$stage/libwow64fex.dll"
python3 "$runners/medianxl-16k.py" "$backup/glide3x.dll" "$stage/glide3x.dll"
cmp "$stage/libwow64fex.dll" "$runners/GE-Proton11-19-aarch64-16k/$dll"
cmp "$stage/glide3x.dll" "$HOME/Games/MedianXL/glide3x.dll"
```

After a game or runner update, test upstream behavior in a copied prefix first. Keep the helper's version checks intact. The backup also holds both pre-change launchers and prefixes plus `NFSMostWanted.WidescreenFix.ini`. Restoring a whole prefix can overwrite newer saves.

## Verification

- `getconf PAGESIZE` returns `16384`. Check `readlink -f ~/Games/.prefixes/{MedianXL,NFSMW}/drive_c/windows/system32/libwow64fex.dll` after launch. Both should resolve inside the private runner.
- Check the Median XL cursor and Single Player menu. On copied saves, verify town movement, Save and Exit, reload and Exit Diablo II. A copied Necromancer logged `InvalidIdException` at `D2TxtRecords.h:409` on load but continued through those checks.
- In NFSMW, skip alias creation for a temporary Quick Race. Check acceleration, steering, the full HUD and audio, then quit from the main menu with **Q**. Verify the launcher exits with status 0 and its game process is gone.

## Related References

- [FEX Windows call/return stack](https://github.com/FEX-Emu/FEX/blob/6fa382e582db374b49bcc3b348fbb125d098c602/Source/Windows/Common/CallRetStack.h)
- [D2GL detach](https://github.com/bayaraa/d2gl/blob/919df3528de5c5c1b41b326cf68821cd1981c42c/d2gl/src/app.cpp#L107-L115) and [graphics context cleanup](https://github.com/bayaraa/d2gl/blob/919df3528de5c5c1b41b326cf68821cd1981c42c/d2gl/src/graphic/context.cpp#L326-L345)
