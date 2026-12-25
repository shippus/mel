#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Kernel: replace Fedora's kernel with Universal Blue's signed OGC kernel
for pkg in kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra; do
    rpm --erase "$pkg" --nodeps || true
done
rm -rf /usr/lib/modules/*

# The kernel-install hooks (rpm-ostree, dracut) fail inside a container build.
# Neutralize them during the install; dracut is run explicitly further down.
hooks="05-rpmostree.install 50-dracut.install"
ls -l /usr/lib/kernel/install.d/
for h in $hooks; do
    if [ -e "/usr/lib/kernel/install.d/$h" ]; then
        mv "/usr/lib/kernel/install.d/$h" "/usr/lib/kernel/install.d/$h.bak"
        printf '#!/bin/sh\nexit 0\n' > "/usr/lib/kernel/install.d/$h"
        chmod +x "/usr/lib/kernel/install.d/$h"
    fi
done

dnf5 -y install \
    /ctx/kernel-rpms/kernel-core-*.rpm \
    /ctx/kernel-rpms/kernel-modules-*.rpm \
    /ctx/kernel-rpms/kernel-7*.rpm

# Japanese input and ibus
dnf5 -y install ibus ibus-mozc google-noto-sans-jp-fonts google-noto-serif-jp-fonts

# Extra repos


for h in $hooks; do
    if [ -e "/usr/lib/kernel/install.d/$h.bak" ]; then
        mv -f "/usr/lib/kernel/install.d/$h.bak" "/usr/lib/kernel/install.d/$h"
    fi
done

# bootc images keep kernels under /usr/lib/modules, never in /boot
find /boot -mindepth 1 -delete

kver="$(ls /usr/lib/modules)"
test "$(echo "$kver" | wc -l)" -eq 1
echo "kernel: $kver"

### NVIDIA: Universal Blue open kernel modules + userspace (same tag as the kernel)
dnf5 -y install /ctx/akmods-nvidia/ublue-os/ublue-os-nvidia-addons-*.rpm
dnf5 -y --enable-repo=fedora-nvidia install \
    /ctx/akmods-nvidia/nvidia/*.x86_64.rpm \
    /ctx/akmods-nvidia/nvidia/*.noarch.rpm \
    /ctx/akmods-nvidia/nvidia/*.i686.rpm \
    /ctx/akmods-nvidia/kmods/kmod-nvidia-*.rpm \
    egl-wayland libva-nvidia-driver \
    mesa-dri-drivers.i686 mesa-filesystem.i686 mesa-libEGL.i686 \
    mesa-libGL.i686 mesa-libgbm.i686 mesa-vulkan-drivers.i686

# Load NVIDIA from the initramfs instead of omitting it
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

bash /ctx/packages.sh

dnf5 clean all
