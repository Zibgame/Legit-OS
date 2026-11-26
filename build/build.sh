#!/bin/bash
set -euo pipefail

umask 022

SRC_DIR="${SRC_DIR:-/legit-os}"
PROFILE_DIR="${PROFILE_DIR:-/tmp/legit-os-profile}"
WORK_DIR="${WORK_DIR:-/tmp/legit-os-work}"
OUT_DIR="${OUT_DIR:-/legit-os/out}"

cat > /etc/pacman.d/mirrorlist <<'MIRRORS'
Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch
Server = https://mirror.osbeck.com/archlinux/$repo/os/$arch
Server = https://mirror.rackspace.com/archlinux/$repo/os/$arch
Server = https://mirrors.kernel.org/archlinux/$repo/os/$arch
MIRRORS
hardened_xfer='XferCommand = /usr/bin/curl --connect-timeout 30 --retry 8 --retry-delay 5 --retry-all-errors -C - -f -L -o %o %u'
sed -i "/^\[options\]$/a $hardened_xfer" /etc/pacman.conf
find /var/cache/pacman/pkg -name '*.part' -delete 2>/dev/null || true

rm -rf "$PROFILE_DIR" "$WORK_DIR"
mkdir -p "$PROFILE_DIR" "$OUT_DIR"

cp -a /usr/share/archiso/configs/releng/. "$PROFILE_DIR/"

tar -C "$SRC_DIR/profile" -cf - . | tar -C "$PROFILE_DIR" -xf -

tar -C "$SRC_DIR/airootfs" -cf - . | tar -C "$PROFILE_DIR/airootfs" -xf -
tar -C "$SRC_DIR/branding" -cf - . | tar -C "$PROFILE_DIR/airootfs" -xf -
mkdir -p "$PROFILE_DIR/airootfs/etc/archinstall"
tar -C "$SRC_DIR/archinstall" -cf - . | tar -C "$PROFILE_DIR/airootfs/etc/archinstall" -xf -
tar -C "$SRC_DIR/tools" \
    --exclude=legit-info --exclude=legit-personalize --exclude=legit-vpn \
    --exclude=legit-tools-install --exclude=legit-ai-install \
    -cf - . | tar -C "$PROFILE_DIR/airootfs/usr/local/bin" -xf -
chmod 755 "$PROFILE_DIR"/airootfs/usr/local/bin/* 2>/dev/null || true
install -Dm644 "$SRC_DIR/packages/aur-tools.list" \
    "$PROFILE_DIR/airootfs/usr/share/legit/aur-tools.list"
for list in system offensive-tools dev-tools releng-essentials; do
    install -Dm644 "$SRC_DIR/packages/$list.list" \
        "$PROFILE_DIR/airootfs/usr/share/legit/$list.list"
done

ln -sf /dev/null "$PROFILE_DIR/airootfs/etc/systemd/system/systemd-loop@.service"

find "$SRC_DIR/packages" -name '*.list' -print0 | sort -z | xargs -0 cat \
    | grep -v '^\s*#' | sed '/^\s*$/d' | sort -u \
    > "$PROFILE_DIR/packages.x86_64"
if grep -qx '@nerd-fonts' "$PROFILE_DIR/packages.x86_64"; then
    sed -i '/^@nerd-fonts$/d' "$PROFILE_DIR/packages.x86_64"
    pacman -Sgq nerd-fonts >> "$PROFILE_DIR/packages.x86_64"
    sort -u -o "$PROFILE_DIR/packages.x86_64" "$PROFILE_DIR/packages.x86_64"

fi

AUR_LIST="$SRC_DIR/packages/aur-tools.list"
AUR_REPO=/tmp/legit-aur-repo
AUR_CACHE="${AUR_CACHE_DIR:-/aur-cache}"
BUILD_PACMAN_CONF=/tmp/legit-pacman.conf
mapfile -t AUR_PACKAGES < <(grep -v '^\s*#' "$AUR_LIST" | sed '/^\s*$/d')

if ((${#AUR_PACKAGES[@]})); then
    rm -rf "$AUR_REPO" /tmp/paru-bin /home/aurbuilder
    mkdir -p "$AUR_REPO"
    if [ -d "$AUR_CACHE" ]; then
        echo ">>> Seeding local AUR repository from the persistent cache..."
        find "$AUR_CACHE" -maxdepth 1 -type f -name '*-debug-*.pkg.tar.zst' -delete
        find "$AUR_CACHE" -maxdepth 1 -type f -name '*.pkg.tar.zst' \
            -exec cp -f '{}' "$AUR_REPO/" \;
    fi
    userdel -r aurbuilder 2>/dev/null || true
    useradd -m -s /bin/bash aurbuilder
    runuser -u aurbuilder -- bash -c \
        'mkdir -p ~/.gnupg && chmod 700 ~/.gnupg && printf "keyserver hkps://keyserver.ubuntu.com\nkeyserver-options timeout=30\n" > ~/.gnupg/gpg.conf'
    printf 'aurbuilder ALL=(ALL) NOPASSWD: /usr/bin/pacman\n' \
        > /etc/sudoers.d/legit-aurbuilder
    chmod 440 /etc/sudoers.d/legit-aurbuilder

    cat > /usr/local/bin/legit-robust-download <<'ROBUST_DOWNLOAD'
#!/bin/bash
output="$1"
url="$2"
attempt=0
until curl -gqL -C - --connect-timeout 30 --retry 10 --retry-all-errors \
        -o "$output" "$url"; do
    attempt=$((attempt + 1))
    if ((attempt >= 10)); then
        echo "ERROR: download failed after $attempt rounds: $url" >&2
        exit 1
    fi
    sleep $((attempt * 2))
done
ROBUST_DOWNLOAD
    chmod 755 /usr/local/bin/legit-robust-download
    cat >> /etc/makepkg.conf <<'ROBUST_DLAGENTS'

DLAGENTS=('https::/usr/local/bin/legit-robust-download %o %u'
          'http::/usr/local/bin/legit-robust-download %o %u')
ROBUST_DLAGENTS

    export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-1}"

    git clone -q --depth 1 https://aur.archlinux.org/paru-bin.git /tmp/paru-bin
    chown -R aurbuilder:aurbuilder /tmp/paru-bin
    runuser -u aurbuilder -- bash -c 'cd /tmp/paru-bin && makepkg --noconfirm --needed'
    pacman --noconfirm -U /tmp/paru-bin/*.pkg.tar.zst

    for package in "${AUR_PACKAGES[@]}"; do
        if [ -d "$SRC_DIR/packages/aur-overrides/$package" ]; then
            rm -f "$AUR_REPO"/"$package"-*.pkg.tar.zst
            rm -f "$AUR_CACHE"/"$package"-*.pkg.tar.zst 2>/dev/null || true
        fi
        artifact=$(find "$AUR_REPO" -maxdepth 1 -type f \
            -name "$package-*.pkg.tar.zst" ! -name "$package-debug-*.pkg.tar.zst" \
            -print -quit)
        if [ -n "$artifact" ]; then
            artifact_name=${artifact##*/}
            closure_ok=1
            while read -r dep; do
                [ -n "$dep" ] || continue
                dep=${dep%%[><=]*}
                pacman -Sp --noconfirm --print-format '%n' "$dep" >/dev/null 2>&1 && continue
                find "$AUR_REPO" -maxdepth 1 -type f \
                    -name "$dep-*.pkg.tar.zst" ! -name "$dep-debug-*.pkg.tar.zst" \
                    -print -quit | grep -q . && continue
                echo ">>> $artifact_name misses dependency '$dep'; forcing rebuild"
                closure_ok=0
            done < <(tar -xOf "$artifact" .PKGINFO 2>/dev/null | sed -n 's/^depend = //p')
            if ((closure_ok)); then
                echo ">>> Skipping already compiled AUR package: $package"
                continue
            fi
            rm -f "$AUR_REPO/$artifact_name"
            if [ -d "$AUR_CACHE" ]; then
                rm -f "$AUR_CACHE/$artifact_name"
            fi
        fi
        echo ">>> Building maintained AUR security tool: $package"
        aur_clone="/home/aurbuilder/.cache/paru/clone/$package"
        pkgbuild="$aur_clone/PKGBUILD"
        override_dir="$SRC_DIR/packages/aur-overrides/$package"
        if [ ! -f "$pkgbuild" ] && [ -d "$override_dir" ]; then
            pkgbuild="$override_dir/PKGBUILD"
        fi
        if [ ! -f "$pkgbuild" ]; then
            scratch_clone="/tmp/legit-aur-pkgbuild/$package"
            rm -rf "$scratch_clone"
            git clone -q --depth 1 "https://aur.archlinux.org/$package.git" "$scratch_clone"
            pkgbuild="$scratch_clone/PKGBUILD"
        fi
        for key in $(grep -oE '\b[A-F0-9]{40}\b' "$pkgbuild" 2>/dev/null | sort -u); do
            if ! runuser -u aurbuilder -- gpg --list-keys "$key" >/dev/null 2>&1; then
                echo ">>> Importing PGP key for $package: $key"
                for keyserver in hkps://keyserver.ubuntu.com hkp://keyserver.ubuntu.com:80 hkps://keys.openpgp.org; do
                    if runuser -u aurbuilder -- gpg --batch --keyserver "$keyserver" --recv-keys "$key"; then
                        break
                    fi
                done
            fi
        done
        built=0
        for attempt in 1 2 3 4 5; do
            override_dir="$SRC_DIR/packages/aur-overrides/$package"
            if [ -d "$override_dir" ]; then
                mapfile -t override_deps < <(
                    bash -c "source '$override_dir/PKGBUILD' >/dev/null 2>&1; printf '%s\n' \"\${depends[@]}\"" 2>/dev/null
                )
                for dep in "${override_deps[@]}"; do
                    [ -n "$dep" ] || continue
                    if ! pacman -Si "$dep" >/dev/null 2>&1; then
                        echo ">>> Installing AUR dependency of $package: $dep"
                        runuser -u aurbuilder -- paru --noconfirm --needed --skipreview --asdeps -S "$dep"
                    fi
                done
                build_dir="/home/aurbuilder/.cache/paru/clone/$package"
                rm -rf "$build_dir"
                mkdir -p "$build_dir"
                cp -a "$override_dir"/. "$build_dir"/
                chown -R aurbuilder:aurbuilder /home/aurbuilder/.cache
                case "$package" in
                    netexec)
                        pacman --noconfirm --needed -S git rust python-pip python-virtualenv
                        ;;
                    python-bloodhound-ce)
                        pacman --noconfirm --needed -S python-installer
                        ;;
                    legit-ai-cli)
                        pacman --noconfirm --needed -S nodejs npm
                        ;;
                esac
                build_command=(bash -c "cd '$build_dir' && makepkg --noconfirm --nodeps")
            else
                build_command=(paru --noconfirm --needed --skipreview -S "$package")
            fi
            if runuser -u aurbuilder -- "${build_command[@]}"; then
                built=1
                break
            fi
            echo "WARNING: $package build attempt $attempt failed; retrying..." >&2
            sleep $((attempt * 5))
        done
        if ((built == 0)); then
            echo "ERROR: $package failed after 5 build attempts." >&2
            exit 1
        fi
        new_artifact=$(find /home/aurbuilder/.cache/paru/clone -type f \
            -name "$package-*.pkg.tar.zst" ! -name "$package-debug-*.pkg.tar.zst" \
            | sort -V | tail -n 1)
        if [ -n "$new_artifact" ]; then
            artifact_name=${new_artifact##*/}
            cp -f "$new_artifact" "$AUR_REPO/"
            if [ -d "$AUR_CACHE" ]; then
                cp -f "$new_artifact" "$AUR_CACHE/"
            fi
            find "$AUR_REPO" -maxdepth 1 -type f \
                -name "$package-*.pkg.tar.zst" ! -name "$artifact_name" -delete
        fi
    done

    find /home/aurbuilder/.cache/paru/clone /tmp/paru-bin \
        -type f -name '*.pkg.tar.zst' ! -name '*-debug-*.pkg.tar.zst' \
        -exec cp -f '{}' "$AUR_REPO/" \; 2>/dev/null || true
    find "$AUR_REPO" -maxdepth 1 -type f -name '*-debug-*.pkg.tar.zst' -delete
    if [ -d "$AUR_CACHE" ]; then
        find "$AUR_REPO" -maxdepth 1 -type f -name '*.pkg.tar.zst' \
            -exec cp -f '{}' "$AUR_CACHE/" \;
    fi
    find "$AUR_CACHE" -maxdepth 1 -type f -name '*-debug-*.pkg.tar.zst' -delete 2>/dev/null || true
    repo-add "$AUR_REPO/legit-aur.db.tar.gz" "$AUR_REPO"/*.pkg.tar.zst

    install -d -m755 "$PROFILE_DIR/airootfs/usr/share/legit/aur-repo"
    cp -a "$AUR_REPO"/. "$PROFILE_DIR/airootfs/usr/share/legit/aur-repo/"

    cp "$PROFILE_DIR/pacman.conf" "$BUILD_PACMAN_CONF"
    cat >> "$BUILD_PACMAN_CONF" <<EOF

[legit-aur]
SigLevel = Never
Server = file://$AUR_REPO
EOF
else
    cp "$PROFILE_DIR/pacman.conf" "$BUILD_PACMAN_CONF"
fi
sed -i "/^\[options\]$/a $hardened_xfer" "$BUILD_PACMAN_CONF"

if ! grep -qx 'mkinitcpio-archiso' "$PROFILE_DIR/packages.x86_64"; then
    echo "ERROR: mkinitcpio-archiso missing from packages/system.list" >&2
    exit 1
fi

while read -r required_package; do
    if ! grep -qx "$required_package" "$PROFILE_DIR/packages.x86_64"; then
        echo "ERROR: ISO security baseline is missing: $required_package" >&2
        exit 1
    fi
done <<'REQUIRED_PACKAGES'
nmap
ffuf-bin
feroxbuster-bin
nuclei-bin
netexec
impacket
metasploit
python-pwntools
peass-ng
vim-nerdtree
vim-devicons
REQUIRED_PACKAGES

if ((${#AUR_PACKAGES[@]})); then
    test -f "$PROFILE_DIR/airootfs/usr/share/legit/aur-repo/legit-aur.db.tar.gz"
    for required_package in "${AUR_PACKAGES[@]}"; do
        if ! find "$PROFILE_DIR/airootfs/usr/share/legit/aur-repo" -maxdepth 1 \
            -type f -name "$required_package-*.pkg.tar.zst" -print -quit | grep -q .; then
            echo "ERROR: compiled installer package is missing: $required_package" >&2
            exit 1
        fi
    done
fi

mkarchiso -v -C "$BUILD_PACMAN_CONF" -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE_DIR"

echo
echo "==================================================================="
echo " build complete - ISO written to:"
find "$OUT_DIR" -maxdepth 1 -type f -name '*.iso' -printf ' %p (%k KiB)\n'
echo "==================================================================="
