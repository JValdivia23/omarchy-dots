# ARM64 Steam (`omarchy-steam-fex`) Missing `sdk64`/`sdk32` & Dota 2 Honeykrisp Shadow Artifacts

- **ID**: `01-macbook-arm64-steam-fex-and-dota2`
- **Category**: `Hardware / System / Display`
- **Hardware / Target**: `MacBook Pro (16-inch, M4 Pro) / Arch Linux ARM (macbook)`
- **Severity**: `Warning`

---

## Symptom
1. **x86-64 Linux Steam games under FEX fail Steam initialization**:
   - Dota 2 (and potentially other x86-64 Linux games running inside Steam Linux Runtime 3.0 `sniper` + FEX-Emu) logs repeated failures in `journalctl --user`:
     ```
     dlopen failed trying to load: /home/jairo/.steam/sdk64/steamclient.so: cannot open shared object file: No such file or directory
     [S_API] SteamAPI_Init(): Failed to load module '/home/jairo/.steam/sdk64/steamclient.so'
     ```
   - Without `SteamAPI_Init()`, Dota 2 cannot connect to Steam / the Game Coordinator and crashed with `SIGSEGV` (`SI_TKILL`) during early Hero Demo / UI use.
2. **Noisy / static ground artifacts at elevation seams in Dota 2**:
   - On the Apple M4 Pro GPU (`G16S B1`) using `vulkan-aurora` / `mesa-aurora 26.3.0_devel` (Honeykrisp), patches of the ground render as corrupted static/noise specifically where terrain transitions from highground to lowground or around terrain corners.

## Root Cause
1. **Missing x86-64/x86 SDK symlinks from native ARM64 Steam**:
   - `omarchy-steam-fex` runs native `aarch64` Steam (`user4k=on` on `linux-aurora 7.3.0`). On startup, ARM64 Steam creates `~/.steam/sdkarm64 -> ~/.local/share/Steam/linuxarm64` and exports `LD_LIBRARY_PATH` pointing to `linuxarm64`, but does **not** create `~/.steam/sdk64` or `~/.steam/sdk32`, even though the x86-64 and i386 `steamclient.so` binaries are already present in `~/.local/share/Steam/linux64` and `~/.local/share/Steam/linux32`.
2. **Honeykrisp M4 Pro (`G16S`/`G17P`) AGX3 shader preamble bug on global shadows**:
   - Dota 2's global shadow pass (`cl_globallight_shadow_mode` / in-game **Shadow Quality**) triggers visual corruption along terrain height transitions on the development M4 Pro Honeykrisp Vulkan driver (`mesa-aurora 26.3.0_devel`). Neither `ASAHI_MESA_DEBUG=nocompress` nor `sync` resolves it, and `AGX_MESA_DEBUG=noopt` / `ASAHI_MESA_DEBUG=no16` break Vulkan 1.2+ initialization (`AGX3 binary packer refused extr`).
   - Disabling AGX3 shader preambles (`AGX_MESA_DEBUG=nopreamble`) fixes the terrain-seam noise while keeping shadows enabled.

## Solution & Fix

### 1. Symlink `~/.steam/sdk64` and `~/.steam/sdk32`
```bash
ln -sfn "$HOME/.local/share/Steam/linux64" "$HOME/.steam/sdk64"
ln -sfn "$HOME/.local/share/Steam/linux32" "$HOME/.steam/sdk32"
```

### 2. Fix Dota 2 Shadow Noise with `AGX_MESA_DEBUG=nopreamble`
Set Dota 2's Steam Launch Options (**Steam → Dota 2 → Properties → General → Launch Options**) to:
```bash
AGX_MESA_DEBUG=nopreamble %command% -novid
```
- When first switching to `AGX_MESA_DEBUG=nopreamble`, either clear `~/.local/share/Steam/steamapps/shadercache/570/mesa_shader_cache_sf/` once or test with `MESA_SHADER_CACHE_DISABLE=true` so previously cached preamble shaders are not reused.
- **Avoid** `AGX_MESA_DEBUG=noopt` or `ASAHI_MESA_DEBUG=no16` on M4 Pro (`G17P`), as they cause Vulkan initialization to fail (`Failed to initialize Vulkan. Please make sure your driver and GPU support Vulkan 1.2+`).
- **Fallback**: If a future Dota 2 patch hits a missing pipeline under `nopreamble`, setting **Shadow Quality** to **Off** (`setting.cl_globallight_shadow_mode "0"`) also eliminates the ground noise without `AGX_MESA_DEBUG`.
- *(Recommended on M4 Pro `eDP-1` `3456x2234` @ 2× scale)*: Because Dota 2 marks the M4 GPU as `"setting.knowndevice" "0"`, raise **Game Screen Render Quality** (`mat_viewportscale`) from its low default (`0.4`) or run at `1728x1117` @ `100%` for sharp rendering.

## Verification
- `ls -la ~/.steam/sdk*` shows `sdk64 -> /home/jairo/.local/share/Steam/linux64`, `sdk32 -> /home/jairo/.local/share/Steam/linux32`, and `sdkarm64 -> /home/jairo/.local/share/Steam/linuxarm64`.
- `journalctl --user` shows `[S_API] SteamAPI_Init(): Loaded '/home/jairo/.local/share/Steam/linux64/steamclient.so' OK.` with zero crashes.
- Dota 2 Hero Demo loads cleanly with **Shadow Quality** enabled (`cl_globallight_shadow_mode "1"`) and no noisy ground artifacts when launched with `AGX_MESA_DEBUG=nopreamble`.

## Related References
- [`references/hardware.md`](../hardware.md)
- [`references/changelog.md`](../changelog.md)
