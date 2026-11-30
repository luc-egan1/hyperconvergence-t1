#!/usr/bin/env bash
set -euo pipefail
# Run as hciadmin on hci01. No system-wide Python packages are changed.
mkdir -p "$HOME/hci/tools" "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if [ ! -f "$HOME/.ssh/hci_ansible_ed25519" ]; then
    ssh-keygen -q -t ed25519 -N '' -C hci-ansible-controller -f "$HOME/.ssh/hci_ansible_ed25519"
fi
curl -fsSL --retry 3 https://bootstrap.pypa.io/virtualenv.pyz -o "$HOME/hci/tools/virtualenv.pyz"
python3 "$HOME/hci/tools/virtualenv.pyz" "$HOME/hci/ansible-venv"
"$HOME/hci/ansible-venv/bin/pip" install -r "$(dirname "$0")/requirements-controller.txt"
"$HOME/hci/ansible-venv/bin/ansible-galaxy" collection install -r "$(dirname "$0")/requirements.yml"
echo 'Controleur installe. Autoriser sa cle publique sur les workers puis lancer audit.yml.'
