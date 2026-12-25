#!/bin/bash
set -euo pipefail
ssh -o BatchMode=yes -o StrictHostKeyChecking=yes root@nas1 bash -s <<'PVE'
set -euo pipefail
[[ $(hostname -s) = nas1 ]]
cd /root/pki-setup
echo "4f88f4209de50813d8054ab97309e7169a580206a0c4ea04f375d36c4846d50e  rocky.qcow2" |sha256sum -c -
test ! -e /etc/pve/qemu-server/810.conf
test -s access.pub
test ! -e /var/lib/vz/snippets/ca1-vendor.yaml
cat >/var/lib/vz/snippets/ca1-vendor.yaml <<'VENDOR'
#cloud-config
ssh_pwauth: false
packages:
  - qemu-guest-agent
  - firewalld
  - chrony
  - jq
  - bind-utils
runcmd:
  - systemctl enable --now qemu-guest-agent
  - systemctl enable --now chronyd
VENDOR
qm create 810 --name ca1 --ostype l26 --memory 2048 --cores 2 --cpu host --net0 virtio,bridge=vmbr0 --scsihw virtio-scsi-single --agent enabled=1 --onboot 1 --serial0 socket --vga serial0 --tags infrastructure
qm set 810 --scsi0 local-lvm:0,import-from=/root/pki-setup/rocky.qcow2,discard=on,iothread=1,ssd=1 >/root/pki-setup/import.log
qm resize 810 scsi0 32G
qm set 810 --boot order=scsi0 --ide2 local-lvm:cloudinit --ciuser smarz --sshkeys /root/pki-setup/access.pub --ipconfig0 ip=dhcp --nameserver 10.0.0.208 --searchdomain homelab.home --cicustom vendor=local:snippets/ca1-vendor.yaml
qm start 810
qm config 810 | grep -E '^(name|net0|ipconfig0|scsi0):'
PVE
