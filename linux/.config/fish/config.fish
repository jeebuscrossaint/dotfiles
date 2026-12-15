set -g fish_greeting

set -x EDITOR micro
set -x TERMINAL kitty

# tty1 autologins (getty override) straight into mango, unlocked. exec, so a
# crash restarts getty instead of leaving a logged-in shell.
# `touch ~/.config/no-autostart` from tty2 stops it if mango ever crash-loops.
# The fd limit is raised here too: see the mango function below.
if status is-login; and test (tty) = /dev/tty1; and not set -q WAYLAND_DISPLAY; and not test -e ~/.config/no-autostart
    ulimit -S -n (ulimit -H -n)
    exec mango
end
set -x LANG en_US.UTF-8
set -x LC_ALL en_US.UTF-8

set -x XDG_DATA_DIRS /usr/local/share:/usr/share:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share

fish_add_path ~/.local/bin ~/.cargo/bin

if status is-interactive

    # Coat theme — only re-apply when the theme file has changed. `fish_config theme
    # choose` is ~1.5ms of work, so it stays behind the stamp file.
    if test ~/.config/fish/themes/coat.theme -nt ~/.config/fish/themes/.coat.applied
        fish_config theme choose coat
        touch ~/.config/fish/themes/.coat.applied
    end

    alias jit="git"
    alias cl="clear"
    alias 11="ping 1.1.1.1"
    alias xcopy="wl-copy"
    alias ls="lsd"
    alias vi="micro"
    alias doas="sudo"
    # bash's `!!`: expands to the previous command as you type it, so `sudo !!`
    # works and shows what it will run before Enter.
    function __last_history_item
        echo $history[1]
    end
    abbr -a !! --position anywhere --function __last_history_item

    # mango does not raise its fd limit, so at the inherited 1024 it stays
    # responsive but stops accepting new clients. `-p` rejects a broken config
    # here instead of on a black screen.
    function mango --wraps mango
        ulimit -S -n (ulimit -H -n)
        command mango -p >/dev/null; or begin
            command mango -p
            return 1
        end
        command mango $argv
    end
end
