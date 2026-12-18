# EPOMAKER Split65 firmware

This is a [QMK](https://qmk.fm) tree kept for the EPOMAKER Split65 (`leo/epomaker_split65`). Use this firmware instead of the build EPOMAKER ships. That firmware drops the Bluetooth link on a short idle timer, and the right half has no key command for DFU mode.

Build and flash notes for this board live in [keyboards/leo/epomaker_split65/readme.md](keyboards/leo/epomaker_split65/readme.md). General QMK docs are at [docs.qmk.fm](https://docs.qmk.fm).

```
qmk compile -kb leo/epomaker_split65 -km default
```

The compiled firmware is `leo_epomaker_split65_default.bin` in the repository root. Each half has its own controller and is flashed on its own.

## What this firmware changes

### Bluetooth stays connected

Stop mode is the path that disconnects Bluetooth. The stock wireless hook (`hs_rgb_blink_hook`, still active on the other Leo boards in this tree) forces it in two places:

* 30 seconds after the radio reports disconnected (`HS_LBACK_TIMEOUT`). It also sends the module a "switch to USB" command, so the keyboard leaves Bluetooth.
* 30 minutes after the link comes up (`HS_SLEEP_TIMEOUT`), using the indicator timer rather than waiting out a normal idle timeout.

Both of those `lpwr_set_timeout_manual()` calls are disabled on the Split65. Stop mode now waits for 30 minutes with no key pressed (`LPWR_TIMEOUT` in `keyboards/leo/epomaker_split65/config.h`). It is also skipped while the keyboard is on USB. A keypress restarts the timer. The only other forced sleep is the empty-battery shutdown, which still sleeps the controller about a minute after the pack reads empty.

The backlight is separate from that. After 5 minutes with no key (`HS_BACKLIGHT_TIMEOUT`) the LED power pins turn off and the matrix lights disable, and the right half is told to do the same. The radio stays up. The next key turns the lights back on.

### DFU from a key command

Each half needs its own way into the WB32 DFU bootloader.

* **Left half.** Send VIA command `0x0B` (`id_bootloader_jump`) over the VIA raw HID interface (usage page `0xFF60`, usage `0x61`). The left controller resets into DFU. This is the same command the factory firmware accepted.
* **Right half.** Flip the flash switch under Right Shift so the computer sees the right controller, then hold Fn+M for about a second. The right half keeps its USB transport up at boot so the host can enumerate it when that switch is flipped. Fn+M is ignored until the computer has enumerated the half.
* **Right half, first flash.** If the right half will not enumerate, short the two boot pads under the spacebar switch while plugging in its USB cable. That enters the ROM bootloader and does not depend on the firmware. The full procedure is in the [keyboard readme](keyboards/leo/epomaker_split65/readme.md).

After the half is in DFU:

```
wb32-dfu-updater_cli -n 1 -t -s 0x08000000 -D leo_epomaker_split65_default.bin -R
```

`wb32-dfu-updater_cli -l` lists the device currently in DFU mode. `-R` resets the board back into the firmware.

### Matrix reads

ROW2COL scans wait about 1 microsecond for the column to settle (`GPIO_INPUT_PIN_DELAY` is 96 cycles at 96 MHz). The QMK default is 24 cycles, about 0.25 microseconds, which is short for this matrix.

## split65-backup.html

A single-page keymap editor and backup tool. It talks to the keyboard over WebHID using the VIA protocol, so it does not need the QMK Toolbox or VIA app.

Open `split65-backup.html` in Chrome, Edge, or Brave. Close any other page that has the keyboard open (including `hub.epomaker.com`), or the browser will not be able to claim the device. Then:

1. Click **Connect** and pick the Split65. **Any VIA device** relaxes the vendor and product filter if the id does not match `342D:E4C6`.
2. Click a key, then pick a keycode to write it. **Reload from Keyboard** reads the live keymap again. **Reset Defaults** restores the firmware keymap.
3. **Backup JSON** saves a `split65-via-backup-v1` file: keymap, macros, and encoder map.
4. **Restore JSON** writes that file back and reads the keymap to confirm it matches.

The activity log at the bottom of the page reports each step and any protocol error.

## btwatch.sh

A macOS helper for watching whether the keyboard's Bluetooth link stays up. It uses `system_profiler` and `jq` (`brew install jq`). It does not talk to the keyboard firmware.

```
./btwatch.sh              # poll every 30 seconds
./btwatch.sh -i 10        # poll every 10 seconds
./btwatch.sh -l bt.log    # also append each line to bt.log
```

It lists paired devices, asks you to pick one, and prints a line on each poll: timestamp, name, `connected` or `disconnected`, and how long it has been in that state. When the state changes it prints how long the previous state lasted. A drop to anything other than `connected` also rings the terminal bell. Ctrl-C stops it.

Use it after flashing to confirm the link survives the 5 minute backlight timeout and does not drop until the 30 minute deep sleep.
