[CmdletBinding()]
param([switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$root = 'D:\Games\LeiGod_Acc'
$exe = Join-Path $root 'leigod.exe'
$asar = Join-Path $root 'resources\renderer.asar'
$backup = Join-Path $env:USERPROFILE 'GamewareCleanerBackup'
$expected = $null
foreach ($d in (Get-ChildItem -LiteralPath $backup -Directory -Filter 'leigod-*' | Sort-Object Name -Descending)) {
    $file = Join-Path $d.FullName 'manifest.json'
    if (Test-Path -LiteralPath $file) {
        $m = [IO.File]::ReadAllText($file) | ConvertFrom-Json
        if ($m.root -eq $root -and $m.rendererInstalledSha256 -and -not $m.restoredAt) {
            $expected = $m.rendererInstalledSha256
            break
        }
    }
}
if (-not $expected) { throw '找不到此安装目录的补丁记录，请先运行 1-应用补丁。' }
function Test-InstalledRenderer {
    $hash = (Get-FileHash -LiteralPath $asar -Algorithm SHA256).Hash
    Write-Host ("{0:HH:mm:ss}  界面文件 SHA256  {1}" -f (Get-Date), $hash)
    return ($hash -eq $expected)
}
if (-not (Test-InstalledRenderer)) { throw ('启动前文件已与安装记录不同。记录值为 ' + $expected + '。请先退出雷神并运行 1-应用补丁。') }
if ($CheckOnly) { return }
Start-Process -FilePath $exe -WorkingDirectory $root
Write-Host '已请求打开雷神主程序。将在 10 秒和 30 秒时核对界面文件。'
foreach ($delay in 10,20) {
    Start-Sleep -Seconds $delay
    if (-not (Test-InstalledRenderer)) { throw '启动期间界面文件被替换。请保留本窗口的时间和哈希，用于定位写入进程。' }
}
Write-Host '30 秒内界面文件与补丁记录一致。请在雷神窗口中确认系统设置和加速功能。'