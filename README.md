# Debloat Samsung Phones with Android Debug Bridge (ADB)

This repository contains a list of [Android Debug Bridge (ADB)](https://developer.android.com/studio/command-line/adb) commands to remove bloatware from Samsung Android devices that don't normally display an option to remove them.

- [commands.txt](./commands.txt) — **safe** list: bloatware only (the Samsung Keyboard is excluded).
- [risky-commands.txt](./risky-commands.txt) — **risky** package (Samsung Keyboard). ⚠️ Do not run together with the main debloat.
- [debloat.sh](./debloat.sh) — helper script that runs `commands.txt` via adb (`check` / `dry-run` / `run` / `restore`).
- [restore-all.sh](./restore-all.sh) — restores everything that was removed, using the debloat log.

Running all commands in [commands.txt](./commands.txt) disables many Samsung apps (Galaxy Store, Themes, Bixby, Facebook, etc.) without removing the Samsung Keyboard.

> ⚠️ Research each package before disabling it. Some apps have hidden dependencies.
>
> ⚠️ The Samsung Keyboard (`com.samsung.android.honeyboard`) is excluded from the main list and lives
> in [risky-commands.txt](./risky-commands.txt). Removing it makes the **keyboard disappear** — you
> can't type, not even on the lock screen. If that happens, restore it with [restore-all.sh](./restore-all.sh)
> or `pm install-existing --user 0 com.samsung.android.honeyboard`.

## Instructions
Search for a Minimal ADB installer : https://xdaforums.com/t/tool-minimal-adb-and-fastboot-2-9-18.2317790/
Further reading on ADB can be found here: https://developer.android.com/studio/command-line/adb#Enabling.

1. Install Minimal ADB
2. On your phone, enable Android's "Developer Options"
3. In "Developer Options", turn on "USB Debugging"
4. Connect your Samsung Android phone to your computer with USB debugging enabled. Verify that adb sees your device and the daemon is running with the following command
    - `adb devices`
    - You should see the device name listed as a "device".
    - At this point your device should prompt you to accept USB debugging from your computer. Tap "Allow".
    
5. Enter your device's shell with the following command
    - `adb shell`
6. Once in the device's shell, copy and paste all desired commands from [commands.txt](./commands.txt) to remove the package.

## Other
Once in your device's shell, you can use the following command to list installed packages by name.
 - `pm list package | grep '<package name>'`

For example, to list all installed packages with Facebook in their name, you'd type,
 - `pm list package | grep 'facebook'`

## Reinstall deleted apps
Use :
 - `pm install-existing --user 0 <package name>`
  
For example to reinstall Sound Quality and Effects, 
 - `pm install-existing --user 0 com.sec.android.app.soundalive`
 - `pm install-existing --user 0 com.sec.android.app.myfiles`

