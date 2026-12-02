# windows-audio-output-switcher

English | [日本語](README.md)

PowerShell scripts to switch the default audio output (playback) device on Windows with a single desktop shortcut.

- Automatically scans the active output devices on the PC and creates a desktop shortcut for each device.
- Switches both the "Default Device" and the "Default Communication Device" (used by calling apps such as Teams) at the same time.
- Shows a colored ASCII-art result for success or failure.
- No external tools or modules required (runs on the built-in Windows PowerShell 5.1 only).

## Requirements

| Item | Details |
|---|---|
| OS | Windows (tested on a single environment: Windows build 10.0.26300) |
| PowerShell | Windows PowerShell 5.1 (built into Windows) |
| Privileges | Administrator rights are not required |

## Files

| File | Purpose |
|---|---|
| `Set-AudioOutput.ps1` | Main script: lists and switches output devices |
| `Install-AudioShortcuts.ps1` | Scans devices and creates desktop shortcuts |
| `Install-AudioShortcuts.bat` | Launcher to run `Install-AudioShortcuts.ps1` by double-clicking |

## Installation

1. Get this repository (GitHub "Code" → "Download ZIP", or `git clone`).
2. Put the three files in the same folder (e.g. `C:\Tools\`).
   - The shortcuts point to `Set-AudioOutput.ps1` in this folder. **Do not move or delete the folder after installation.**
3. Double-click `Install-AudioShortcuts.bat`.
4. Shortcuts named after each device are created on the desktop.

## Usage

### Switch from a shortcut

Double-click a desktop shortcut to switch to that device.

- On success: shows a green "OK" with the device name and closes after about 2 seconds.
- On failure: shows a red "NG" with the reason and stays open until you press any key.

```
   ____   _  __
  / __ \ | |/ /     Changes complete!
 | |  | || ' /      スピーカー (Realtek(R) Audio)
 | |__| || . \
  \____/ |_|\_\
```

You can set a "Shortcut key" in the shortcut's properties to switch with a keyboard shortcut.

### Command line

```bat
rem List output devices
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Tools\Set-AudioOutput.ps1 -List

rem Switch by part of the name (partial match; must match exactly one device)
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Tools\Set-AudioOutput.ps1 -Name "Realtek"
```

### Parameters (`Set-AudioOutput.ps1`)

| Parameter | Description |
|---|---|
| `-List` | Lists active output devices and whether each is the default / default communication device (same as no parameters) |
| `-AsObject` | Use with `-List`. Returns objects (Name, Id, IsDefault, IsDefaultCommunications) instead of a table |
| `-Name <string>` | Switches by partial match on the device name. Fails if zero or multiple devices match |
| `-Id <string>` | Switches by exact match on the device ID (used by the shortcuts) |
| `-Wait` | Use with `-Name` / `-Id`. Waits about 2 seconds on success, or until a key is pressed on failure, before exiting |
| `-Quiet` | Use with `-Name` / `-Id`. Prints a single-line message instead of ASCII art |

Exit code is `0` on success and `1` on failure.

## Notes

- **Uses an undocumented API.** Setting the default device relies on the `IPolicyConfig` interface, which Microsoft does not document. It may stop working after a Windows update.
- **Execution policy**: The shortcuts start PowerShell with `-ExecutionPolicy Bypass`. Check that this is allowed by your organization. It may not work if the execution policy is enforced by Group Policy ([about_Execution_Policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies)).
- **When devices change**: Shortcuts identify the target by device ID. Run `Install-AudioShortcuts.bat` again after connecting a new device.
- **Shortcut handling**:
  - Existing shortcuts with the same name are overwritten (a manually set shortcut key is kept).
  - Shortcuts for removed devices are not deleted automatically. Delete them manually if not needed.
  - Characters not allowed in file names (`\ / : * ? " < > |`) are removed from shortcut names.
- **Startup delay**: C# code is compiled on every run, so switching takes a moment ("Switching..." is shown meanwhile).

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Japanese text is garbled (e.g. `蛻・ｊ譖ｿ縺医∪縺励◆`) — only with older versions containing Japanese messages, or if you add Japanese text | The `.ps1` file is UTF-8 without BOM. Windows PowerShell 5.1 reads files without a BOM as ANSI (Shift-JIS on Japanese systems) ([about_Character_Encoding](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_character_encoding)). Open it in Notepad and save as "UTF-8 with BOM". |
| `-File パラメーターの引数 '...' は存在しません` (on Japanese Windows; the message text depends on the display language) | The file is not at the specified path. Check where you placed it. |
| `Set-AudioOutput.ps1 not found` | Put `Install-AudioShortcuts.ps1` and `Set-AudioOutput.ps1` in the same folder. |
| Shortcut shows "NG" with `No output device matches ...` | The device is disconnected or its ID has changed. Run `Install-AudioShortcuts.bat` again. |

## How it works (for maintainers)

`Set-AudioOutput.ps1` embeds C# code via `Add-Type` and calls the Windows Core Audio APIs through COM.

| Operation | Interface | Reference |
|---|---|---|
| Enumerate output devices / get default device | `IMMDeviceEnumerator` (`EnumAudioEndpoints`, `GetDefaultAudioEndpoint`) | [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/api/mmdeviceapi/nn-mmdeviceapi-immdeviceenumerator) |
| Get device name | `IPropertyStore` (`PKEY_Device_FriendlyName`) | [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/api/propsys/nn-propsys-ipropertystore) |
| Set default device | `IPolicyConfig` (`SetDefaultEndpoint`) | Undocumented (no official reference) |

- When switching, all three `ERole` values are set: `eConsole` / `eMultimedia` (Default Device) and `eCommunications` (Default Communication Device) ([ERole](https://learn.microsoft.com/en-us/windows/win32/api/mmdeviceapi/ne-mmdeviceapi-erole)).
- Only render devices (`eRender`) in the `DEVICE_STATE_ACTIVE` state are targeted.
- `Install-AudioShortcuts.ps1` gets the device list via `Set-AudioOutput.ps1 -List -AsObject` and creates shortcuts with `WScript.Shell`'s `CreateShortcut`.

### Editing notes

- All messages and comments in the scripts are in English. If you add Japanese text, save the `.ps1` file as **UTF-8 with BOM**; without a BOM, Japanese text is garbled in Windows PowerShell 5.1.
- Line endings are normalized to CRLF by `.gitattributes`.
