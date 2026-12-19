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

# fish_add_path is a ~0.5 ms function; this is the same check in builtins.
for p in ~/.local/bin ~/.cargo/bin
    contains -- $p $PATH; or set -gxp PATH $p
end

if status is-interactive

    # Coat theme. Since fish 4.3 theme colours are globals, so they must be set in
    # every shell (fish re-applies its default theme on each start). Sourcing the
    # file directly is what `fish_config theme choose coat` does, minus ~1.5 ms.
    string replace -rf '^(fish_\S+)' 'set -g $1' <~/.config/fish/themes/coat.theme | source

    # Plain functions: `alias` builds these same functions but costs ~0.4 ms.
    function jit --wraps git; git $argv; end
    function cl --wraps clear; clear $argv; end
    function 11 --wraps ping; ping 1.1.1.1 $argv; end
    function xcopy --wraps wl-copy; wl-copy $argv; end
    function ls --wraps lsd; lsd $argv; end
    function vi --wraps micro; micro $argv; end
    function doas --wraps sudo; sudo $argv; end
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
