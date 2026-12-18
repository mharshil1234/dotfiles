# Contributing

This is my personal setup, so I may not take changes that only suit a different taste. Fixes are welcome, though, especially when an Arch update breaks something.

- **Bugs:** open an issue with what you ran, what you expected and what happened. Attach the output of `qs -c ii` (shell and bar) or `hyprctl configerrors` (Hyprland), and the package versions involved (`pacman -Q hyprland quickshell qt6-base`).
- **Bugs in the stock illogical-impulse shell** (anything outside the files listed in "What's in here" in the [README](README.md)) belong upstream at [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland), unless my changes cause them.
- **Pull requests:** keep each one to a single change and say why it's needed. Before opening it:
  - restart the shell (`qs -c ii kill; hyprctl dispatch 'hl.dsp.exec_cmd("qs -c ii")'`) and check its output for new errors;
  - run `hyprctl reload` and make sure `hyprctl configerrors` is empty;
  - if you touched the installer or PKGBUILDs, check that `bash ~/.bootstrap/install.sh` still runs cleanly.
- **Keep out of commits:** secrets, personal files (`packages-personal.txt`, `~/.config/illogical-impulse/calendars.txt`), and the color files that regenerate on every wallpaper change (see "Notes" in the [README](README.md)).
