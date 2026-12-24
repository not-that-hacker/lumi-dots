if status is-login; and test -z "$WAYLAND_DISPLAY"; and test (tty) = /dev/tty1
    exec start-hyprland
end
if status is-interactive
    set -g fish_greeting
    set -gx STARSHIP_CONFIG ~/.config/starship/starship.toml
    test -f ~/.cache/wal/starship.toml; and set -gx STARSHIP_CONFIG ~/.cache/wal/starship.toml
    starship init fish | source
    alias ls 'eza --icons'
    alias la 'eza -a --icons'
    fastfetch
end
