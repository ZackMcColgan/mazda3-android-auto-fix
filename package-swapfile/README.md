# Optional USB Swapfile Package (Separate — Never Bundled into `package/`)

> **Do NOT install this package by default.** Only use this optional USB-only swapfile if Phase 1 driveway logs (`/tmp/mnt/data/headunit.log` or `dmesg`) confirm that CMU out-of-memory (OOM) kills still occur on verified `headunit` 1.13 with `"carGPS": false`.

## Design & Safety Guarantees

- **Strictly separate from `package/`:** Never bundled into the main AA fix package (`scripts/stage-usb.sh` only stages swapfile directories when invoked explicitly with `--target swapfile` or `--target all`).
- **USB-only swapfile:** Swap lives strictly on the removable FAT32 USB drive (`/tmp/mnt/sd*/swapfile`). Internal CMU flash (`/tmp/mnt/resources`, `/jci`, `/tmp/mnt/data_persist`) is never used for swap.
- **Firmware guard:** Both `install/tweaks.sh` and `uninstall/tweaks.sh` verify `CMU_SW_VER` is `59.00.502` and abort on mismatch. Zero firmware writes.
- **Marker-scoped `stage_wifi.sh` edit:** Uses explicit `# BEGIN_MAZDA3_SWAPFILE` / `# END_MAZDA3_SWAPFILE` markers (avoiding MZD-AIO `18_swapfile-u.txt`'s broad `sed` deletions that can corrupt neighboring loops), backs up `stage_wifi.sh` to USB first, and validates `sh -n /jci/scripts/stage_wifi.sh` with automatic backup rollback on syntax error.

## How to Prepare the USB Drive (If Needed)

1. Stage the swapfile install USB tree:
   ```sh
   scripts/stage-usb.sh --target swapfile
   ```
2. Copy the contents of `dist/package-swapfile-install/` onto a dedicated FAT32 USB drive root.
3. Create a 512 MB (or 1 GB) pre-allocated `swapfile` on the USB drive root on your computer (so the CMU does not spend minutes zero-filling flash over USB 2.0):
   - **Windows (PowerShell):** `fsutil file createnew X:\swapfile 536870912` (512 MB)
   - **Linux / macOS:** `dd if=/dev/zero of=/path/to/usb/swapfile bs=1M count=512`
   - (Alternatively, extract MZD-AIO `409c724`'s `app/files/tweaks/config/swapfile/swapfile.zip`, SHA256 `d0c44ddb26d1b445c1a8c911819a897aa2f7499ae132dd401776af2358a009f3`, to `swapfile` on the USB root.)
4. Insert the USB drive in the car to install the boot hook (`mkswap` runs on the CMU and verifies the USB swapfile). Leave a USB drive with `/swapfile` plugged in whenever you want swap active.
5. **To remove:** Copy `dist/package-swapfile-uninstall/` onto a FAT32 USB drive and plug it into the car. It runs `swapoff`, removes the `# BEGIN_MAZDA3_SWAPFILE` block from `/jci/scripts/stage_wifi.sh`, validates `sh -n`, and reboots cleanly.
