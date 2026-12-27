#!/usr/bin/env bash
# Suspend-then-hibernate setup. Run:   sudo bash ~/.bootstrap/setup-hibernation.sh
# Undo everything it did:              sudo bash ~/.bootstrap/setup-hibernation.sh undo
set -euo pipefail

SWAP=/swapfile
SIZE=16G
CONF=/etc/mkinitcpio.conf
UKI=/boot/EFI/Linux/arch-linux.efi
BK=/var/backups/hibernation-setup
OLD='block filesystems fsck'
NEW='block resume filesystems fsck'

((EUID == 0)) || { echo "Run with sudo."; exit 1; }
[[ -f $UKI && -d /usr/lib/modules/$(uname -r) ]] || { echo "Boot image missing, or reboot pending after a kernel update. Stopping."; exit 1; }

rebuild() {
    if ! mkinitcpio -P; then
        echo "!! Boot image build failed: restoring the previous image and config."
        cp "$BK/mkinitcpio.conf" "$CONF"
        cp "$BK/arch-linux.efi" "$UKI"
        sync
        exit 1
    fi
    sync
}

mkdir -p "$BK"

if [[ ${1:-} == undo ]]; then
    cp "$UKI" "$BK/arch-linux.efi"; cp "$CONF" "$BK/mkinitcpio.conf"
    rm -f /etc/systemd/sleep.conf.d/hibernate.conf /etc/systemd/logind.conf.d/lid.conf
    systemctl reload systemd-logind
    sed -i "s/$NEW/$OLD/" "$CONF"
    rebuild
    swapon --show=NAME --noheadings | grep -qx "$SWAP" && swapoff "$SWAP"
    sed -i "\#^$SWAP none swap#d" /etc/fstab
    rm -f "$SWAP"
    systemctl daemon-reload
    echo "Undone."
    exit 0
fi

echo "== 1/4 Swap file ($SIZE)"
if [[ ! -e $SWAP ]]; then
    (($(df --output=avail -BG / | tail -1 | tr -dc 0-9) > 30)) || { echo "Not enough free space."; exit 1; }
    mkswap --size "$SIZE" --file "$SWAP"
fi
grep -q "^$SWAP none swap" /etc/fstab || {
    cp /etc/fstab "$BK/fstab"
    printf '%s none swap defaults 0 0\n' "$SWAP" >> /etc/fstab
}
systemctl daemon-reload
swapon --show=NAME --noheadings | grep -qx "$SWAP" || swapon "$SWAP"

echo "== 2/4 Restore step in the boot image"
if ! grep -qE '^HOOKS=.*\bresume\b' "$CONF"; then
    grep -qE "^HOOKS=.*$OLD" "$CONF" || { echo "Unexpected HOOKS line in $CONF. Stopping."; exit 1; }
    cp "$CONF" "$BK/mkinitcpio.conf"
    cp "$UKI" "$BK/arch-linux.efi"
    # Try it on a throwaway image before touching /boot
    tmp=$(mktemp -d /var/tmp/hibernate-test.XXXXXX)
    trap 'rm -rf "$tmp"' EXIT
    sed "/^HOOKS=/s/$OLD/$NEW/" "$CONF" > "$tmp/mkinitcpio.conf"
    mkinitcpio -c "$tmp/mkinitcpio.conf" -g "$tmp/test.img"
    lsinitcpio "$tmp/test.img" > "$tmp/list"
    grep -q 'systemd-hibernate-resume' "$tmp/list" || { echo "Test image lacks the restore step. Nothing in /boot changed."; exit 1; }
    cp "$tmp/mkinitcpio.conf" "$CONF"
    rebuild
fi

echo "== 3/4 Sleep and lid settings"
mkdir -p /etc/systemd/sleep.conf.d /etc/systemd/logind.conf.d
cat > /etc/systemd/sleep.conf.d/hibernate.conf <<'CONF_END'
[Sleep]
# Suspend first, hibernate after an hour; never hibernate while plugged in
HibernateDelaySec=1h
HibernateOnACPower=no
CONF_END
cat > /etc/systemd/logind.conf.d/lid.conf <<'CONF_END'
[Login]
HandleLidSwitch=suspend-then-hibernate
# Plugged in: stay awake (locked) for remote access
HandleLidSwitchExternalPower=ignore
CONF_END
systemctl reload systemd-logind

echo "== 4/4 Check"
swapon --show
grep '^HOOKS=' "$CONF"
ls -la "$UKI"
echo "Done. Reboot before testing hibernation."
