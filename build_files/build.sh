#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ directory of the git repo to root (/)
cp -avf "/ctx/system_files"/. /

# Kernel: Replace Fedora Kernel with Universal Blue Kernel
for pkg in kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra; do
	rpm --erase "$pkg" --nodeps || true
done
rm -rf /usr/lib/modules/*

dnf5 -y install \
	/ctx/kernel-rpms/kernel-core-*.rpm \
	/ctx/kernel-rpms/kernel-modules-*.rpm \
	/ctx/kernel-rpms/kernel-7*.rpm

# bootc images keep kerneles under /usr/lib/modules, traditional distros in /boot
find /boot -mindepth 1 -delete
kver="$(ls /usr/lib/modules)"
test "$(echo "$kver" | wc -l)" -eq 1
echo "kernel: $kver"

# NVIDIA
dnf5 -y install /ctx/akmods-nvidia/ublue-os/ublue-os-nvidia-addons-*.rpm
dnf5 -y --enable-repo=fedora-nvidia install \
    /ctx/akmods-nvidia/nvidia/*.x86_64.rpm \
    /ctx/akmods-nvidia/nvidia/*.noarch.rpm \
    /ctx/akmods-nvidia/nvidia/*.i686.rpm \
    /ctx/akmods-nvidia/kmods/kmod-nvidia-*.rpm \
    egl-wayland libva-nvidia-driver \
    mesa-dri-drivers.i686 mesa-filesystem.i686 mesa-libEGL.i686 \
    mesa-libGL.i686 mesa-libgbm.i686 mesa-vulkan-drivers.i686

# Load NVIDIA from the initramfs
sed -i 's@omit_drivers@force_drivers@g' /usr/lib/dracut/dracut.conf.d/99-nvidia.conf

depmod -a "$kver"
modinfo -k "$kver" -F signer nvidia | grep -q 'ublue kernel'

### Initramfs: rebuild for the new kernel and verify what boot needs is inside
img="/usr/lib/modules/$kver/initramfs.img"
env DRACUT_NO_XATTR=1 dracut --no-hostonly --reproducible --add ostree -vf "$img" "$kver"
lsinitrd "$img" > /tmp/initrd.list
grep -q 'nvidia\.ko' /tmp/initrd.list
grep -q 'nvidia-drm\.ko' /tmp/initrd.list
grep -q 'ostree-prepare-root' /tmp/initrd.list

dnf5 clean all
