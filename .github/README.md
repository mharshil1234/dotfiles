# dotfiles

My Arch Linux desktop setup: Hyprland with the Quickshell "illogical-impulse" shell, my own top bar and lock screen, theme, terminal and system tweaks. It only sets up the OS; it doesn't install my personal apps.

It's based on [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland), but **this repo is self-contained**. end-4's package recipes and shell code are included (GPL-3.0, credited in `.bootstrap/pkgbuilds/LICENSE-dots-hyprland`), so you don't need to clone end-4's repo.

## Install on a fresh Arch Linux

Start from a minimal Arch install (with `sudo`, networking and your normal user), then log in as that user and run:

```bash
sudo pacman -S --needed git
git clone https://github.com/mharshil1234/dotfiles /tmp/dotfiles
bash /tmp/dotfiles/.bootstrap/install.sh
```

### What the installer does
1. **Restores the dotfiles** into your home folder as a bare repo (`~/.dotfiles`). Any default files in the way are moved to `~/.dotfiles-conflicts/`. Paths in a few generated settings files are pointed at your own home folder.
2. **Installs yay** (AUR helper).
3. **Installs the official-repo packages** the desktop needs, from `.bootstrap/packages-repo.txt`, skipping any that no longer exist.
4. **Builds the desktop packages** from `.bootstrap/pkgbuilds/` (Hyprland, Quickshell, fonts, themes, portals, screenshot tools and so on).
5. **Installs the AUR packages** from `.bootstrap/packages-aur.txt`, then **your own apps** if you have a `~/.bootstrap/packages-personal.txt` (see "Make it yours").
6. **Creates the Python environment** the shell needs (`~/.local/state/quickshell/.venv`), and **installs Spicetify**. If Spotify has already been opened once, it also applies the MaterialYou theme.
7. **Sets up the system:** `video`/`i2c`/`input` groups, `i2c-dev`, ydotool and Bluetooth.
8. **Applies my tweaks:** power-profiles-daemon instead of TLP, the ufw firewall, reflector mirrors (India/Singapore), weekly package-cache cleanup, and the Plasma Login Manager.
9. **Sets the theme defaults:** adw-gtk3-dark and the Bibata cursor.

The installer is safe to re-run: it skips anything already done and lists whatever failed at the end.

### Finish by hand (the installer reminds you)
1. Reboot, and log in to the **Hyprland** session.
2. Generate colors from the wallpaper:
   ```bash
   ~/.config/quickshell/ii/scripts/colors/switchwall.sh --noswitch
   ```
3. **Auto-login to the lock screen:** run `kcmshell6 kcm_plasmalogin`, turn on automatic login for your user, and pick session **Hyprland**.
4. **Snapshots:** run `sudo timeshift-launcher`, choose RSYNC on the root partition, exclude home folders, and schedule Daily (keep 5) and Weekly (keep 3).
5. **Spotify theme:** if the installer skipped it, open Spotify once and log in, close it, then run `spicetify backup apply`. Run that again after every Spotify update.
6. **Your git identity:** it's kept out of the repo, in `~/.gitconfig.local`:
   ```bash
   git config --file ~/.gitconfig.local user.name  "Your Name"
   git config --file ~/.gitconfig.local user.email "you@example.com"
   ```

### Make it yours
- **Hardware:** the package list matches my laptop (Intel CPU/GPU, `intel-ucode`). On AMD or NVIDIA, edit `.bootstrap/packages-repo.txt` before installing.
- **Mirrors:** `.bootstrap/system/reflector.conf` picks India/Singapore mirrors. Change `--country` to yours.
- **Your own apps:** the repo only installs the desktop. List the apps you use (browsers, editors, …), one package name per line, in `~/.bootstrap/packages-personal.txt`. That file isn't part of the repo, and the installer installs whatever is in it.
- **Wallpaper and colors:** pick a wallpaper in the shell; every app recolors to match.
- **Calendar in the clock popup:** put your calendars' iCal links, one per line, in `~/.config/illogical-impulse/calendars.txt` (kept out of the repo; for Google Calendar: Settings → your calendar → Integrate calendar → *Secret address in iCal format*). Treat these links like passwords.
- **Your own copy:** fork this repo, and set `DOTFILES_REPO=https://github.com/<you>/dotfiles.git` when running the installer so `dots push` goes to your fork.

## What's in here

| Area | Where | Notes |
|---|---|---|
| Installer | `.bootstrap/` | `install.sh`, package lists, end-4's PKGBUILDs, Python requirements, reflector config |
| Hyprland | `.config/hypr/` | My changes are in `custom/`: 1px focused-window border in a wallpaper-accent gradient, startup apps (Spotify opens only after the boot lock screen is unlocked, `scripts/spotify-after-unlock.sh`), `Super+Shift+1–9`, kitty-first terminal, cursor env, hyprlock fallback. The gesture change stays in `hyprland/general.lua` because Hyprland can't remove a default gesture from `custom/`. |
| Top bar | `.config/quickshell/ii/modules/ii/bar/` | Custom "islands" bar (`IslandBarContent.qml` + `IslandWorkspaces`, `WindowInfo`, `SpotifyPill`, `StatusIndicators`, `BatteryPill`): launcher, window title on an 82% strip, CPU/RAM/swap rings, workspaces with app icons (numbers over the icons while Super is held), Spotify pill that opens the media popup under it on hover (click pins it open), screenshot/keyboard/dark-mode tools, status icons (right-click for Do not disturb: 1 hour, until 8:00 tomorrow, or until turned off), battery bar (amber in power-saver mode; hover for time left and power mode), stacked clock (hover for today's and tomorrow's calendar events, see "Make it yours"). To go back to the stock bar, change `IslandBarContent` to `BarContent` in `Bar.qml`. |
| Cheat sheet | `.config/quickshell/ii/modules/ii/cheatsheet/` | `Super+/` lists every shortcut, including my own, without duplicates, in the island style |
| Pop-ups | `.config/quickshell/ii/modules/ii/onScreenDisplay/OsdValueIndicator.qml`, `modules/common/widgets/NotificationGroup.qml` | Volume/brightness pop-up and notification pop-ups styled like the bar islands (82% translucent, thin outline); urgent notifications get a red stripe |
| Lock screen | `.config/quickshell/ii/modules/ii/lock/LockSurface.qml` | Centered clock, greeting, date, stats bar, a Spotify-only media card, power buttons bottom-right. Also shown at boot (auto-login + lock on startup). |
| Battery alerts | `.config/quickshell/ii/modules/ii/batteryWarning/` | Card at the top of the screen at 20% / 10% / 5%, suspend at 2%, "unplug" note at 80% |
| Media | `.config/quickshell/ii/modules/ii/mediaControls/` | Media popup and bar show Spotify only |
| Shell settings | `.config/illogical-impulse/config.json` | Battery thresholds, lock on startup, weather by IP location (GPS off) |
| Colors | `.config/matugen/` | Templates that turn the wallpaper into colors for every app (see Notes) |
| Wallpaper | `Pictures/Wallpapers/` | |
| Terminal | `.config/kitty/`, `.config/foot/`, `.config/fish/`, `.config/starship.toml`, `.config/fastfetch/` | kitty at 0.82 opacity with rounded tabs in wallpaper colors; fish for interactive use (bash stays the login shell), a starship prompt of rounded pills in wallpaper colors (folder, git branch, git status, time for commands of 2 s+, exit code on failure), with a notification when a command of 15 s+ finishes in a terminal you're not looking at; fastfetch with the sword image logo (`sword.png`, dimmed to 70%) |
| Spotify | `.config/spicetify/`, `.config/spotify-launcher.conf` | Spicetify MaterialYou theme, colors from the wallpaper, rounded corners. Runs natively on Wayland. The Spotify window is 82% opaque like the terminal |
| VS Code | `.config/Code - OSS/User/settings.json`, `.config/code-flags.conf` | Default Dark Modern with UI accents from the wallpaper (code area untouched), JetBrains Mono. The window is 96% opaque |
| Video | `.config/mpv/` | uosc controls (wallpaper colors) + thumbfast seek-bar previews |
| System monitor | `.config/btop/` | btop with terminal colors and a transparent background |
| File manager | `.config/darklyrc` | Dolphin 80% translucent |
| Theme | `.config/gtk-3.0/`, `.config/gtk-4.0/`, `.config/Kvantum/`, `.config/kdeglobals`, `.config/qt6ct/`, `.config/xsettingsd/`, `.gtkrc-2.0`, `.icons/default/`, `.config/kcminputrc` | adw-gtk3 with wallpaper colors, Bibata-Modern-Classic cursor |
| Other | `.config/fuzzel/`, `.config/wlogout/`, `.config/fontconfig/`, `.config/xdg-desktop-portal/`, `.local/share/konsole/`, shell rc files, `.gitconfig` | |

## Daily use

```bash
dots status                 # what changed
dots diff                   # see the changes
dots add -u                 # stage changes to tracked files
dots add <file>             # start tracking a new file
dots commit -m "message"
dots push
```

Refresh the package lists after installing or removing apps. Add apps of your own to `~/.bootstrap/packages-personal.txt` first, so they stay out of the repo:
```bash
cd ~/.bootstrap; touch packages-personal.txt
pacman -Qqen | grep -vx tlp | grep -vxF -f packages-personal.txt | sort > packages-repo.txt
pacman -Qqem | grep -vE '^(illogical-impulse-|yay$)|-debug$' | grep -vxF -f packages-personal.txt | sort > packages-aur.txt
```

### Updating the system
Use `update` (`~/.local/bin/update`) instead of `sudo pacman -Syu`. It runs the normal update, then repairs what Arch updates tend to break here:

1. Runs `sudo pacman -Syu` (extra arguments are passed through).
2. Checks Quickshell against the installed Qt (`quickshell --private-check-compat`). Quickshell uses Qt's private API, so every Qt update needs a rebuild, or the bar, lock screen and pop-ups won't start. If needed, it rebuilds and reinstalls it from `.bootstrap/pkgbuilds/illogical-impulse-quickshell-git/`, then restarts the shell. If the pinned commit no longer compiles, it retries with the latest Quickshell and saves the new pin to the PKGBUILD. Commit that change.
3. Reloads Hyprland and prints any config errors (Hyprland changes its config rules between versions). It reports them; fixing is by hand.
4. Says when to reboot after a kernel update.

AUR packages aren't included: run `yay -Sua` for those. If you ran plain `pacman -Syu` and the bar is gone, run `update` and it will rebuild Quickshell.

### Updating the dotfiles
Already installed? Pull in the latest changes with:

```bash
dots pull
```

Then, depending on what changed:

| If the update touched… | Run |
|---|---|
| Packages or the installer (`.bootstrap/`) | `bash ~/.bootstrap/install.sh`. Safe to re-run; it skips what's already done |
| Colors or color templates (`.config/matugen/`) | `~/.config/quickshell/ii/scripts/colors/switchwall.sh --noswitch` |
| Hyprland (`.config/hypr/`) | `hyprctl reload` |
| The shell or bar (`.config/quickshell/`) | Nothing. It reloads by itself. If it doesn't: `qs -c ii kill; hyprctl dispatch 'hl.dsp.exec_cmd("qs -c ii")'` |

Not sure what changed? `dots diff --stat ORIG_HEAD HEAD` lists every file the pull updated.

**If `dots pull` refuses** because you've changed some of the same files:
- keep your changes: `dots stash`, then `dots pull`, then `dots stash pop`
- or drop them: `dots checkout -- <file>`, then `dots pull`

## Notes
- **Colors:** they come from the wallpaper. Changing the wallpaper (or dark/light mode) regenerates colors for the shell and bar, GTK, Qt, kitty (including tabs and the prompt), Hyprland (including window borders), Spotify, VS Code and mpv. Because of that, `gtk-4.0/gtk.css` and Spotify's `color.ini` change with every wallpaper switch; committing them is optional.
- **Secrets:** none are stored here. The shell keeps API keys in the system keyring.

## Contributing
See [CONTRIBUTING.md](CONTRIBUTING.md).
