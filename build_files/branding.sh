#!/bin/bash

set -ouex pipefail

# Rename the OS. ID, ID_LIKE and VERSION_ID stay untouched: dnf, repo URLs and scripts rely on them.
f="$(readlink -f /etc/os-release)"
ver="$(. "$f" && echo "$VERSION_ID")"
sed -i \
    -e 's/^NAME=.*/NAME="MEL"/' \
    -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"Mejiro Enterprise Linux ${ver}\"/" \
    "$f"
cat "$f"
