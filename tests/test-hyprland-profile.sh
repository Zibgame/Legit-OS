#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE="$ROOT/packages/aur-overrides/legit-hyprland-config/.bash_profile"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

mkdir -p "$tmp_dir/bin" "$tmp_dir/home"

cat > "$tmp_dir/bin/tty" <<'EOF'
#!/bin/sh
printf '/dev/tty1\n'
EOF

cat > "$tmp_dir/bin/start-hyprland" <<'EOF'
#!/bin/sh
printf 'start-hyprland invoked\n'
EOF

cat > "$tmp_dir/bin/systemd-detect-virt" <<'EOF'
#!/bin/sh
printf 'none\n'
EOF

chmod +x "$tmp_dir/bin/tty" "$tmp_dir/bin/start-hyprland" \
    "$tmp_dir/bin/systemd-detect-virt"

HOME="$tmp_dir/home" \
PATH="$tmp_dir/bin:/usr/bin:/bin" \
WAYLAND_DISPLAY= \
bash --noprofile --norc -c 'source "$1"' _ "$PROFILE"

log="$tmp_dir/home/.local/state/legit/hyprland.log"
test -f "$log"
grep -qx 'start-hyprland invoked' "$log"

echo "Hyprland tty1 auto-start validated with a user-writable log"
