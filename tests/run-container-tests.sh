#!/usr/bin/env bash
set -euo pipefail

printf 'Server = http://geo.mirror.pkgbuild.com/$repo/os/$arch\n' \
    > /etc/pacman.d/mirrorlist
pacman -Sy --noconfirm archlinux-keyring ca-certificates ca-certificates-mozilla
update-ca-trust
pacman -Syu --noconfirm --needed base-devel jq arch-install-scripts

cp -a /src /work
chmod +x /work/tools/legit-install /work/tests/mock-bin/* \
    /work/tests/test-installer.sh /work/tests/test-hyprland-profile.sh \
    /work/tests/test-offline-repo.sh
cd /work
tests/test-installer.sh
tests/test-hyprland-profile.sh
tests/test-offline-repo.sh
