# EPOMAKER Split65

* Keyboard Maintainer: [EPOMAKER](https://github.com/Epomaker)
* Hardware Supported: EPOMAKER Split65
* Hardware Availability: EPOMAKER Split65

Make example for this keyboard (after setting up your build environment):

    qmk compile -kb leo/epomaker_split65 -km default

The compiled firmware is written to `leo_epomaker_split65_default.bin` in the repository root.

See the [build environment setup](https://docs.qmk.fm/#/getting_started_build_tools) and the [make instructions](https://docs.qmk.fm/#/getting_started_make_guide) for more information. Brand new to QMK? Start with our [Complete Newbs Guide](https://docs.qmk.fm/#/newbs).

## Flashing

Each half has its own controller, so each half is flashed on its own. The flash switch under Right Shift on the right half decides which controller's USB the computer sees. Flip it to connect the right half when flashing the right half, then flip it back afterward.

Write the firmware with `wb32-dfu-updater_cli` once the half is in DFU mode:

    wb32-dfu-updater_cli -n 1 -t -s 0x08000000 -D leo_epomaker_split65_default.bin -R

`-R` resets the board back into the firmware after the write. `wb32-dfu-updater_cli -l` lists the device currently in DFU mode.

### Left half

Send VIA command `0x0B` over the VIA raw HID interface (usage page `0xFF60`, usage `0x61`). The left controller resets into DFU mode. Then run the flash command above.

### Right half

1. Flip the flash switch under Right Shift so the right half's USB is connected to the computer, and plug the keyboard in.
2. Hold Fn+M for about a second. The right controller resets into DFU mode.
3. Run the flash command above.
4. Flip the flash switch back to its normal position.

Fn+M only works once the right half has been flashed with this firmware and the computer has enumerated it. If the right half will not enumerate, use the boot pad short described below. It enters the ROM bootloader directly and does not depend on the firmware. Release the short and replug the cable before the half will boot back into the firmware.

### Right half, first flash (boot pad short)

Use this the first time the right half is flashed, or any time the right half will not enter DFU mode with Fn+M. It enters the ROM bootloader without running the firmware.

1. Remove the Right Shift keycap, then flip the flash switch under it down.
2. Remove the spacebar keycap and its switch.
3. Short the two points on the PCB where the switch's plastic posts go (the two holes that the switch's plastic parts go into).
4. Keep the points shorted and connect the right half's USB cable.
5. Run the flash command above, using `wb32-dfu-updater_cli -l` first to confirm the device is listed in DFU mode.
6. Release the short, unplug the cable, and plug it back in so the half boots into the new firmware.
7. Put the spacebar switch and keycap back, flip the Right Shift switch back to the left half, and put the Right Shift keycap back on.

## Bootloader

Enter the bootloader in these ways:

* **Left half**: send VIA command `0x0B` while the left half is connected to the computer
* **Right half**: hold Fn+M for about a second while the right half's USB is connected to the computer and the computer has enumerated it
* **Right half boot pads**: short the two points described in [Right half, first flash](#right-half-first-flash-boot-pad-short) while plugging in the right half's USB cable. This enters the ROM bootloader and works even when the firmware will not start

