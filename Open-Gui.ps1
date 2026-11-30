param([int]$Port = 18080)
$ErrorActionPreference = 'Stop'
if ($Port -lt 1024 -or $Port -gt 65535) { throw 'Choisir un port entre 1024 et 65535.' }
$stateDir = Join-Path $PSScriptRoot 'tmp'
New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
$pidFile = Join-Path $stateDir "gui-tunnel-$Port.pid"
$listener = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($listener) {
    if (Test-Path -LiteralPath $pidFile) {
        $savedPid = (Get-Content -LiteralPath $pidFile -Raw).Trim()
        if ($listener.OwningProcess -contains [int]$savedPid) {
            Write-Host "Tunnel deja actif : http://127.0.0.1:$Port"
            exit 0
        }
    }
    throw "Port $Port deja utilise par un autre processus. Choisir -Port 18081 par exemple."
}
$serviceLines = & ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=yes hciadmin@192.168.238.10 'kubectl get service kubevirt-manager -n kubevirt-manager -o json'
if ($LASTEXITCODE -ne 0) { throw 'Service du GUI inaccessible via SSH.' }
$serviceInfo = ($serviceLines -join "`n") | ConvertFrom-Json
$serviceAddress = $serviceInfo.spec.clusterIP
if ($serviceAddress -notmatch '^\d{1,3}(\.\d{1,3}){3}$') { throw 'Adresse du service invalide.' }
if ($serviceInfo.spec.type -ne 'ClusterIP') { throw 'Le service GUI doit rester de type ClusterIP.' }
$sshArgs = @('-N', '-o', 'BatchMode=yes', '-o', 'StrictHostKeyChecking=yes', '-o', 'ExitOnForwardFailure=yes', '-o', 'ServerAliveInterval=30', '-o', 'ServerAliveCountMax=3', '-L', "127.0.0.1:${Port}:${serviceAddress}:8080", 'hciadmin@192.168.238.10')
$tunnel = Start-Process -FilePath (Get-Command ssh.exe).Source -ArgumentList $sshArgs -WindowStyle Hidden -PassThru -RedirectStandardError (Join-Path $stateDir "gui-tunnel-$Port.err")
Set-Content -LiteralPath $pidFile -Value $tunnel.Id -Encoding ascii
for ($attempt = 0; $attempt -lt 15; $attempt++) {
    Start-Sleep -Milliseconds 500
    $tunnel.Refresh()
    if ($tunnel.HasExited) { throw "Tunnel SSH termine. Voir tmp/gui-tunnel-$Port.err." }
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/" -TimeoutSec 3 -UseBasicParsing
        if ($response.StatusCode -eq 200) {
            Write-Host "GUI disponible : http://127.0.0.1:$Port"
            Write-Host "Tunnel SSH PID $($tunnel.Id), limite a la boucle locale Windows."
            exit 0
        }
    } catch { }
}
throw 'Le tunnel est lance mais le GUI ne repond pas encore. Verifier le deployment et le journal du tunnel.'
