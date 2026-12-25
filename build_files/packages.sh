#!/bin/bash

set -ouex pipefail

### Third-party repos

# RPM Fusion. NVIDIA comes from negativo17 (Universal Blue), so keep RPM Fusion's NVIDIA packages out.
dnf5 -y install \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
for f in /etc/yum.repos.d/rpmfusion-*.repo /usr/share/dnf5/repos.d/rpmfusion-*.repo; do
    [ -e "$f" ] || continue
    sed -i '/^\[/a excludepkgs=*nvidia*' "$f"
done

# Terra: base repo only (its mesa and nvidia subrepos would fight the NVIDIA setup)
dnf5 -y install --nogpgcheck --repofrompath "terra,https://repos.fyralabs.com/terra$(rpm -E %fedora)" terra-release

### Packages (edit build_files/packages.txt)
mapfile -t pkgs < <(grep -vE '^\s*(#|$)' /ctx/packages.txt)
dnf5 -y install "${pkgs[@]}"

### Services and default boot target
systemctl set-default graphical.target
systemctl enable gdm.service NetworkManager.service
