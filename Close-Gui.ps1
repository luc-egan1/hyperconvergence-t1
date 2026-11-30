param([int]$Port = 18080)
$ErrorActionPreference = 'Stop'
if ($Port -lt 1024 -or $Port -gt 65535) { throw 'Port invalide.' }
$pidFile = Join-Path $PSScriptRoot "tmp/gui-tunnel-$Port.pid"
if (-not (Test-Path -LiteralPath $pidFile)) { Write-Host 'Aucun tunnel enregistre.'; exit 0 }
$tunnelPid = [int](Get-Content -LiteralPath $pidFile -Raw).Trim()
$processInfo = Get-CimInstance Win32_Process -Filter "ProcessId = $tunnelPid"
if ($processInfo) {
    if ($processInfo.Name -ne 'ssh.exe' -or $processInfo.CommandLine -notmatch "127\.0\.0\.1:${Port}:" -or $processInfo.CommandLine -notmatch 'hciadmin@192\.168\.238\.10') {
        throw 'Le PID appartient a un autre processus. Aucun processus arrete.'
    }
    Stop-Process -Id $tunnelPid
}
Remove-Item -LiteralPath $pidFile
Write-Host 'Tunnel du GUI ferme. Les VM restent allumees.'
