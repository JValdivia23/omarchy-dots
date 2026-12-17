# Keep the Z890 rEFInd menu to two operating systems

- **ID**: `01-z890-refind-dual-boot`
- **Category**: `System`
- **Hardware / Target**: `Gigabyte Z890 AORUS ELITE WIFI7 PLUS, x86_64 desktop`
- **Severity**: `Info`

---

## Symptom
Four yellow striped squares appeared below Windows 11 and Omarchy even with an empty `showtools` line. The Gigabyte F12 menu also lists two Windows Boot Managers.

## Root Cause
Affected rEFInd 0.14.2 builds fail to clear the default tool list. A minimal theme lacks the corresponding images, so rEFInd draws placeholders. Separately, both the Crucial and Samsung disks have Windows EFI entries.

## Solution & Fix
On this desktop, `/boot` is partition 6 of the Crucial BX500. In `/boot/EFI/refind/refind.conf`, `scanfor manual` limits the menu to the two configured loaders. Windows uses the Samsung 990 PRO ESP's GPT `PARTUUID` as `volume` and `/EFI/Microsoft/Boot/bootmgfw.efi` as `loader`. Omarchy loads `/EFI/limine/limine_x64.efi` on rEFInd's own ESP.

The following line fills all twelve default tool slots with a macOS-only option that has no configured CSR values on this PC. It hides the row without changing the EFI executable. On a fixed build, test an empty `showtools` again.

```text
showtools csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate,csr_rotate
```

## Verification
On the desktop, match the Windows entry to the Samsung ESP and check the current loader:

```bash
lsblk -o NAME,MODEL,PARTUUID,FSTYPE,MOUNTPOINT
efibootmgr -v
omarchy-boot-backend
```

Select Omarchy with Right and Enter. On the next reboot expect just two logos, with Windows selected for 10 seconds. F12 still offers Limine on the Crucial and Windows Boot Manager on the Samsung directly.

## Related References
- [Arch Linux: rEFInd 0.14.2 showtools regression](https://bbs.archlinux.org/viewtopic.php?id=294716)
- [GNU-EFI SetMem fix in Void Linux](https://github.com/void-linux/void-packages/commit/e20d3e4b542ac6a1adccfea72d78114ec161e23f)
- [rEFInd configuration](https://www.rodsbooks.com/refind/configfile.html)
