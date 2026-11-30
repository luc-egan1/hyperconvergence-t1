param(
    [Parameter(Mandatory = $true)][string]$ScriptPath,
    [string]$Address = '192.168.238.10',
    [string]$User = 'hciadmin',
    [int]$Port = 22,
    [string]$KnownHostsFile
)
$ErrorActionPreference = 'Stop'
$scriptText = (Get-Content -LiteralPath $ScriptPath -Raw).Replace("`r", '')
$encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($scriptText + "`n"))
$sshOptions = @('-o', 'BatchMode=yes', '-o', 'ConnectTimeout=10', '-o', 'StrictHostKeyChecking=yes', '-p', "$Port")
if ($KnownHostsFile) { $sshOptions += @('-o', "UserKnownHostsFile=$KnownHostsFile") }
& ssh @sshOptions "$User@$Address" "echo $encoded | base64 -d | bash"
exit $LASTEXITCODE
