<#
.SYNOPSIS
    Switches the default audio output (playback) device.
    Sets both the "Default Device" and the "Default Communication Device".

.EXAMPLE
    # List output devices (to check their names)
    powershell -NoProfile -ExecutionPolicy Bypass -File .\Set-AudioOutput.ps1 -List

.EXAMPLE
    # Switch to the device whose name contains "Realtek" (partial match; must match exactly one)
    powershell -NoProfile -ExecutionPolicy Bypass -File .\Set-AudioOutput.ps1 -Name "Realtek"

.EXAMPLE
    # Switch by device ID (exact match; get IDs with -List -AsObject)
    powershell -NoProfile -ExecutionPolicy Bypass -File .\Set-AudioOutput.ps1 -Id "{0.0.0.00000000}.{xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx}"

.NOTES
    IPolicyConfig is an undocumented Windows interface. It may stop working after a Windows update.
#>
[CmdletBinding(DefaultParameterSetName = 'List')]
param(
    [Parameter(ParameterSetName = 'List')]
    [switch]$List,

    # Use with -List. Returns objects instead of a table
    [Parameter(ParameterSetName = 'List')]
    [switch]$AsObject,

    [Parameter(ParameterSetName = 'Set', Mandatory = $true)]
    [string]$Name,

    # Select by device ID (exact match)
    [Parameter(ParameterSetName = 'SetById', Mandatory = $true)]
    [string]$Id,

    # Print a single-line message instead of ASCII art
    [Parameter(ParameterSetName = 'Set')]
    [Parameter(ParameterSetName = 'SetById')]
    [switch]$Quiet,

    # For shortcuts. Keeps the window open ~2 s on success, or until a key is pressed on failure
    [Parameter(ParameterSetName = 'Set')]
    [Parameter(ParameterSetName = 'SetById')]
    [switch]$Wait
)

$ErrorActionPreference = 'Stop'

$okArt = @'
   ____   _  __
  / __ \ | |/ /
 | |  | || ' /
 | |__| || . \
  \____/ |_|\_\
'@

$ngArt = @'
  _   _   _____
 | \ | | / ____|
 |  \| || |  __
 | |\  || |__| |
 |_| \_| \_____|
'@

# Print ASCII art on the left and message lines on the right (extra lines continue on the right only)
function Write-Art([string]$art, [string[]]$lines, [ConsoleColor]$color) {
    $artLines = $art -split "`r?`n"
    $rows = [Math]::Max($artLines.Count, $lines.Count)
    Write-Host ''
    for ($i = 0; $i -lt $rows; $i++) {
        $left  = if ($i -lt $artLines.Count) { $artLines[$i] } else { '' }
        $right = if ($i -lt $lines.Count)    { $lines[$i] }    else { '' }
        Write-Host ($left.PadRight(20) + $right) -ForegroundColor $color
    }
    Write-Host ''
}

function Show-Success([string]$deviceName) {
    if ($Quiet) {
        Write-Host ("Changes complete!: {0}" -f $deviceName)
    }
    else {
        Write-Art $okArt @('', 'Changes complete!', $deviceName) Green
    }
    if ($Wait) { Start-Sleep -Seconds 2 }
}

function Show-Error([string]$message) {
    if ($Quiet) {
        Write-Host $message -ForegroundColor Red
    }
    else {
        Write-Art $ngArt (@('') + ($message -split "`r?`n")) Red
    }
    if ($Wait) {
        Write-Host 'Press any key to close...'
        [void]$Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
}

# Catch any unexpected terminating error, show it with the NG art, and exit with code 1
trap {
    Show-Error ("Unexpected error (line {0}):`n{1}" -f $_.InvocationInfo.ScriptLineNumber, $_.Exception.Message)
    exit 1
}

if ($Wait) {
    $Host.UI.RawUI.WindowTitle = 'Audio Output Switcher'
    Write-Host 'Switching...'
}

if (-not ('AudioSwitch.Api' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace AudioSwitch
{
    public enum EDataFlow { eRender = 0, eCapture = 1, eAll = 2 }
    public enum ERole { eConsole = 0, eMultimedia = 1, eCommunications = 2 }

    [StructLayout(LayoutKind.Sequential)]
    public struct PROPERTYKEY
    {
        public Guid fmtid;
        public int pid;
    }

    [StructLayout(LayoutKind.Explicit)]
    public struct PROPVARIANT
    {
        [FieldOffset(0)]  public ushort vt;
        [FieldOffset(8)]  public IntPtr pointerValue;
        [FieldOffset(8)]  public long pad1;
        [FieldOffset(16)] public long pad2;
    }

    [ComImport, Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPropertyStore
    {
        int GetCount(out int count);
        int GetAt(int index, out PROPERTYKEY key);
        int GetValue(ref PROPERTYKEY key, out PROPVARIANT value);
        int SetValue(ref PROPERTYKEY key, ref PROPVARIANT value);
        int Commit();
    }

    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDevice
    {
        int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object ppInterface);
        int OpenPropertyStore(int stgmAccess, out IPropertyStore properties);
        int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id);
        int GetState(out int state);
    }

    [ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceCollection
    {
        int GetCount(out int count);
        int Item(int index, out IMMDevice device);
    }

    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceEnumerator
    {
        int EnumAudioEndpoints(EDataFlow dataFlow, int stateMask, out IMMDeviceCollection devices);
        int GetDefaultAudioEndpoint(EDataFlow dataFlow, ERole role, out IMMDevice endpoint);
        int GetDevice([MarshalAs(UnmanagedType.LPWStr)] string id, out IMMDevice device);
        int RegisterEndpointNotificationCallback(IntPtr client);
        int UnregisterEndpointNotificationCallback(IntPtr client);
    }

    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
    class MMDeviceEnumeratorComObject { }

    // Undocumented interface (widely used definition for Windows 7 and later)
    [ComImport, Guid("F8679F50-850A-41CF-9C72-430F290290C8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPolicyConfig
    {
        int GetMixFormat([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr format);
        int GetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string id, int bDefault, IntPtr format);
        int ResetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string id);
        int SetDeviceFormat([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr endpointFormat, IntPtr mixFormat);
        int GetProcessingPeriod([MarshalAs(UnmanagedType.LPWStr)] string id, int bDefault, IntPtr defaultPeriod, IntPtr minPeriod);
        int SetProcessingPeriod([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr period);
        int GetShareMode([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr mode);
        int SetShareMode([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr mode);
        int GetPropertyValue([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr key, IntPtr value);
        int SetPropertyValue([MarshalAs(UnmanagedType.LPWStr)] string id, IntPtr key, IntPtr value);
        int SetDefaultEndpoint([MarshalAs(UnmanagedType.LPWStr)] string id, ERole role);
        int SetEndpointVisibility([MarshalAs(UnmanagedType.LPWStr)] string id, int visible);
    }

    [ComImport, Guid("870AF99C-171D-4F9E-AF0D-E63DF40C2BC9")]
    class PolicyConfigClient { }

    public class Device
    {
        public string Name { get; set; }
        public string Id { get; set; }
        public bool IsDefault { get; set; }
        public bool IsDefaultCommunications { get; set; }
    }

    public static class Api
    {
        const int DEVICE_STATE_ACTIVE = 0x1;
        const int STGM_READ = 0x0;
        const ushort VT_LPWSTR = 31;

        [DllImport("ole32.dll")]
        static extern int PropVariantClear(ref PROPVARIANT pvar);

        static void Check(int hr)
        {
            if (hr != 0) Marshal.ThrowExceptionForHR(hr);
        }

        static string GetDefaultId(IMMDeviceEnumerator en, ERole role)
        {
            IMMDevice dev;
            int hr = en.GetDefaultAudioEndpoint(EDataFlow.eRender, role, out dev);
            if (hr != 0 || dev == null) return null;
            string id;
            Check(dev.GetId(out id));
            return id;
        }

        static string GetFriendlyName(IMMDevice dev)
        {
            IPropertyStore store;
            Check(dev.OpenPropertyStore(STGM_READ, out store));
            PROPERTYKEY key = new PROPERTYKEY();
            key.fmtid = new Guid("a45c254e-df1c-4efd-8020-67d146a850e0"); // PKEY_Device_FriendlyName
            key.pid = 14;
            PROPVARIANT pv;
            Check(store.GetValue(ref key, out pv));
            try
            {
                if (pv.vt == VT_LPWSTR) return Marshal.PtrToStringUni(pv.pointerValue);
                return "(Unknown)";
            }
            finally
            {
                PropVariantClear(ref pv);
            }
        }

        public static List<Device> GetOutputDevices()
        {
            var en = (IMMDeviceEnumerator)new MMDeviceEnumeratorComObject();
            string defConsole = GetDefaultId(en, ERole.eConsole);
            string defComm = GetDefaultId(en, ERole.eCommunications);

            IMMDeviceCollection col;
            Check(en.EnumAudioEndpoints(EDataFlow.eRender, DEVICE_STATE_ACTIVE, out col));
            int count;
            Check(col.GetCount(out count));

            var list = new List<Device>();
            for (int i = 0; i < count; i++)
            {
                IMMDevice dev;
                Check(col.Item(i, out dev));
                string id;
                Check(dev.GetId(out id));
                list.Add(new Device {
                    Name = GetFriendlyName(dev),
                    Id = id,
                    IsDefault = (id == defConsole),
                    IsDefaultCommunications = (id == defComm)
                });
            }
            return list;
        }

        public static void SetDefault(string id)
        {
            var pc = (IPolicyConfig)new PolicyConfigClient();
            Check(pc.SetDefaultEndpoint(id, ERole.eConsole));        // Default Device
            Check(pc.SetDefaultEndpoint(id, ERole.eMultimedia));     // Default Device
            Check(pc.SetDefaultEndpoint(id, ERole.eCommunications)); // Default Communication Device
        }
    }
}
'@
}

$devices = [AudioSwitch.Api]::GetOutputDevices()

if ($PSCmdlet.ParameterSetName -eq 'List') {
    if ($AsObject) {
        $devices
    }
    else {
        $devices | Select-Object Name, IsDefault, IsDefaultCommunications | Format-Table -AutoSize
    }
    return
}

if ($PSCmdlet.ParameterSetName -eq 'SetById') {
    $target  = "ID: $Id"
    $matched = @($devices | Where-Object { $_.Id -eq $Id })
}
else {
    $target  = $Name
    $matched = @($devices | Where-Object { $_.Name -like "*$Name*" })
}

if ($matched.Count -eq 0) {
    Show-Error ("No output device matches ""{0}"".`n`nAvailable devices:`n{1}" -f $target, (($devices | ForEach-Object { '- ' + $_.Name }) -join "`n"))
    exit 1
}
if ($matched.Count -gt 1) {
    Show-Error ("Multiple devices match ""{0}"". Please be more specific.`n`n{1}" -f $target, (($matched | ForEach-Object { '- ' + $_.Name }) -join "`n"))
    exit 1
}

try {
    [AudioSwitch.Api]::SetDefault($matched[0].Id)
    Show-Success $matched[0].Name
}
catch {
    Show-Error ("Failed to switch: {0}`n{1}" -f $matched[0].Name, $_.Exception.Message)
    exit 1
}
