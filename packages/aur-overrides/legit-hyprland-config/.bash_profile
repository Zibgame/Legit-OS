[[ -f ~/.bashrc ]] && . ~/.bashrc

if command -v systemd-detect-virt >/dev/null 2>&1 \
   && [ "$(systemd-detect-virt)" = "oracle" ]; then
    export GSK_RENDERER=cairo
fi

if [[ $(tty) = /dev/tty1 && -z $WAYLAND_DISPLAY ]]; then
    legit_state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/legit"
    mkdir -p "$legit_state_dir"
    exec start-hyprland > "$legit_state_dir/hyprland.log" 2>&1
fi
