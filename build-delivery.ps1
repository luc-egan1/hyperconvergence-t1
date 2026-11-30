$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Path 'livrables' -Force | Out-Null
    # Explicit allowlist: no credentials, VM disks, kubeconfigs or temporary logs.
    $paths = @(
        'ansible', 'docs', 'gui', '.gitattributes', 'README.md', 'VERSION', 'CHANGELOG.md', 'EXPLOITATION.md', 'VALIDATION.md',
        'debian-demo.yaml', 'create-demo.ps1', 'cold-migrate.sh',
        'setup-ssh.ps1', 'setup-ansible-access.ps1', 'Invoke-Hci.ps1',
        'guest-before.sh', 'guest-after.sh', 'install-cdi.sh', 'build-delivery.ps1', 'Open-Gui.ps1', 'Close-Gui.ps1',
        'VIRT-07 µprojet HCI from scratch.pdf', 'VIRT-07 µprojet HCI from scratch fiche info.docx'
    )
    Compress-Archive -Path $paths -DestinationPath 'livrables/hci-ansible-docs.zip' -Force
    $archiveHash = Get-FileHash -LiteralPath 'livrables/hci-ansible-docs.zip' -Algorithm SHA256
    "$($archiveHash.Hash.ToLower())  hci-ansible-docs.zip" | Set-Content -LiteralPath 'livrables/SHA256SUMS.txt' -Encoding ascii
    Get-Item -LiteralPath 'livrables/hci-ansible-docs.zip' | Select-Object FullName, Length
} finally {
    Pop-Location
}
