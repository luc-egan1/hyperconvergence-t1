$ErrorActionPreference = 'Stop'

# Only the public key is sent to the guests. Existing authorized keys are kept.
$publicKeyPath = Join-Path $env:USERPROFILE '.ssh\id_ed25519.pub'
if (-not (Test-Path -LiteralPath $publicKeyPath)) {
    throw "Cle publique introuvable : $publicKeyPath"
}
$publicKey = (Get-Content -LiteralPath $publicKeyPath -Raw).Trim()
if ($publicKey -notmatch '^ssh-ed25519 [A-Za-z0-9+/=]+( .*)?$') {
    throw 'Format de cle publique inattendu.'
}

# Encoding avoids Windows PowerShell 5.1 removing quotes in native arguments.
$keyBase64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($publicKey))
$remoteScript = @'
set -eu
umask 077
mkdir -p "$HOME/.ssh"
touch "$HOME/.ssh/authorized_keys"
key=$(printf %s PUBLIC_KEY_BASE64 | base64 -d)
if ! grep -qxF -- "$key" "$HOME/.ssh/authorized_keys"; then
    printf '\n%s\n' "$key" >> "$HOME/.ssh/authorized_keys"
fi
chmod 700 "$HOME/.ssh"
chmod 600 "$HOME/.ssh/authorized_keys"
hostname
'@
$remoteScript = $remoteScript.Replace('PUBLIC_KEY_BASE64', $keyBase64).Replace("`r", '')
$scriptBase64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($remoteScript + "`n"))
$installKey = "echo $scriptBase64 | base64 -d | sh"
$nodes = @(
    @{ Name = 'hci01'; Address = '192.168.238.10' },
    @{ Name = 'hci02'; Address = '192.168.238.11' },
    @{ Name = 'hci03'; Address = '192.168.238.12' }
)

foreach ($node in $nodes) {
    $target = 'hciadmin@' + $node.Address
    Write-Host "Installation sur $($node.Name) ($target). Saisis le mot de passe si demande."
    & ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=yes $target $installKey
    if ($LASTEXITCODE -ne 0) { throw "Installation SSH echouee sur $($node.Name)." }

    & ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=yes $target hostname
    if ($LASTEXITCODE -ne 0) { throw "La connexion par cle ne fonctionne pas sur $($node.Name)." }
    Write-Host "Acces par cle valide pour $($node.Name)." -ForegroundColor Green
}
Write-Host 'Acces SSH valide sur les trois VM.' -ForegroundColor Green
