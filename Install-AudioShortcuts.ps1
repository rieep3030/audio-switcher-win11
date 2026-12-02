<#
.SYNOPSIS
    PC 内の有効な出力デバイスをスキャンし、デバイスごとの切り替えショートカットをデスクトップに作成する。

.DESCRIPTION
    ・同じフォルダーにある Set-AudioOutput.ps1 を使う。
    ・ショートカット名は「デバイス名.lnk」（エクスプローラー上は .lnk は表示されない）。
    ・ファイル名に使えない記号は削除する。削除後に名前が重なった場合は「 (2)」などを付ける。
    ・同名のショートカットがあれば上書きする（手動で設定したショートカットキーは引き継がれる）。
    ・ショートカットキーは割り当てない。
#>
$ErrorActionPreference = 'Stop'

$setScript = Join-Path $PSScriptRoot 'Set-AudioOutput.ps1'
if (-not (Test-Path -LiteralPath $setScript)) {
    Write-Host ("Set-AudioOutput.ps1 が見つかりません: {0}" -f $setScript) -ForegroundColor Red
    Write-Host 'Install-AudioShortcuts.ps1 と同じフォルダーに置いてください。'
    exit 1
}

$devices = @(& $setScript -List -AsObject)
if ($devices.Count -eq 0) {
    Write-Host '有効な出力デバイスが見つかりませんでした。' -ForegroundColor Yellow
    exit 1
}

$desktop    = [Environment]::GetFolderPath('Desktop')
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$invalid    = [IO.Path]::GetInvalidFileNameChars()
$shell      = New-Object -ComObject WScript.Shell
$used       = @{}
$results    = @()

foreach ($dev in $devices) {
    # ファイル名に使えない文字を削除
    $base = -join ($dev.Name.ToCharArray() | Where-Object { $invalid -notcontains $_ })
    $base = $base.Trim().TrimEnd('.')
    if ([string]::IsNullOrWhiteSpace($base)) { $base = '出力デバイス' }

    # 名前の重なりを避ける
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
    $sc.Arguments        = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}" -Id "{1}"' -f $setScript, $dev.Id
    $sc.WorkingDirectory = $PSScriptRoot
    $sc.Description      = '出力デバイスを切り替え: ' + $dev.Name
    $sc.Save()

    $results += [pscustomobject]@{ Device = $dev.Name; Shortcut = $lnkPath }
}

Write-Host ("{0} 件のショートカットを作成しました。" -f $results.Count) -ForegroundColor Green
$results | Format-Table -AutoSize
