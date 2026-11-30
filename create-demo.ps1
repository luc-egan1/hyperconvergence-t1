$ErrorActionPreference = 'Stop'
$publicKey = (Get-Content -LiteralPath (Join-Path $env:USERPROFILE '.ssh\id_ed25519.pub') -Raw).Trim()
if ($publicKey -notmatch '^ssh-ed25519 [A-Za-z0-9+/=]+( .*)?$') { throw 'Cle publique invalide.' }
$manifest = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'debian-demo.yaml') -Raw).Replace('REPLACE_WITH_PUBLIC_KEY', $publicKey)
$manifestBase64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($manifest.Replace("`r", '')))
$remoteScript = "set -eu`nmkdir -p ~/hci/manifests`necho $manifestBase64 | base64 -d > ~/hci/manifests/debian-demo.yaml`nkubectl apply -f ~/hci/manifests/debian-demo.yaml`nkubectl get dv,pvc,vm -n hci-demo`n"
$encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($remoteScript))
& ssh -o BatchMode=yes -o ConnectTimeout=10 hciadmin@192.168.238.10 "echo $encoded | base64 -d | bash"
exit $LASTEXITCODE
