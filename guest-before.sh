set -eu
timeout 90 cloud-init status --wait
hostname
systemctl is-active qemu-guest-agent
printf 'Preuve de persistance HCI creee avant migration a froid\n' > "$HOME/preuve-hci.txt"
date -u '+%Y-%m-%dT%H:%M:%SZ' >> "$HOME/preuve-hci.txt"
sync
cat "$HOME/preuve-hci.txt"
sha256sum "$HOME/preuve-hci.txt"
printf 'machine-id='
cat /etc/machine-id
printf 'boot-id='
cat /proc/sys/kernel/random/boot_id
findmnt /
