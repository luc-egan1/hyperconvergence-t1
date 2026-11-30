set -eu
hostname
cloud-init status
systemctl is-active qemu-guest-agent
cat "$HOME/preuve-hci.txt"
sha256sum "$HOME/preuve-hci.txt"
printf 'machine-id='
cat /etc/machine-id
printf 'boot-id='
cat /proc/sys/kernel/random/boot_id
findmnt /
