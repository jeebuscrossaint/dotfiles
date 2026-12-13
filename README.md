# dotfiles

Hyprland · conky · ghostty · fish · micro · vicinae · lucent · strata · hyprlock · hypridle · hyprsunset · [coat](https://github.com/jeebuscrossaint/coat)

arch linux

On a fresh install, as your normal user (with sudo):

```sh
curl -LO apatel.co/dotfiles/rice.sh && sh rice.sh
```

Updates the system, installs git and fish, clones this repo to `~/dotfiles`,
makes fish the login shell, then runs `install.fish`: packages, links `linux/`
into `~`, applies coat. Log in on tty1 and type `mango`. Rerun `~/dotfiles/install.fish` any time; `-h` for options.

## minecraft

1.8.9 PvP in PrismLauncher, mods in `minecraft/mods.txt`. The installer asks.

## windows

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
scoop install pwsh uutils-coreutils git bat fastfetch gh
.\install.ps1
```

---

**extensions:** uBlock Origin · SponsorBlock · BetterCanvas · Return YouTube Dislike · Proton Pass · Dark Reader · Adaptive Tab Bar Color · Imagus

**wallpapers**

- https://github.com/rann01/IRIX-tiles
- https://github.com/dharmx/walls
- https://github.com/wallace-aph/tiles-and-such
- https://github.com/tile-anon/tiles
- https://github.com/peteroupc/classic-wallpaper
- https://github.com/makccr/wallpapers
- https://github.com/whoisYoges/lwalpapers
- https://github.com/Axenide/Wallpapers
