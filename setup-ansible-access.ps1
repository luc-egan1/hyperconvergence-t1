$ErrorActionPreference = 'Stop'
$keyLines = & ssh -o BatchMode=yes -o ConnectTimeout=10 hciadmin@192.168.238.10 'cat ~/.ssh/hci_ansible_ed25519.pub'
if ($LASTEXITCODE -ne 0) { throw 'Cle publique du controleur inaccessible.' }
$controllerKey = ($keyLines -join "`n").Trim()
if ($controllerKey -notmatch '^ssh-ed25519 [A-Za-z0-9+/=]+( .*)?$') { throw 'Format de cle inattendu.' }
$restrictedKey = 'from="192.168.238.10",no-agent-forwarding,no-port-forwarding,no-X11-forwarding,no-pty ' + $controllerKey
$keyEncoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($restrictedKey))
foreach ($workerAddress in @('192.168.238.11', '192.168.238.12')) {
    $scriptText = @'
set -eu
umask 077
mkdir -p "$HOME/.ssh"
touch "$HOME/.ssh/authorized_keys"
key=$(echo KEY_BASE64 | base64 -d)
if ! grep -qxF -- "$key" "$HOME/.ssh/authorized_keys"; then
  printf '\n%s\n' "$key" >> "$HOME/.ssh/authorized_keys"
fi
chmod 700 "$HOME/.ssh"
chmod 600 "$HOME/.ssh/authorized_keys"
'@
    $scriptText = $scriptText.Replace('KEY_BASE64', $keyEncoded).Replace("`r", '')
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($scriptText + "`n"))
    & ssh -o BatchMode=yes -o ConnectTimeout=10 "hciadmin@$workerAddress" "echo $encoded | base64 -d | bash"
    if ($LASTEXITCODE -ne 0) { throw "Installation de cle echouee sur $workerAddress." }
}
# Reuse the host keys already trusted by the Windows SSH client.
$knownHostLines = @()
foreach ($workerAddress in @('192.168.238.11', '192.168.238.12')) {
    $found = & ssh-keygen -F $workerAddress -f (Join-Path $env:USERPROFILE '.ssh\known_hosts')
    if ($LASTEXITCODE -ne 0) { throw "Cle hote non connue pour $workerAddress." }
    $knownHostLines += $found | Where-Object { $_ -and -not $_.StartsWith('#') }
}
$knownEncoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($knownHostLines -join "`n") + "`n"))
$trustScript = @'
set -eu
umask 077
touch "$HOME/.ssh/known_hosts"
echo KNOWN_BASE64 | base64 -d | while IFS= read -r entry; do
  if ! grep -qxF -- "$entry" "$HOME/.ssh/known_hosts"; then
    printf '%s\n' "$entry" >> "$HOME/.ssh/known_hosts"
  fi
done
chmod 600 "$HOME/.ssh/known_hosts"
'@
$trustScript = $trustScript.Replace('KNOWN_BASE64', $knownEncoded).Replace("`r", '')
$trustEncoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($trustScript + "`n"))
& ssh -o BatchMode=yes hciadmin@192.168.238.10 "echo $trustEncoded | base64 -d | bash"
if ($LASTEXITCODE -ne 0) { throw 'Installation des cles hote echouee.' }
Write-Host 'Acces du controleur Ansible configure vers les deux workers.'
