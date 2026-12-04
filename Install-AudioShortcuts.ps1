<#
.SYNOPSIS
    Scans the active output devices on this PC and creates a desktop shortcut to switch to each one.

.DESCRIPTION
    - Uses Set-AudioOutput.ps1 in the same folder.
    - Shortcut name is "<device name>.lnk" (Explorer does not show the .lnk extension).
    - Characters not allowed in file names are removed. If names collide afterwards, " (2)" etc. is appended.
    - Existing shortcuts with the same name are overwritten (a manually set shortcut key is kept).
    - No shortcut keys are assigned.
#>
$ErrorActionPreference = 'Stop'

$setScript = Join-Path $PSScriptRoot 'Set-AudioOutput.ps1'
if (-not (Test-Path -LiteralPath $setScript)) {
    Write-Host ("Set-AudioOutput.ps1 not found: {0}" -f $setScript) -ForegroundColor Red
    Write-Host 'Place it in the same folder as Install-AudioShortcuts.ps1.'
    exit 1
}

$devices = @(& $setScript -List -AsObject)
if ($devices.Count -eq 0) {
    Write-Host 'No active output devices found.' -ForegroundColor Yellow
    exit 1
}

$desktop    = [Environment]::GetFolderPath('Desktop')
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$invalid    = [IO.Path]::GetInvalidFileNameChars()
$shell      = New-Object -ComObject WScript.Shell
$used       = @{}
$results    = @()

foreach ($dev in $devices) {
    # Remove characters not allowed in file names
    $base = -join ($dev.Name.ToCharArray() | Where-Object { $invalid -notcontains $_ })
    $base = $base.Trim().TrimEnd('.')
    if ([string]::IsNullOrWhiteSpace($base)) { $base = 'Audio Output' }

    # Avoid name collisions
    $fileBase = $base
    $n = 2
    while ($used.ContainsKey($fileBase)) {
        $fileBase = "{0} ({1})" -f $base, $n
        $n++
    }
    $used[$fileBase] = $true

    $lnkPath = Join-Path $desktop ($fileBase + '.lnk')
    $sc = $shell.CreateShortcut($lnkPath)
    $sc.TargetPath       = $powershell
    $sc.Arguments        = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Id "{1}" -Wait' -f $setScript, $dev.Id
    $sc.WorkingDirectory = $PSScriptRoot
    $sc.Description      = 'Switch audio output to: ' + $dev.Name
    $sc.IconLocation     = '{0},1' -f (Join-Path $env:SystemRoot 'System32\mmres.dll')
    $sc.Save()

    $results += [pscustomobject]@{ Device = $dev.Name; Shortcut = $lnkPath }
}

Write-Host ("Created {0} shortcut(s)." -f $results.Count) -ForegroundColor Green
$results | Format-Table -AutoSize
